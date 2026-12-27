# UsageTracker

Native macOS 14+ menu bar utility for Claude and optional ChatGPT/Codex limits.
The Swift package, app bundle and source directory still use ClaudeUsageTracker.

- Read /Users/amir/Workspace/agent-kit/lessons.md at task start when available.
- Run `make test` for the UsageCore assertion suite and `swift build` for all targets.
- Run `make preview` for offline menu bar renders. Follow .agents/skills/verify/SKILL.md.
- Sources/UsageCore contains parsing, formatting, levels, history and clients.
- Sources/ClaudeUsageTracker contains AppDelegate, StatusBarView, UsageMascot,
  SwiftUI windows, account access and persistence.
- Tests/UsageCoreTests/main.swift registers test groups. Tests/MenuBarPreview isolates AppKit.
- See docs/PRODUCT.md, docs/DESIGN.md and docs/SECURITY.md before changing behavior.
- Never verify against live data or real accounts. Normal launch and status can read credentials.
- Ask first before merging, pushing to main, deploying, deleting, sending or changing live data.
  The release workflow runs on v* tags or manual dispatch. A main push alone does not release.
- Save with the handoff skill after each decision and commit, and before long steps.
- Use the learn skill when the user corrects the same thing twice.
- Done means tests pass, the verify skill was run and the report lists what was not checked.
