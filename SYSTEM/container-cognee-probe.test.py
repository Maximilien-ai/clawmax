"""Run the real probe cleanup and traps against persistent daemon-owned fixtures."""
import os
import pathlib
import signal
import subprocess
import sys
import tempfile
import time

source = pathlib.Path(sys.argv[1]).read_text()
start = source.index('cleanup_cognee_upgrade() {')
cleanup = source[start:source.index('report_gateway_lease() {', start)]
start = source.index('verify_cognee_upgrade() {')
probe = source[start:source.index('\nstart_dashboard() {', start)]
assert source.index('\nverify_cognee_upgrade\n') < source.index('"$container_cli" volume create')

with tempfile.TemporaryDirectory(prefix='clawmax-native-cognee-contract-') as directory:
    root = pathlib.Path(directory)
    container = root / 'container'
    container.write_text('''#!/usr/bin/env python3
import os, pathlib, sys, time
a = sys.argv[1:]
root = pathlib.Path(os.environ['FIXTURE_ROOT'])
with (root / 'calls').open('a') as f: f.write(' '.join(a[:8]) + '\\n')
if a[0] == 'run':
    assert a[:8] == ['run', '--name', 'fixture-owned-cognee', '--platform', 'linux/arm64', '--entrypoint', 'node', 'fixture@sha256:immutable']
    assert a[8] == '-e'
    assert 'accessSync("/opt/clawmax-cognee/gateway-upgrade.test.cjs")' in a[9]
    assert 'require("/opt/clawmax-cognee/smoke.cjs")' in a[9]
    mode = os.environ['FIXTURE_MODE']
    if mode == 'early': sys.exit(1)
    (root / 'owned').write_text('daemon-owned container independent of client')
    if mode in ('INT', 'TERM'):
        (root / 'ready').touch()
        time.sleep(20)
    sys.exit({'success': 0, 'failure': 1, 'timeout': 124, 'killed': 137, 'cleanup-failure': 0}.get(mode, 1))
elif a[:2] == ['rm', '-f']:
    assert a[2] in ['fixture-owned-cognee', 'fixture-lifecycle'], 'Never remove unrelated containers'
    if a[2] == 'fixture-owned-cognee':
        if os.environ['FIXTURE_MODE'] == 'cleanup-failure': sys.exit(124)
        (root / 'owned').unlink(missing_ok=True)
elif a[:2] == ['volume', 'rm']:
    assert a[2] == 'fixture-volume'
else: raise AssertionError(a)
''')
    container.chmod(0o755)
    timeout = root / 'timeout'
    timeout.write_text('''#!/bin/sh
case "$1 $2" in
  '--kill-after=10s 600s'|'--kill-after=5s 20s') ;;
  *) exit 99 ;;
esac
shift 2
exec "$@"
''')
    timeout.chmod(0o755)
    script = '''set -euo pipefail
container_cli="$FIXTURE_CONTAINER"
platform=linux/arm64
image=fixture@sha256:immutable
cognee_probe_name=fixture-owned-cognee
cognee_probe_pending=false
container_name=fixture-lifecycle
volume_name=fixture-volume
mock_ollama_pid=''
fail() { exit 33; }
''' + cleanup + '\n' + probe + '\nverify_cognee_upgrade\n'
    modes = ['success', 'failure', 'timeout', 'killed', 'early', 'INT', 'TERM', 'cleanup-failure']
    for mode in modes:
        for name in ['owned', 'ready', 'calls']:
            (root / name).unlink(missing_ok=True)
        (root / 'unrelated').write_text('unrelated container remains untouched')
        env = {**os.environ, 'PATH': str(root) + os.pathsep + os.environ['PATH'], 'FIXTURE_CONTAINER': str(container), 'FIXTURE_ROOT': str(root), 'FIXTURE_MODE': mode}
        process = subprocess.Popen(['bash', '-c', script], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
        try:
            if mode in ['INT', 'TERM']:
                deadline = time.monotonic() + 5
                while not (root / 'ready').exists():
                    assert process.poll() is None and time.monotonic() < deadline, 'Probe never dispatched'
                    time.sleep(0.01)
                os.killpg(process.pid, signal.SIGINT if mode == 'INT' else signal.SIGTERM)
            out, error = process.communicate(timeout=8)
        finally:
            if process.poll() is None:
                os.killpg(process.pid, signal.SIGKILL)
                process.communicate()
        expected = 0 if mode == 'success' else 130 if mode == 'INT' else 143 if mode == 'TERM' else 33
        assert process.returncode == expected, (mode, process.returncode, error)
        assert (root / 'unrelated').read_text() == 'unrelated container remains untouched'
        calls = (root / 'calls').read_text()
        assert 'rm -f fixture-owned-cognee' in calls, (mode, calls)
        assert (root / 'owned').exists() == (mode == 'cleanup-failure'), (mode, 'Owned container leaked')
        if mode == 'cleanup-failure':
            assert calls.count('rm -f fixture-owned-cognee') == 2, 'Failure and EXIT independently attempt bounded cleanup'

print('Native Cognee probe: 8 owned-cleanup cases pass (success, failure, timeout, killed client, early failure, INT, TERM, cleanup refusal)')
