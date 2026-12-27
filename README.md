<div align="center">

<img src="docs/images/icon.png" width="120" alt="Claude Usage Tracker icon" />

# Claude Usage Tracker

**A tiny native macOS menu bar app that shows your Claude usage limits at a glance.**

[![Release](https://github.com/AmirNcode/claude-usage-tracker-mac/actions/workflows/release.yml/badge.svg)](https://github.com/AmirNcode/claude-usage-tracker-mac/actions/workflows/release.yml)
![Platform](https://img.shields.io/badge/macOS-14%2B-blue)
![Swift](https://img.shields.io/badge/Swift-AppKit%20%2B%20SwiftUI-orange)
![License](https://img.shields.io/badge/license-MIT-green)

<img src="docs/images/menubar.png" height="26" alt="Menu bar showing a usage ring with 68% over 62%" />

</div>

---

Claude Usage Tracker lives in your menu bar as a compact progress icon plus two
stacked numbers:

```
 ◔  68%    ← top: how much of your current 5-hour session window you've used
    62%    ← bottom: how much of your 7-day weekly limit you've used
```

- **Outer ring** of the icon — **5-hour session** usage; turns **orange at 80%**.
- **Inner pie** of the icon — **7-day weekly** usage; turns **yellow at 80%**.
- Both turn **red at 100%**. Below 80% the icon stays monochrome to match the menu bar.

Click it for the exact reset times, and open **Settings** to log in, pick colors,
and tune the refresh rate.

## Features

- 🧮 **Session & weekly usage** in the menu bar, updated automatically — a
  ring + pie progress icon and two stacked percentages in a ~56 pt-wide item.
- 🎨 **Custom colors** for each percentage, with optional **threshold highlighting** —
  at **80%** the session turns **orange** and the weekly turns **yellow**, and both
  turn **red at 100%** so you notice before you run out.
- 🔌 **Connect your Claude account** with a browser login, or let it read
  [Claude Code](https://claude.com/claude-code)'s session automatically if it's installed.
- 📈 **Usage stats** — a Stats window with a chart you can scope to the last
  **5 hours, 24 hours, or week**, plus a change-by-change log, so you can see how
  your prompting moves the needle.
- 🪶 **Native and lightweight** — Swift + AppKit/SwiftUI, no Electron, ~1 MB, negligible memory.
- 🚀 **Launch at login**, configurable refresh interval, and a clean Settings window.

## Menu

Clicking the menu bar item shows:

```
Session   58% - 16:29       ← used % and when the 5-hour window resets (local time)
Weekly    6%  - Mon 05:59   ← used % and when the weekly window resets (local time)
──────────────
Stats…
Refresh Now
Settings…
Quit
```

## Usage stats

<div align="center">
<img src="docs/images/stats.png" width="460" alt="Usage Stats window with a timeline chart and change log" />
</div>

**Stats…** opens a window with a line chart of session/weekly usage over time, plus
a timeline that logs each change — e.g. `Jun 15 13:16 — Session 94% (+78) · Weekly
9% (±0)`. While the window is open the app samples more often so prompt-driven jumps
show up quickly.

When Codex is connected, a **Claude / Codex** switch above the chart picks whose usage
the chart and timeline show. Codex readings are recorded only while its gauge is on.

The chart has a range selector above it:

| Range | Shows | Good for |
|-------|-------|----------|
| **5 hours** | the trailing 5 hours, hourly ticks | watching the current session window burn down |
| **24 hours** | the trailing day, 4-hourly ticks | today's shape — when you worked, when it reset |
| **Week** | the trailing 7 days, daily ticks | the weekly limit's trend (the default) |

The choice is remembered between launches. Readings are only stored when a
percentage actually changes, so the chart holds the last known value flat across
quiet stretches instead of leaving gaps. The timeline below the chart always lists
the full history, regardless of the selected range.

> [!NOTE]
> The usage endpoint only reports the **aggregate** session/weekly percentages —
> there's no per-message breakdown. So Stats shows *when usage changed and by how
> much*, which you can line up with what you were doing; it can't attribute a jump
> to one specific prompt. History is stored locally for the last 14 days.

### Fixing a gap

If the app was asleep, logged out, or rate-limited for a while, it records nothing
for that stretch and the chart draws a straight line from the last reading to the
next one — which can look like a slow decline that never happened. **Settings → Data**
fixes it two ways:

- **Manual entry** — pick a time, type the session and/or weekly percentage, and it
  lands in the history at that point. Use it to mark what the app missed, e.g. the
  `Session 0%` at the moment your 5-hour window reset. Blank fields leave that
  series unset; the menu bar is untouched and keeps showing live values.
- **Reset charts** — erases all stored readings and restarts from the current one,
  for when the history is too tangled to patch.

## Install

### Download (recommended)

1. Grab the latest `ClaudeUsageTracker.dmg` from
   [**Releases**](https://github.com/AmirNcode/claude-usage-tracker-mac/releases).
2. Open it and drag **Claude Usage Tracker** to **Applications**.
3. First launch: because the app isn't notarized yet, right-click it →
   **Open** → **Open** to bypass Gatekeeper (only needed once).

### Build from source

Requires macOS 14+ and the Swift toolchain (Xcode Command Line Tools are enough —
no full Xcode needed).

```sh
git clone https://github.com/AmirNcode/claude-usage-tracker-mac.git
cd claude-usage-tracker-mac
make install      # build the .app, copy to /Applications, launch
```

Other targets:

```sh
make test         # run the unit tests
make app          # build build/ClaudeUsageTracker.app
make dmg          # build a distributable build/ClaudeUsageTracker.dmg
make status       # print current usage in the terminal (no GUI)
```

## Connecting your account

The app needs a Claude token to read usage. It tries, in order:

1. **Your own login** — open **Settings → Account → Log in with Claude…**. A browser
   window opens; approve access, copy the code it shows, and paste it back into the app.
   The app stores its own token in your Keychain and refreshes it automatically.
2. **Claude Code's session** — if you have [Claude Code](https://claude.com/claude-code)
   installed and logged in, the app reads its Keychain token (read-only — it never
   modifies or refreshes Claude Code's credentials).

> [!IMPORTANT]
> There is no official public usage API. This app uses the same private endpoint
> and OAuth client that Claude Code uses. That means the login flow is
> **unofficial and may break or change** at any time, and could be subject to
> Anthropic's terms. The Claude Code fallback keeps the app working even if the
> login flow stops working. Use at your own discretion.

## ChatGPT / Codex usage

If the [Codex CLI](https://github.com/openai/codex) is installed and logged in with
a ChatGPT plan (Plus, Pro, …), a **second gauge** appears to the right of Claude's
with the same layout: outer ring = Codex's 5-hour window, inner pie = its weekly
limit. The menu gets a **ChatGPT** section with both reset times.

A thin divider separates the two gauges. Between each chart and its percentages
you’ll see an orange crab for Claude and a blue astronaut for ChatGPT/Codex.
Each mascot reacts to its own higher usage reading (session or weekly).
At 50% it focuses, at 75% it looks tired, at 90% it looks exhausted, and at
100% it sleeps. It perks up again as usage drops. These expressions work
independently of the color highlighting setting.

The app reads `~/.codex/auth.json` (or `$CODEX_HOME/auth.json`, if that variable is
set in the app's own environment, which a shell profile doesn't do) **read-only** and
calls the same `chatgpt.com/backend-api/wham/usage` endpoint the CLI's `/status`
uses. It never refreshes Codex's token — Codex rotates it on use, so if it expires
just run `codex` once. API-key logins have no usage windows and are ignored.
Turn the gauge off in **Settings → Account → ChatGPT / Codex**.

## Settings

Settings open in a window with a permanent left sidebar for navigating between
sections.

| Section | Options |
|---------|---------|
| **Account** | Connection status, last refreshed time, last error, Log in / Log out, ChatGPT/Codex gauge toggle |
| **Appearance** | Threshold highlighting (session orange / weekly yellow ≥80%, red ≥100%), custom colors for session & weekly % |
| **General** | Launch at login, refresh interval (1–15 min), Refresh now |
| **Data** | Manual entry (backfill a reading at a chosen time), Reset charts — for Claude or Codex |
| **About** | Version, links to this repo and the issue tracker |

## How it works

```
┌─────────────┐   token    ┌──────────────┐   GET /api/oauth/usage   ┌──────────┐
│ AuthManager │ ─────────▶ │  UsageClient  │ ───────────────────────▶ │ Anthropic │
│  OAuth /    │            │ (cache-free,  │                          │  usage    │
│ Claude Code │ ◀───────── │  429 backoff) │ ◀─────────────────────── │ endpoint  │
└─────────────┘            └──────────────┘      five_hour/seven_day  └──────────┘
```

It polls every few minutes (5 by default), backs off and respects `Retry-After`
when rate-limited, and refreshes immediately when your Mac wakes from sleep.
Usage windows change slowly, so a low polling rate is plenty and avoids tripping
the endpoint's rate limit.

The codebase is split for testability:

```
Sources/UsageCore/            pure, unit-tested logic: API parsing, formatting,
                              usage levels, OAuth/PKCE, token model, usage client
Sources/ClaudeUsageTracker/   app shell: menu bar, SwiftUI settings, auth, keychain
Tests/UsageCoreTests/         assertion-based test runner (CLT toolchain ships no XCTest)
scripts/                      icon generation, .app bundling, DMG packaging
.github/workflows/release.yml tag a vX.Y.Z → builds, tests, attaches a DMG to the release
```

## Troubleshooting

- **`–%` over `–%` (empty rings) in the menu bar** — not connected. Open Settings → Account and log in,
  or install and log in to Claude Code.
- **Numbers look frozen** — check Settings → Account → *Last error*. If you see
  "Rate limited", the app is backing off and will recover automatically; increasing
  the refresh interval helps.
- **Diagnostics** — errors are appended to `~/Library/Logs/ClaudeUsageTracker.log`.

## Contributing

Issues and PRs welcome. Run `make test` before submitting. The pure logic in
`Sources/UsageCore` is covered by tests; please keep it that way.

## License

[MIT](LICENSE) © 2026 Amir
