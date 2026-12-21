# ClawMax Documentation

> Last updated: December 21, 2026

This source branch maintains **1.9.12** on OpenClaw v2026.6.11. The separate main/RC103 line owns 2.0. Start with [Status](STATUS.md) and [Cognee release evidence](planning/COGNEE_RELEASE_2026-12-20.md); publication, defaults and deployment are distinct gates.


See also [RC103 qualification](planning/RC103_QUALIFICATION_2026-12-21.md) and [archived release snapshots](planning/archive/README.md).

## Active Documents

| Document | Description |
|----------|-------------|
| [STATUS.md](STATUS.md) | Current version, state, and recent releases |
| [BACKLOG.md](BACKLOG.md) | Prioritized backlog, sprint items, and roadmap |
| [TESTING_GUIDE.md](TESTING_GUIDE.md) | Unit, API, integration, and manual testing guide |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | Active bugs and limitations |
| [OAUTH_SETUP.md](OAUTH_SETUP.md) | GitHub OAuth configuration guide |
| [SECURITY.md](SECURITY.md) | Security architecture and policies |
| [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) | Pre-release verification steps |
| [DEMO_VIDEOS.md](DEMO_VIDEOS.md) | Local demo video inventory and when to use it |
| [planning/HARDENING_SIMPLIFICATION_1_8_X.md](planning/HARDENING_SIMPLIFICATION_1_8_X.md) | Active `1.8.x` hardening, simplification, and backlog cleanup sprint plan |
| [planning/CLIENT_SIMPLIFICATION_SPRINT_2026-05-27_28.md](planning/CLIENT_SIMPLIFICATION_SPRINT_2026-05-27_28.md) | Two-day simplification plan for the main client console surfaces |
| [architecture/DASHBOARD_RUNTIME_SPLIT.md](architecture/DASHBOARD_RUNTIME_SPLIT.md) | Investigation note for the 2-container vs 3-container dashboard runtime split |
| [operations/TEMPLATE_CATALOG_AUDIT_2026-05-24.md](operations/TEMPLATE_CATALOG_AUDIT_2026-05-24.md) | First catalog audit pass for template lane/filesystem assumptions |
| [operations/MOBILE_AUDIT_2026-05-24.md](operations/MOBILE_AUDIT_2026-05-24.md) | Focused narrow-width audit pass for high-traffic dashboard surfaces |

## Specifications (External)

| Spec | Repository |
|------|------------|
| [TEMPLATE.md Format](https://github.com/Maximilien-ai/templates/blob/main/spec/template-spec.md) | [Maximilien-ai/templates](https://github.com/Maximilien-ai/templates) |
| [WORKFLOW.md Format](https://github.com/Maximilien-ai/workflows/blob/main/spec/workflow-spec.md) | [Maximilien-ai/workflows](https://github.com/Maximilien-ai/workflows) |

## Hackathon Notes

| Event | Date | Plan |
|-------|------|------|
| [Deep Agents Hack](hacks/deep-agents-hack/PLAN.md) | March 27, 2026 | Template wizard, 14 templates, Shipables |
| [Multimodal Frontier Hack](hacks/multimodal-frontier-hack-mar28/PLAN.md) | March 28, 2026 | Research desk template, multimodal |
| [OpenClaw Hack Day](hacks/openclaw-hack-day-mar25/SESSION_SUMMARY.md) | March 25, 2026 | RAG team, weave-cli skills |

## Other

| Directory | Contents |
|-----------|----------|
| `architecture/` | System design docs |
| `features/` | Feature design docs |
| `operations/` | Ops and deployment guides |
| `planning/` | Sprint plans (current in root, completed in `archive/`) |
| `presentations/` | Demo, talk, and workshop materials; latest deck: `mango-grove-estate-workshop-jul-2026/index.html` |
| `videos/` | Local backup demo videos for workflow execution and add-agent walkthroughs |
| `archive/` | Historical docs no longer actively maintained |
