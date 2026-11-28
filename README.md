# ClawMax

<!-- yarkr:badges:start -->
[![Indexed on Yarkr](https://api.yarkr.com/functions/v1/api/api/v1/badges/repos/Maximilien-ai/clawmax/version.svg)](https://yarkr.com/arks/maximilien-ai/clawmax)
<!-- yarkr:badges:end -->

**Multiagent orchestration platform for OpenClaw**

ClawMax provides a web-based platform to manage, monitor, and orchestrate OpenClaw AI agent teams. Deploy team [templates](https://github.com/Maximilien-ai/templates), visualize workflow DAGs, track progress, and coordinate agents across your entire ecosystem.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.9.9-green.svg)](https://github.com/Maximilien-ai/clawmax/releases)
[![Tests](https://img.shields.io/badge/tests-96%20default--safe-brightgreen.svg)](SYSTEM/test.sh)

---

## 🔥 Latest Stable Release: v1.9.9

Development remains **2.0.0**. RC98 is in preparation; it is not yet a published
or accepted image. Follow the [RC98 progress checklist](SYSTEM/docs/planning/RC98_PROGRESS_2026-11-16.md)
and [focused owner acceptance](SYSTEM/docs/planning/RC98_ACCEPTANCE_2026-11-16.md).

### Choose the correct OSS image

For a stable open-source installation, use the public image:

```text
ghcr.io/maximilien-ai/clawmax-dashboard:v1.9.9
```

See the [verified 1.9.9 release](https://github.com/Maximilien-ai/clawmax/releases/tag/v1.9.9)
for its multi-architecture promotion and registry smoke-test evidence.
The public Dashboard image does not require access to the private combined-plugin
image repository. Private combined images are not the OSS installation path.

As verified on September 29, 2026, stable `v1.9.10` has not been published.
`1.9.10-test-cognee*` and `2.0.0-test-rc*` are test candidates, not stable release
recommendations. GitHub currently labels `v1.9.10-test-cognee4` as “Latest”; do not
use that label as the stable-release selector. Use the explicit stable tag above
and the pinned installer links below until a validated stable promotion is published.

The latest tagged 2.0 test candidate in this checkout is RC91, using OpenClaw
`2026.9.7`; it is not a stable release. Dashboard is working toward the
[current dual-instance gate](SYSTEM/docs/planning/DASHBOARD_2_0_DUAL_INSTANCE_GATE_2026-10-12.md):
close owner-scoped Template staging PR #212, validate matching public/private
images, and prove the same next candidate on MBP14 and test10. Installed-instance
acceptance and public Template Workflow execution are still open.

- `1.9.9` adds native OpenRouter and xAI/Grok providers, brokered agent-skill secret grants, scoped Keys & Secrets navigation, mobile-safe workflow runs, pinned OpenAI model compatibility, and clearer long-running tool feedback.
- Browser-local secrets remain unavailable to agent chat by design. Runtime use requires an explicitly assigned skill, an exact secret grant, and a registered broker action; normal Google account passwords are not supported.
- The release retains the OpenClaw `v2026.6.11` baseline and was promoted unchanged from the multi-architecture `1.9.9-test-rc6` image.

## 🛠 Current Development Line: 2.0.0

- Stable installers and images remain at `v1.9.9` until the remaining external-environment and human-review gates in the [2.0 launch plan](SYSTEM/docs/planning/RELEASE_2_0_0_LAUNCH_2026-08-24.md) are complete. PR #212 provides inert Template staging and a dev-only no-tool chat path, not a public production lifecycle.
- `main` now carries the public `clawmax.ai/v2` plugin platform. A plugin can contribute pages, APIs, data, actions, jobs, events, settings, skills, providers, docs, and extension points through one domain-neutral host contract.
- Lifecycle and Review are the public product plugins in the current 2.0 phase. Lifecycle provides a read-only deep view of agents, workflows, groups, and communities; Review keeps release validation organized and exportable. Other deployment-managed plugins remain outside this public repository and image. `PLUGINS/test/plugin-*` directories are synthetic host-contract fixtures and are never shown in the plugin manager.
- Public 2.0 products include AI scoring, the Lifecycle and Review plugins, curated Gmail and Microsoft 365/Outlook integrations, and a consent-gated Activity Export contract for partner event integrations such as Digo. Activity export is off by default, visibly names its destination, and never blocks agent execution on remote delivery.
- See the public [model-fit plan](SYSTEM/docs/planning/PUBLIC_MODEL_FIT_2_0.md) for recommendation limits, capability evidence, and remaining public release gates.
- See the public [models, gateways, and email partner plan](SYSTEM/docs/planning/PUBLIC_MODELS_GATEWAYS_EMAIL_2_0.md) for the research, security rules, shipped provider decisions, and 2.0 test gates.
- See the public [Lifecycle plugin plan](SYSTEM/docs/planning/PUBLIC_LIFECYCLE_PLUGIN_2_0.md) for the read-only agent/workflow inspection surface and delivery phases.
- See the public [2.0 plugin architecture plan](SYSTEM/docs/planning/PUBLIC_PLUGIN_ARCHITECTURE_2_0.md) for the generic contribution-based host contract.
- See the public [Activity Export and partner ingestion plan](SYSTEM/docs/planning/PUBLIC_ACTIVITY_EXPORT_PARTNERS_2_0.md) for consent, data scope, redaction, batching, the ClawMax.ai reference receiver, and the proposed Digo API contract.
- To extend ClawMax, start with the [plugin guide](PLUGINS/README.md), the [2.0 plugin authoring guide](PLUGINS/PLUGIN_AUTHORING_2_0.md), or the [partner contribution guide](PARTNERS/README.md). The partner guide points to shipped examples for GitHub, Gmail, Microsoft 365, Resend, and Digo and explains why configuring a partner is separate from consented activity sharing.

## ✨ 1.9.x Highlights

- `1.9.8`: federated skill search, safe DocHub bulk file management, named exports, dashboard location memory, and final RC feedback fixes.
- `1.9.7`: first fully validated OpenClaw `v2026.6.11` release across local/cloud/on-prem chat and workflows, automatic workflow session-conflict recovery, clearer unsupported-model remediation, Builder handoff cleanup, and chat inbox attachments.
- `1.9.5`: perf baseline artifacts, rolling history/model-matrix sampling, and direct custom-skill ZIP upload/import for cloud, container, and on-prem runtimes.
- `1.9.3`: chat archive correctness, archived conversation resume/restore cleanup, Templates mobile overflow hardening, Workflows first-load initialization fixes, and clearer on-prem custom-skill import guidance.
- `1.9.2`: clearer workflow/log/notification/doctor diagnostics, safer local skill import/runtime-path handling, and more consistent DocHub/file-open payload parsing across dashboard surfaces.
- `1.9.1`: major test backfill push, built-in `--coverage` mode in the wrapper, and broader server-route/runtime regression coverage to establish a measured stabilization baseline.

Older `1.8.x` and `1.7.x` summaries are preserved in the
[release highlights archive](SYSTEM/docs/archive/RELEASE_HIGHLIGHTS_1_7_1_8.md).
For complete release and RC history, see [CHANGELOG.md](CHANGELOG.md).

---

## 🌟 Features

### Agent Management
- **Visual Agent Roster** - View all agents with status, tags, and activity
- **Agent Creation** - Bootstrap new agents from templates or use built-in system agents to generate your agents passing description
- **Organization Templates** - Import pre-configured agent teams or organizations
- **Skills Assignment** - Assign 50+ built-in skills to agents or import your own skill and assign
- **Tag-based Filtering** - Organize agents by role, project, or capability

### Communication & Monitoring
- **Real-time Chat** - Interactive chat with any agent via CLI proxy
- **Group Conversations** - Multiagent group chats and communities
- **Activity Feed** - Track agent actions, file changes, and workflow executions
- **Status Dashboard** - System health, agent count, workspace metrics, and optionally costs and budget via Opik (requires Comet Opik service)
- **Budget Controls** - Workspace-level budget visibility and enforcement to pause costly execution before spend drifts
- **Opik Trace Attribution** - Manual chats and workflow runs now stamp workspace, agent/workflow, and real dashboard user identity into trace metadata so shared projects can still be filtered cleanly by user and workspace

### Authentication & Keys
- **GitHub OAuth Login** - GitHub remains the primary general-purpose dashboard login path
- **Email OTP Login** - Single-user hosted/operator-managed login mode with allowlisted email(s), short-lived codes, and persistent session cookies after verification
- **Workspaces Integrations / BYOK** - Users can configure hosted and local model providers plus optional integrations for their agents and workflows
- **Keys & Secrets Browser Vault** - A central browser-local vault can capture reusable provider and partner keys once, then prefill matching template, workflow, skill, and integration inputs
- **Browser-Local Runtime Secrets** - Templates, workflows, and skills can request browser-local secrets like API keys, event slugs, or export paths without persisting them to the server by default
- **Separated Key Policy** - Dashboard/system actions use `SYSTEM_*` keys; user execution prefers BYOK or `USER_*` keys

Keys & Secrets safety model:
- Values in `Keys & Secrets` are stored in the current browser only. They are meant to centralize capture and reuse across dashboard forms, not to act as a secure remote secrets manager.
- ClawMax uses the browser vault to prefill matching inputs for templates, workflows, skills, and visible partner integrations. Users can still override values locally for a specific apply/run/edit flow.
- Browser-local values are not automatically available to agent chat or skill subprocesses. Brokered runtime values use a separate encrypted workspace store and require an explicit skill/key grant rather than a general secret-reading tool.
- Brokered values require `CLAWMAX_SECRET_MASTER_KEY` with at least 32 characters. Keep this operator key stable and outside the workspace; changing or losing it makes existing encrypted values unreadable. Workspace exports exclude broker ciphertext, grants, audit records, and runtime integration secret files.
- Do not store normal account passwords for agent use. Prefer provider OAuth, service accounts, scoped tokens, or app passwords supported by the specific integration.
- Browser-local values are not a substitute for proper server-side or infrastructure secret management. For production hosted or operator-managed deployments, keep system/runtime secrets in environment variables, secret stores, or your platform’s native secret manager.
- If you share a browser profile or machine, treat browser-local vault contents as locally accessible to that profile. Clear or rotate values when changing environments or handing a machine to someone else.

### Workflows & DAG
- **Workflow DAG Visualization** - Interactive dependency graph with parallel lanes and connecting lines
- **DAG Execution Engine** - Auto-advance pipeline: complete → check deps → trigger next
- **Workflow Designer** - Create scheduled or manual workflows
- **Progress Tracking** - Real-time progress bars from agent stdout activity
- **Blocker Surfacing** - Agents declare blockers, rendered as actionable notifications
- **Agent Targeting** - Route workflows by tags, groups, or communities
- **Execution History** - Track workflow runs and results
- **Structured Workflow Inputs** - Persist kickoff/start input summaries in execution records for better dashboards and traceability
- **Cron Scheduling** - Set recurring workflows with flexible schedules
- **WORKFLOW.md Format** - Define workflows as YAML frontmatter + markdown

### Templates
- **50+ Organization Templates** - Business, technical, personal, science, travel, hobbies, family, events, markets, product research, and launch proposal templates
- **25 Reusable Agent Templates** - Leadership, engineering, research, events, testing, market, product, competitive, astronomy, and prototype roles that can be reused independently
- **Editable Workspace Variants** - Start from built-in agent and organization templates, refine them, and save workspace-local variants without overwriting system templates
- **5-Step Template Wizard** - Team Type → Composition → Communication → Workflows → Preview
- **Secrets Step for Secure Inputs** - Templates with secret or runtime-input requirements now get a browser-local `Secrets` step during apply
- **AI Generate** - Describe a team, AI fills all wizard steps
- **Local-First Template Feedback** - Templates can collect star ratings and short optional feedback locally in the active workspace, and can optionally proxy the same payload to a remote web sink when configured
- **Smart Workflow Customization** - Dynamic form fields (dropdowns, checkboxes) from template placeholders
- **GitHub Coordination** - Toggle to add github skills and inject repo instructions into all workflows
- **Category Filters** - Business, Technical, Personal, Events, Science, Travel, Hobbies, and Family template categories
- **Collapsible Template Sections** - Collapse or expand Agent / Organization / Workflow sections while browsing
- **TEMPLATE.md Format** - Lean markdown format with structured body sections
- **Import/Export** - Download and upload templates and workflows as `.md` files

Local template feedback for developers:
- Template ratings and short feedback are stored in the active workspace at `WORKSPACE/SYSTEM/template-feedback.json` by default
- This is intentional for local dev and OSS use: you can inspect, back up, diff, or clear that file directly
- If you set all three remote feedback env vars below, the dashboard will submit feedback to the remote sink instead of the local workspace file:
  - `TEMPLATE_FEEDBACK_REMOTE_URL`
  - `TEMPLATE_FEEDBACK_SUMMARY_URL`
  - `TEMPLATE_FEEDBACK_TOKEN`
- The dashboard client still uses the same local `/api/templates/.../feedback` routes either way; the server decides whether to use local workspace JSON or the configured remote sink

### Workspace Visibility
- **Shareable Workspace Dashboards** - Generate public read-only links for workspace status, workflows, costs, results, and group chats
- **Compact Summary Charts** - Dense compact-mode agent/workflow/notification visual summaries
- **Display Modes** - Compact, Standard, and Detail views for different audiences
- **Live Theme Toggle** - Shared dashboards follow ClawMax light/dark preference with a top-right toggle

### Skills Marketplace
- **50+ Built-in Skills** - github, slack, web-search, code-review, and more
- **Shipables.dev Registry** - Search, browse, and install from 1,000+ skills
- **Bulk Assignment** - Add skills to multiple agents at once
- **Custom Skills** - Import from local directory or GitHub
- **Partner Skills** - Surface partner-backed skill references and curated install actions from Workspaces Integrations
- **AI Skill Creation** - Generate a new skill scaffold from intent, refine it iteratively, and fill missing `SKILL.md` sections with guidance

### Notifications
- **Dynamic Blocker UI** - Approval buttons, choice pills, input fields, delegation picker
- **Agent Actions** - Restart, pause agents directly from notifications
- **Progress Bars** - Workflow progress in notification dropdown
- **Search** - Filter notifications by title, message, or type

### Open Template & Workflow Registries

ClawMax templates and workflows are open source and community-driven:

- **[Maximilien-ai/templates](https://github.com/Maximilien-ai/templates)** — 40+ organization templates with [TEMPLATE.md spec](https://github.com/Maximilien-ai/templates/blob/main/spec/template-spec.md)
- **[Maximilien-ai/workflows](https://github.com/Maximilien-ai/workflows)** — 18+ workflow definitions with [WORKFLOW.md spec](https://github.com/Maximilien-ai/workflows/blob/main/spec/workflow-spec.md)

**Contribute your own!** Submit a PR with your TEMPLATE.md or WORKFLOW.md — help the community build better multiagent teams.

### Multi-Workspace Support
- **Workspace Switching** - Manage multiple isolated agent environments
- **Workspace Tagging** - Color-code and label workspaces
- **Independent Configs** - Each workspace has its own agents and settings

---

## 🚀 Quick Start

### Prerequisites

- **Node.js** 24.16+ (24.x) or 26.1+, and npm, for the current 2.0 source checkout
- **Git** for cloning the repository

You do **not** need to pre-install OpenClaw or add model API keys before setup.

- `./setup.sh` prepares the branch-pinned OpenClaw runtime in a local cache
- if pnpm and Corepack are missing, setup uses npm to bootstrap the exact pnpm version declared by that runtime; no global pnpm install is required
- model/provider keys can be added later in `BYOK` or `Keys & Secrets` after the dashboard is running

### Automated Installation (Recommended)

### Release Installer (tar.gz bootstrap)

If you do not want to clone the repository first, you can install from public release assets instead.

Stable release (pinned explicitly; not GitHub's latest test-release assets):

```bash
curl -fsSL https://github.com/Maximilien-ai/clawmax/releases/download/v1.9.9/install.sh | bash -s -- v1.9.9
```

Pinned release:

```bash
curl -fsSL https://github.com/Maximilien-ai/clawmax/releases/download/v1.9.9/install.sh | bash -s -- v1.9.9
```

What it does:
- download a versioned `clawmax-vX.Y.Z.tar.gz` release asset
- verify the matching SHA-256 checksum
- extract the release bundle into `./clawmax` by default
- continue into the normal repo `setup.sh` flow automatically

## 🎬 Demo Videos

New 2.0 product videos are being prepared and are not published yet. This
section will feature the refreshed agent, template, workflow, skill, Builder,
model-configuration, team, and document walkthroughs as they become available.

The previous workflow and add-agent recordings are retained in the
[legacy video archive](SYSTEM/docs/videos/archive/README.md) for historical
reference, but they do not represent the current product. See the
[demo video plan](SYSTEM/docs/DEMO_VIDEOS.md) for the new recording inventory
and priorities.

You can also bootstrap directly with the checked-in wrapper:

```bash
./setup.sh v1.9.9
```

or choose a custom install directory:

```bash
curl -fsSL https://github.com/Maximilien-ai/clawmax/releases/download/v1.9.9/install.sh | bash -s -- v1.9.9 --dir /opt/clawmax
```

See [SYSTEM/docs/RELEASE_DISTRIBUTION.md](SYSTEM/docs/RELEASE_DISTRIBUTION.md) for the release distribution contract.

```bash
# Clone the repository
git clone https://github.com/Maximilien-ai/clawmax.git
cd clawmax

# Run automated setup
./setup.sh
```

The setup script will:
- ✅ Check prerequisites (Node.js, Git)
- ✅ Prepare and verify the branch-pinned OpenClaw runtime and its package manager
- ✅ Install dashboard dependencies
- ✅ Configure workspace structure
- ✅ Offer auth setup choices for local dev and production
- ✅ Generate authentication token
- ✅ Set up environment variables
- ✅ Optionally install OpenClaw Gateway for chat

After setup:
- add provider/model keys in `BYOK` or `Keys & Secrets`
- optionally add shared runtime keys in `SYSTEM/dashboard/.env`

Start and stop from the ClawMax repository root:

```bash
./SYSTEM/start.sh          # Start Dashboard
./SYSTEM/stop.sh           # Stop Dashboard
./SYSTEM/start.sh --follow # Start with live logs
```

First preparation downloads/builds the pinned runtime; later starts reuse the
verified cache. Setup prints these commands whether you launch immediately or
choose to start later. For custom ports, use the same `DASHBOARD_PORT` and
`DASHBOARD_CLIENT_PORT` values for both start and stop.

For a working source installation, `./update.sh` fast-forwards the current
branch's configured upstream, reruns setup, and prints restart instructions.
It skips automatic pulls for dirty, detached, or untracked branches and never
forces a branch change. A failed initial setup should be retried with
`./setup.sh` after pulling the fix. See the
[source setup fix and clean-machine acceptance](SYSTEM/docs/planning/RC94_SOURCE_SETUP_FIX_2026-10-26.md).

If an older OpenClaw installation owns your config/Gateway and blocks setup,
use `./SYSTEM/local-dev.sh` for a separate development environment. It snapshots
the current committed source into a temporary directory, uses separate config
and workspace data, and serves the UI at http://localhost:5178. It waits for
the API, UI and frontend API connection before printing **ClawMax is ready**
and opening your browser. Keep the terminal running while using ClawMax;
`--no-open` disables automatic browser opening. Add keys through
Model Integration. Ctrl-C stops its Dashboard and foreground Gateway; use the
printed `--root` command to restart with the same data. This mode does not
import existing agents, credentials or private plugins. A reused snapshot stays
on its recorded commit; pull the branch and launch without `--root` for a fresh
snapshot of updated source. Temporary data may be removed by OS cleanup.

Lifecycle and Review are included under **Extensions**. To attach additional
plugins you already have locally, explicitly opt in when launching:

```sh
CLAWMAX_PLUGIN_PATHS=/absolute/path/to/plugin CLAWMAX_ENABLED_PLUGINS=plugin-id,clawmax-lifecycle,plugin-review-notes ./SYSTEM/local-dev.sh --with-plugins
```

The selected paths and instance selection persist for that dev root. Use
Extensions to change the selection afterward; restarting with `--root` retains
it. Add `--with-plugins` again only when deliberately replacing the configured
paths or selection. Plugin source stays in its original directory and is not
copied into the public checkout. No provider keys or other host settings are
imported by this option.

The RC95 source preview and its focused reviewer checks are documented in
[RC95 preview acceptance](SYSTEM/docs/planning/RC95_PREVIEW_ACCEPTANCE_2026-10-27.md).

Custom model discovery endpoints require a server-trusted origin. Standard
local Ollama (11434) and LM Studio (1234) origins are enabled for local/on-prem
use. For another service, configure its base URL on the server or set
`CLAWMAX_MODEL_ENDPOINT_ORIGINS` to comma-separated HTTP(S) origins, such as
`https://models.example.com,http://192.168.1.20:11434`, and restart Dashboard.
Requests cannot enable an origin themselves; discovery rejects redirects and
URLs with embedded credentials, queries or fragments. Cloud deployment retains
its restriction on machine-local endpoints.

Workspace imports use the default workspace directory or a destination within
the server user's home. To allow another destination root, set
`CLAWMAX_WORKSPACE_IMPORT_ROOTS` to operator-approved directories separated by
the platform path delimiter (`:` on macOS/Linux). Imported/deleted paths reject
traversal and symlinks within the selected root.

### Clean source install in a dedicated Podman VM

Use this to test a fresh GitHub clone and the real installer with separate HOME,
workspace, caches and OpenClaw state:

```sh
./SYSTEM/test-clean-install.sh
./SYSTEM/test-clean-install.sh status
./SYSTEM/test-clean-install.sh logs
./SYSTEM/test-clean-install.sh stop
./SYSTEM/test-clean-install.sh remove
```

The helper creates a VM named `clawmax-test`. A plain Node/tools container inside
that VM clones the latest GitHub `main` and runs `setup.sh --non-interactive`.
ClawMax release images and the host checkout are not used. The source SHA is
printed. The installer prepares the OpenClaw version declared by that checkout;
`update.sh` advances an existing checkout along its configured upstream.

Wait for `READY`, then open http://127.0.0.1:5181. The container continues running
after the command returns. Both published ports (API 3008, UI 5181) bind to host
loopback. Add model keys through Model Integration to test agent chat.

`stop` shuts down the test VM and releases its RAM. `remove` deletes that VM and
all test data. Starting an existing test resumes its recorded checkout/data;
remove it and start again for another fresh clone of latest sources. To test a
specific source branch, use `CLAWMAX_TEST_REF=branch-name ./SYSTEM/test-clean-install.sh`
when creating the fresh test.

Podman supports one active managed VM at a time. The helper refuses to stop an
existing VM. Pause its workloads and any Desktop/host-agent auto-start management
before switching, then restore that VM after stopping `clawmax-test`. The helper
uses an explicit connection and preserves the host's default connection.

Defaults are 2 CPUs, 24 GiB VM RAM, a 30 GiB disk and a 20 GiB container memory
cap for the pinned OpenClaw source compiler. Use a host with spare capacity for
that allocation. The verified Linux arm64/Node 26 cold build peaked at 15.3 GiB;
smaller 4/8 GiB limits failed. First preparation can take 20–30 minutes, including downloads.
The helper retains failed test state and logs for diagnosis. This exercises the
Linux source installer with a foreground Gateway; installed macOS/Homebrew
service migration requires separate acceptance.

### Setup authentication choices

For local development, `./setup.sh` now offers:

- `Email OTP` dev mode, which asks what login email you want in `SYSTEM/dashboard/.env`
- `bypass` mode, if you explicitly do not want auth

When you choose local dev `Email OTP`, the latest login code is written to:
- `.clawmax-otp-dev.json`

To uninstall a local ClawMax setup cleanly, run:

```bash
./uninstall.sh
```

This removes the local ClawMax/OpenClaw runtime setup while preserving:
- `WORKSPACES/`
- `~/.openclaw/agents/`
- `~/.openclaw/workspace/`
- `~/.openclaw/workspaces/`

### Manual Installation (Alternative)

```bash
# Clone the repository
git clone https://github.com/Maximilien-ai/clawmax.git
cd clawmax

# Install dependencies
cd SYSTEM/dashboard && npm install && cd ../..

# Set up workspace directories
mkdir -p WORKSPACES/default/{AGENTS,WORKFLOWS,ORG,TEMPLATES,PARTNERS,SYSTEM}
mkdir -p WORKSPACES/default/SKILLS/custom

# Configure dashboard-local env
cp SYSTEM/dashboard/.env.example SYSTEM/dashboard/.env
# Then edit SYSTEM/dashboard/.env with your auth mode and provider keys

# Start the dashboard
./SYSTEM/start.sh

# Dashboard will be available at http://localhost:5173
# API server runs on http://localhost:3001

# Alternate local ports when another instance is already running:
DASHBOARD_PORT=3002 DASHBOARD_CLIENT_PORT=5174 DASHBOARD_APP_URL=http://localhost:5174 ./SYSTEM/start.sh
```

Auth options:

```bash
# GitHub OAuth
DASHBOARD_AUTH_MODE=github_oauth

# Email OTP for single-user hosted/operator-managed installs
DASHBOARD_AUTH_MODE=email_otp
OTP_ALLOWED_EMAILS=you@example.com
RESEND_API_KEY=your_resend_api_key
OTP_FROM_EMAIL=max@clawmax.ai

# Local developer OTP flow without live email
OTP_DEV_MODE=log
# Latest code is written to .clawmax-otp-dev.json

# Optional partner visibility in Workspaces Integrations
WORKSPACES_INTEGRATIONS_THIRD_PARTIES=senso,opik,github,resend,cognee,gmail,microsoft365,digo

# Optional explicit runtime/deployment kind for provider defaults and UI behavior.
# Supported:
# - local   => native/local development; shows Ollama and OpenAI-Compatible with localhost defaults
# - onprem  => containerized/self-managed installs; shows Ollama and OpenAI-Compatible with host.containers.internal defaults
# - cloud   => hosted ClawMax; hides Ollama by default but keeps OpenAI-Compatible available
DASHBOARD_DEPLOYMENT_KIND=local

# Optional Ollama visibility override for Workspaces Integrations.
# Default:
# - local/native or operator-managed runtime with dashboard .env present: enabled
# - non-interactive hosted runtime with no dashboard .env: hidden
DASHBOARD_ENABLE_OLLAMA=false

# Optional local Ollama runtime endpoint used by dashboard/server execution paths.
# This is the env var the runtime actually reads. Do not use DASHBOARD_OLLAMA_BASE_URL.
OLLAMA_BASE_URL=http://127.0.0.1:11434

# Optional OpenAI-compatible local/self-hosted runtime endpoint used by AI generate
# and other runtime follow-through paths. For same-Mac containerized on-prem installs,
# prefer http://host.containers.internal:1234/v1 instead of loopback.
OPENAI_COMPATIBLE_BASE_URL=http://127.0.0.1:1234/v1

# Optional extra partner roots
CLAWMAX_EXTRA_PARTNER_DIRS=$PWD/WORKSPACES/default/PARTNERS
```

Notes:
- Built-in partner definitions ship in the repo-level `PARTNERS/` directory.
- Contributors should start with the [Partner Contribution Guide](PARTNERS/README.md),
  which links shipped examples and the separate consent-gated Activity Export
  contract.
- `WORKSPACES/default/PARTNERS` is a good place for local or experimental partner definitions without editing built-ins.
- If you build or deploy the dashboard in a container, make sure the image includes the repo `PARTNERS/` directory.
- `DASHBOARD_DEPLOYMENT_KIND` is the clearest way to make local-model provider behavior deterministic across local dev, on-prem, and cloud runtimes.
- `DASHBOARD_ENABLE_OLLAMA` controls only whether Ollama appears in the dashboard UI. It does not provision an Ollama runtime for hosted deployments.
- `OLLAMA_BASE_URL` is the runtime env var used by dashboard/server execution. `DASHBOARD_OLLAMA_BASE_URL` is not used.
- `OPENAI_COMPATIBLE_BASE_URL` is the runtime env var used when you want the dashboard/server to have a stable OpenAI-compatible execution path after restart.
- Browser-local BYOK / Workspaces Integrations Ollama settings help the UI and request-scoped execution, but operator-managed local runtime setups should still prefer setting `OLLAMA_BASE_URL` in `SYSTEM/dashboard/.env` so chat/workflows have a stable local execution path after restart.
- For same-Mac containerized on-prem installs, prefer `http://host.containers.internal:11434` for Ollama and `http://host.containers.internal:1234/v1` for LM Studio/OpenAI-compatible servers instead of loopback URLs.

### First Steps

1. **Create Your First Agent**
   - Open http://localhost:5173
   - Navigate to **Templates** → **Organizations**
   - Import "Small Startup Team" to get CEO, Engineer, and Product Manager agents

2. **Assign Skills**
   - Go to **Skills** tab
   - Select an agent
   - Click skills to assign (github, web-search, email, etc.)

3. **Start a Conversation**
   - Go to **Agents** tab
   - Click on an agent
   - Click the 💬 Chat icon to start a conversation

4. **Create a Workflow**
   - Go to **Workflows** tab
   - Click "New Workflow"
   - Set schedule, target agents, and content
   - Save and enable

5. **Explore Templates & DAG**
   - Go to **Templates** and browse 35+ team templates by category (Business, Technical, Personal, Science, Travel, Hobbies, Family)
   - Try **"Technical Writing"** — creates a full writing team with editor, writers, reviewer, and publisher
   - Try **"ClawMax System Test"** — a test template with 3 agents and a 5-step workflow DAG (kickoff → sequential → parallel → final)
   - After applying a template, go to **Workflows** → click the **◇ DAG view** button to see the dependency graph
   - Each template creates a complete team: agents, communities, groups, and interconnected workflows with kickoff

---

## 🔑 API Key Configuration

ClawMax has two key scopes and one explicit precedence policy:

- `SYSTEM/dashboard/.env` system keys:
  used by dashboard-owned features such as agent generation, workflow generation, cron/system agents, and future platform automations.
- user BYOK/default user keys:
  used by the logged-in user's own agents and workflows by default.

Important:
- provider keys are resolved from `SYSTEM/dashboard/.env` policy, not from shell exports like `~/.zshrc`
- user execution precedence is:
  1. BYOK keys provided in-app
  2. `USER_*` defaults from `SYSTEM/dashboard/.env`
  3. system keys only if `ALLOW_SYSTEM_KEYS_FOR_USER_EXECUTION=true`
- system/dashboard-owned execution precedence is:
  1. `SYSTEM_*` keys from `SYSTEM/dashboard/.env`
  2. `USER_*` fallback only if no system key is configured

Recommended `SYSTEM/dashboard/.env` setup:

```env
SYSTEM_ANTHROPIC_API_KEY=sk-ant-your-system-key
SYSTEM_OPENAI_API_KEY=sk-your-system-key
# SYSTEM_OPENROUTER_API_KEY=sk-or-your-system-key
# Optional default user keys
# USER_ANTHROPIC_API_KEY=sk-ant-your-user-key
# USER_OPENAI_API_KEY=sk-your-user-key
# USER_OPENROUTER_API_KEY=sk-or-your-user-key
# Optional temporary fallback for user execution
# ALLOW_SYSTEM_KEYS_FOR_USER_EXECUTION=false
```

| Variable | Provider | Required |
|---|---|---|
| `SYSTEM_ANTHROPIC_API_KEY` | Anthropic system key | At least one system key |
| `SYSTEM_OPENAI_API_KEY` | OpenAI system key | At least one system key |
| `SYSTEM_OPENROUTER_API_KEY` | OpenRouter system key for native `openrouter/...` models | Optional |
| `SYSTEM_XAI_API_KEY` | xAI system key for runtime-compatible native `xai/...` Grok models | Optional |
| `USER_ANTHROPIC_API_KEY` | Optional default user Anthropic key | Optional |
| `USER_OPENAI_API_KEY` | Optional default user OpenAI key | Optional |
| `USER_OPENROUTER_API_KEY` | Optional default user OpenRouter key | Optional |
| `USER_XAI_API_KEY` | Optional default user xAI key | Optional |
| `ALLOW_SYSTEM_KEYS_FOR_USER_EXECUTION` | Lets user agents/workflows fall back to system keys | Optional, defaults to `false` |
| `GITHUB_CLIENT_ID` | GitHub OAuth client ID | Required for GitHub auth |
| `GITHUB_CLIENT_SECRET` | GitHub OAuth client secret | Required for GitHub auth |
| `GMAIL_OAUTH_CLIENT_ID` | Google OAuth web client ID for delegated Gmail connections | Optional |
| `GMAIL_OAUTH_CLIENT_SECRET` | Google OAuth web client secret | Optional |
| `GMAIL_OAUTH_REDIRECT_URI` | Exact Google callback URI ending in `/api/mail/oauth/gmail/callback` | Optional |
| `MICROSOFT365_OAUTH_CLIENT_ID` | Microsoft Entra application client ID | Optional |
| `MICROSOFT365_OAUTH_CLIENT_SECRET` | Microsoft Entra application client secret | Optional |
| `MICROSOFT365_OAUTH_REDIRECT_URI` | Exact Microsoft callback URI ending in `/api/mail/oauth/microsoft365/callback` | Optional |
| `MICROSOFT365_OAUTH_TENANT` | Microsoft tenant selector; defaults to `common` | Optional |
| `CORS_ORIGIN` | Frontend app origin | Required for local/proxied OAuth correctness |
| `DASHBOARD_APP_URL` | Frontend redirect target after login/logout | Optional but recommended |
| `DASHBOARD_INSTANCE_LABEL` | Optional top-left instance label like `Cloud`, `On-Prem`, `Prod`, or `Staging` | Optional; local/native runs default to `Dev` |
| `CLAWMAX_MAX_WORKSPACES` | Maximum workspaces registered by one tenant | Optional; unlimited when omitted |
| `CLAWMAX_MAX_AGENTS_PER_WORKSPACE` | Maximum agents in the active workspace | Optional; unlimited when omitted |
| `CLAWMAX_MAX_WORKFLOWS_PER_WORKSPACE` | Maximum workflows in the active workspace | Optional; unlimited when omitted |
| `CLAWMAX_RESOURCE_LIMIT_UPGRADE_MESSAGE` | Optional limit-reached copy; supports `{resource}`, `{current}`, and `{limit}` placeholders | Optional; generic public error when omitted |
| `CLAWMAX_RESOURCE_LIMIT_UPGRADE_URL` | Optional HTTP(S) destination returned with limit errors | Optional |

For a standard Enterprise tenant, use:

```env
DASHBOARD_DEPLOYMENT_KIND=cloud
CLAWMAX_MAX_WORKSPACES=1
CLAWMAX_MAX_AGENTS_PER_WORKSPACE=10
CLAWMAX_MAX_WORKFLOWS_PER_WORKSPACE=10
```

All deployments, including cloud and on-prem, remain unlimited unless a `CLAWMAX_MAX_*` limit is explicitly set. `0` disables creation of that resource. Creation and import endpoints return HTTP `409` with code `TENANT_RESOURCE_LIMIT_REACHED` when a limit is reached. Effective limits and optional presentation configuration are available from `/api/auth/config` under `resourceLimits` and `resourceLimitConfig`. Product-specific upgrade copy and destinations belong in deployment configuration rather than this public repository.

Without system keys, the dashboard may still boot, but system-generated flows such as agent/workflow generation will be limited. Without user keys, end-user agents should eventually rely on BYOK capture after login.

## 🤖 Agent Runtimes

Agents execute via one of three CLIs. OpenClaw is always the default and needs no extra setup; Claude Code and Factory Droid are optional per-agent runtimes.

| Runtime | CLI | Auth | Model notation |
|---|---|---|---|
| **OpenClaw** (default) | `openclaw` | ClawMax's normal key resolution (BYOK / system keys) | `<provider>/<model>`, e.g. `anthropic/claude-sonnet-4-20250514` |
| **Claude Code** | `claude` | `ANTHROPIC_API_KEY` (or `claude login`) | Anthropic models only — `anthropic/<model>` |
| **Factory Droid** | `droid` | `FACTORY_API_KEY` (or `droid login`) | any provider/model Droid supports |

**Selecting a runtime**
- **Workspace default** — Integrations → Runtime, or `agentRuntime` in `PUT /api/config`. Each CLI shows a live detection chip (installed version, or an install hint).
- **Per-agent pin** — the agent editor's Runtime field (Default / OpenClaw / Claude Code / Droid). A pin always wins over the workspace default. It's stored in the agent's `IDENTITY.md` (`- **Runtime:** claude`), not in `openclaw.json`, so switching an agent's runtime never touches its OpenClaw session state.
- Runtime resolution is consistent across every execution surface — direct chat, group/channel chat, workflows, and scheduled/cron runs all resolve the same way.

**Installing the CLIs**

```bash
# Claude Code
npm install -g @anthropic-ai/claude-code

# Factory Droid
curl -fsSL https://app.factory.ai/cli | sh
```

Both are optional — `./setup.sh` and `./SYSTEM/doctor.sh` report the detected version of each CLI but never auto-install them. If a CLI isn't on `PATH`, point at it explicitly with `CLAUDE_BIN=/path/to/claude` / `DROID_BIN=/path/to/droid`.

**Headless auth** — Claude Code and Factory Droid run with full autonomy (`claude --dangerously-skip-permissions`, `droid --auto high`), so they need non-interactive credentials rather than an interactive login:
- Claude Code reads `ANTHROPIC_API_KEY` directly (`SYSTEM_ANTHROPIC_API_KEY` / `USER_ANTHROPIC_API_KEY` / BYOK all resolve into it for agent execution).
- Factory Droid reads `FACTORY_API_KEY`.

Both CLIs also support an interactive `claude login` / `droid login` for local dev. Container deployments (see `docker-compose.yml`) can pass either key straight through as an environment variable.

**OpenClaw-only features** — a few features stay OpenClaw-specific because Claude Code/Droid have no equivalent: the Gateway (WebSocket skills/tools, Gateway Control UI pairing), `openclaw logs` streaming, and `openclaw cron` registration. Agents pinned to `claude`/`droid` still run on schedule via ClawMax's in-process scheduler — they're just not additionally registered with `openclaw cron`.

## 🔐 Dashboard Auth Setup

ClawMax supports three dashboard auth modes:

- `github_oauth`
- `email_otp`
- `bypass`

If `DASHBOARD_AUTH_MODE` is omitted, ClawMax defaults to:

- `github_oauth`

Use:

- `github_oauth` for normal multi-user or GitHub-based owner access
- `email_otp` for single-user hosted or operator-managed installs
- `bypass` only for solo local development when you intentionally do not want auth

### GitHub OAuth

GitHub OAuth is the primary dashboard login path.

Minimum local setup in `SYSTEM/dashboard/.env`:

```env
CORS_ORIGIN=http://localhost:5173
GITHUB_CLIENT_ID=your-github-client-id
GITHUB_CLIENT_SECRET=your-github-client-secret
```

Recommended when you want redirects to be explicit:

```env
DASHBOARD_PORT=3001
DASHBOARD_APP_URL=http://localhost:5173
DASHBOARD_INSTANCE_LABEL=Dev
# DASHBOARD_PUBLIC_URL=http://localhost:3001
```

GitHub OAuth app values:
- Homepage URL: `http://localhost:5173`
- Callback URL: `http://localhost:3001/api/auth/github/callback`

If you run on alternate local ports, keep the pair aligned. Example:

```env
DASHBOARD_PORT=3002
DASHBOARD_CLIENT_PORT=5174
DASHBOARD_APP_URL=http://localhost:5174
CORS_ORIGIN=http://localhost:5174
```

For operator-managed deployments, you can also set:

```env
# Examples:
# DASHBOARD_INSTANCE_LABEL=Cloud
# DASHBOARD_INSTANCE_LABEL=On-Prem
# DASHBOARD_INSTANCE_LABEL=Staging
```

### Email OTP

Email OTP is the recommended login mode for single-user hosted and operator-managed installs.

Minimum setup in `SYSTEM/dashboard/.env`:

```env
DASHBOARD_AUTH_MODE=email_otp
OTP_ALLOWED_EMAILS=you@example.com
RESEND_API_KEY=your_resend_api_key
OTP_FROM_EMAIL=ClawMax <onboarding@your-verified-domain.com>
OTP_EMAIL_SUBJECT=Your ClawMax login code
```

Recommended:

```env
OTP_EXPIRY_MINUTES=15
DASHBOARD_APP_URL=http://localhost:5173
# DASHBOARD_PUBLIC_URL=http://localhost:3001
```

Developer mode:

```env
DASHBOARD_AUTH_MODE=email_otp
OTP_ALLOWED_EMAILS=dev@example.com
OTP_DEV_MODE=log
```

`OTP_DEV_MODE` currently supports only:

- `log`

If `OTP_DEV_MODE` is unset, or set to any other value:

- dev OTP logging is disabled
- `email_otp` then requires real email delivery such as `RESEND_API_KEY`

When `OTP_DEV_MODE=log` is enabled:

- no live email is sent
- the OTP is logged to the main dashboard server stdout/stderr stream
- the latest code is written to `.clawmax-otp-dev.json`
- the login UI shows the path after requesting a code

For real email delivery:

- set `RESEND_API_KEY`
- set a verified sender in `OTP_FROM_EMAIL`
- or let OTP fall back to `SIGNUP_FROM_EMAIL` if you intentionally share the sender config with the web app

Recommended local-tool/bootstrap defaults:

```env
DASHBOARD_AUTH_MODE=email_otp
OTP_ALLOWED_EMAILS=developer@example.com
OTP_DEV_MODE=log
OTP_EXPIRY_MINUTES=15
```

### Bypass Auth

Use bypass only for local-only development when you explicitly want no login wall:

```env
DASHBOARD_AUTH_MODE=bypass
```

Legacy compatibility still exists:

```env
BYPASS_OAUTH=true
```

But prefer `DASHBOARD_AUTH_MODE=bypass` going forward.

Detailed setup and troubleshooting:
- [SYSTEM/docs/OAUTH_SETUP.md](SYSTEM/docs/OAUTH_SETUP.md)

---

## 📖 Documentation

### User Guides
- **[First Agent Tutorial](SYSTEM/docs/FIRST_AGENT_TUTORIAL.md)** - Define, create, test, and improve a first ClawMax agent
- **[Release Status](SYSTEM/docs/STATUS.md)** - Stable version, current 2.0 candidate, and remaining release gates
- **[Testing Guide](SYSTEM/docs/TESTING_GUIDE.md)** - Unit, API, integration, and manual testing
- **[Release Checklist](SYSTEM/docs/RELEASE_CHECKLIST.md)** - Final pre-release validation
- **[Security Guide](SYSTEM/docs/SECURITY.md)** - Security best practices

### Developer Resources
- **[System Documentation](SYSTEM/docs/README.md)** - Architecture and development
- **[Plugin Guide](PLUGINS/README.md)** - Public plugins, plugin creation, and host-contract boundaries
- **[Plugin Authoring Guide](PLUGINS/PLUGIN_AUTHORING_2_0.md)** - Manifest, records, capabilities, loading, and diagnostics
- **[Partner Contribution Guide](PARTNERS/README.md)** - Partner creation, shipped examples, secrets, consent, and Activity Export
- **[Known Issues](SYSTEM/docs/KNOWN_ISSUES.md)** - Active bugs and workarounds
- **[Backlog](SYSTEM/docs/BACKLOG.md)** - Prioritized backlog and roadmap

### Specifications
- **[TEMPLATE.md Format](https://github.com/Maximilien-ai/templates/blob/main/spec/template-spec.md)** - Template specification
- **[WORKFLOW.md Format](https://github.com/Maximilien-ai/workflows/blob/main/spec/workflow-spec.md)** - Workflow specification

### OpenClaw Integration
- **[OpenClaw Docs](https://docs.openclaw.ai)** - Core platform documentation
- **[Agent Configuration](https://docs.openclaw.ai/agents)** - Agent setup and skills
- **[Gateway Setup](https://docs.openclaw.ai/gateway)** - WebSocket gateway for chat

---

## 🧪 Testing

ClawMax includes hundreds of checks across unit, contract, API, validation, and
live integration suites. The wrapper prints the exact current total:

```bash
# Common validation commands (from the repository root)
npm --prefix SYSTEM/dashboard ci  # once after checkout or lockfile changes
./lint.sh && ./build.sh && ./test.sh --coverage

# Unit + API tests (no LLM cost)
./test.sh

# + Integration tests with live agents (~$0.03, requires keys)
./test.sh integration

# Check dashboard status
./SYSTEM/status.sh
```

The suite covers server and client units, public plugin contracts, API and
security boundaries, validation, shell/package behavior, and the ClawMax System
Test template's live agent DAG execution.

The root test command starts/reuses the local dashboard and forwards the existing
port environment variables. Coverage alone does not enable live-model or
validation lanes. For the full RC gate, explicitly run
`./test.sh integration --with-validation --coverage`; live model calls may cost
money, and validation modifies local data. Use a development/test workspace,
not a client instance.

`lint.sh` runs correctness-focused ESLint checks on dashboard client/server/scripts,
the server TypeScript check, command contract tests, and root shell syntax checks.
It does not auto-format files or claim a clean full-client type-check; that
separate check currently has known baseline errors.

See **[TESTING_GUIDE.md](SYSTEM/docs/TESTING_GUIDE.md)** for full details.

---

## 🛠️ Development

### Project Structure

```
clawmax/                        # ClawMax repo root
├── WORKSPACES/                 # All ClawMax-managed workspaces (v1.0.2+)
│   ├── default/                # Default workspace
│   │   ├── AGENTS/             # Agent configurations
│   │   ├── WORKFLOWS/          # Workflow definitions
│   │   ├── ORG/                # Organization files
│   │   └── TEMPLATES/          # Workspace-local templates (optional)
│   └── TEMPLATES/              # Shared workspace templates
├── TEMPLATES/                  # Global system templates (shared across all workspaces)
│   ├── agents/                 # System agent templates
│   └── organizations/          # System organization templates
├── SYSTEM/
│   ├── dashboard/              # Main dashboard application
│   │   ├── server/             # Express API server
│   │   │   ├── index.ts        # Server entry point
│   │   │   ├── routes/         # API routes
│   │   │   └── lib/            # Business logic
│   │   └── client/             # React frontend
│   │       └── src/
│   │           ├── pages/      # Main page components
│   │           └── components/ # Reusable components
│   ├── docs/                   # Documentation
│   ├── start.sh                # Start dashboard
│   ├── stop.sh                 # Stop dashboard
│   ├── status.sh               # Check status
│   └── test.sh                 # Run tests
├── setup.sh                    # Automated installation script
├── LICENSE                     # MIT License
└── README.md                   # This file
```

### Development Commands

```bash
# Start in development mode (hot reload)
./SYSTEM/start.sh --follow

# Stop the dashboard
./SYSTEM/stop.sh

# Check if dashboard is running
./SYSTEM/status.sh

# Run tests
./test.sh --coverage

# Lint and build the dashboard
./lint.sh
./build.sh
```

### Tech Stack

- **Frontend**: React 18, TypeScript, Tailwind CSS, Vite
- **Backend**: Node.js, Express, TypeScript
- **Storage**: File-based (markdown files with YAML frontmatter)
- **Communication**: WebSocket (via OpenClaw Gateway), REST API
- **Testing**: Custom test framework with curl + jq

---

## 🔒 Security

ClawMax follows security best practices:

- **Token Authentication** - Dashboard token required for API access
- **Local-first** - All data stored locally, no external services
- **Workspace Isolation** - Each workspace is completely independent
- **Input Validation** - All user inputs validated and sanitized
- **No Secret Commits** - `.env` and token files in `.gitignore`

**For detailed security information**, see [SECURITY.md](SYSTEM/docs/SECURITY.md).

**To report security issues**: Please email security@clawmax.ai (do not open public issues).

---

## 🐛 Known Issues

See **[KNOWN_ISSUES.md](SYSTEM/docs/KNOWN_ISSUES.md)** for active issues and workarounds.

---

## 🗺️ Roadmap

- **Now** — Complete RC46 hands-on, external-environment, provider, and controlled resource-soak evidence
- **Next** — Promote the exact accepted 2.0 source and images, then align stable release documentation
- **Later** — Continue plugin actions, partner receiver pilots, provider validation, and the active backlog

**Full backlog**: [BACKLOG.md](SYSTEM/docs/BACKLOG.md)

---

## 🤝 Contributing

We welcome contributions! Whether it's bug fixes, new features, or documentation improvements.

### How to Contribute

1. **Fork the repository**
2. **Create a feature branch** (`git checkout -b feature/amazing-feature`)
3. **Make your changes**
4. **Run tests** (`./SYSTEM/test.sh`)
5. **Commit your changes** with a lowercase Conventional Commit prefix (`git commit -m 'docs: improve extension guide'`)
6. **Push to branch** (`git push origin feature/amazing-feature`)
7. **Open a Pull Request**

### Development Guidelines

- Write tests for new features
- Follow existing code style (TypeScript, React best practices)
- Update documentation for user-facing changes
- Keep commits focused and descriptive

---

## 📄 License

ClawMax is released under the [MIT License](LICENSE).

```
Copyright (c) 2026 ClawMax AI LLC

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
```

---

## 🙋 Support

### Getting Help

- **Documentation**: [SYSTEM/docs/](SYSTEM/docs/)
- **Issues**: [GitHub Issues](https://github.com/Maximilien-ai/clawmax/issues)
- **Blog**: [ClawMax Launch Post](https://maximilien.substack.com/p/clawmax-openclaw-to-the-max)
- **Launch Talk**: [AI Agents 1:1 Event](https://luma.com/hovkz2i1)
- **Talk Recording**: [Google Drive](https://drive.google.com/file/d/1OZAC0d-qMAHsLP-GLp48QQyde_ECJxVy/view?usp=drive_link)
- **LinkedIn Stream**: [Event Page](https://www.linkedin.com/events/aiagents-11-aiassistants-opencl7438349612089851904/theater/)
- **OpenClaw Docs**: [https://docs.openclaw.ai](https://docs.openclaw.ai)

### Commercial Support

Visit **[ClawMax.ai](https://clawmax.ai)** for commercial offerings:

**ClawMax Cloud**
- Fully managed multiagent orchestration platform
- Deploy teams from 35+ templates in minutes
- Built-in workflow DAG visualization and monitoring
- Shipables.dev skill marketplace integration
- No infrastructure to manage

**ClawMax On-Premise**
- Run ClawMax entirely on your own infrastructure
- Full data sovereignty — all agent data, conversations, and API keys stay within your network
- Works behind corporate firewalls with no external dependencies
- Deploy via Docker, Kubernetes, or bare metal
- Connect to your own LLM endpoints (Azure OpenAI, AWS Bedrock, self-hosted models)
- Integrate with internal tools (Jira, Confluence, Slack, custom APIs) via skills
- Ideal for personal use and regulated industries (finance, healthcare, government) requiring data residency

**ClawMax Enterprise**
- Everything in On-Premise, plus:
- Custom agent templates and workflows tailored to your organization
- Priority support with SLA
- SSO/SAML authentication
- Dedicated success manager
- Training and onboarding for your teams

For pricing and inquiries: **contact@clawmax.ai** | **[clawmax.ai](https://clawmax.ai)**

---

## 🌟 Acknowledgments

ClawMax is built on top of [OpenClaw](https://openclaw.ai), the open-source AI agent platform.

Special thanks to:
- The OpenClaw team for the core agent framework
- All contributors who helped shape ClawMax
- Early adopters who provided valuable feedback

---

**Built with ❤️ by the Maximilien.ai ClawMax team**

🦞 **Powered by OpenClaw** | 🚀 **Ready to take for a spin** | 📖 **Well Documented**

<!-- yarkr:install:start -->
## Install with Yarkr

This repo is indexed on [Yarkr](https://yarkr.com/arks/maximilien-ai/clawmax) as the ark [maximilien-ai/clawmax](https://yarkr.com/arks/maximilien-ai/clawmax), so its skills install into Claude Code, Codex, Cursor and other agent harnesses with one command.

### CLI

Install the whole ark, which Yarkr keeps equal to this repo:

```bash
npx yarkr-cli sync maximilien-ai/clawmax
```

Or add individual skills:

```bash
npx yarkr-cli add skill:maximilien-ai/clawmax/clawmax-mail
npx yarkr-cli add skill:maximilien-ai/clawmax/clawmax-resend
npx yarkr-cli add skill:maximilien-ai/clawmax/clawmax-secret-test
```

No Node.js? `curl -fsSL https://yarkr.com/install.sh | sh` (macOS, Linux) or `irm https://yarkr.com/install.ps1 | iex` (Windows PowerShell) installs `yarkr` as a standalone binary; then type `yarkr` in place of `npx yarkr-cli`.

### MCP

Connect your agent to the ark over MCP:

```bash
npx yarkr-cli mcp add maximilien-ai/clawmax
```

Or point any MCP client at `https://api.yarkr.com/functions/v1/api/mcp/o/maximilien-ai/clawmax`.
<!-- yarkr:install:end -->
