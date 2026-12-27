---
name: verify
description: Verify UsageTracker changes offline on macOS with synthetic usage data.
---

Never verify against live data or real people's accounts. Do not launch the regular
app, install it or use its status command for verification.

1. From the repo root run `make test` for core or test changes and `swift build`
   for Swift or package changes. Run both before reporting completion.
2. For menu bar changes run `make preview` on a Mac with a graphical session.
   It starts a standalone AppKit copy of the view with fixed readings and exits
   automatically. No sign-in, test account or manual shutdown is needed.
3. Inspect build/dual-dark.png and build/dual-light.png. Read left to right.
   Expect ring, orange crab, 3% over 5%, divider, ring, blue astronaut, 5% over 1%.
   Check both full previews for 100% over 82% and 9% over 100% at the same width.
   Compare dual, medium and full previews for equal space on either side of each mascot.
   Inspect usage-50, usage-75, usage-90 and full in both appearances. Expect focused
   eyes, tired eyes with sweat, X eyes and sleep with Zs respectively. The medium
   preview should show only the astronaut focused. The runner checks both windows.
   Check the visor, legs, text and rings for clipping.
4. Inspect build/single-dark.png and build/single-light.png. Expect only one
   ring with 3% over 5% and no mascot or divider. The runner also checks click pass-through.
5. The preview cannot exercise AppDelegate, menus, Settings, Stats, packaging or
   authentication. Report those as not checked unless verified in isolation.
   For docs and skills, check paths, links and commands against the repo.

Report Verified / Checks run / Where / Broken or odd / Not checked.
Blocked steps belong under Not checked.
