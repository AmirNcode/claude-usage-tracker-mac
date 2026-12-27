# Menu bar and windows

StatusBarView draws the AppKit status button content. AppDelegate supplies readings,
colors, menu items and tooltip text. Clicks pass through to the button.

Separate Claude (left) and ChatGPT (right) with a thin vertical divider.
Center each mascot between the chart edge and the wider of the two readings.
Use the orange crab for Claude and the blue astronaut for ChatGPT. UsageMascot uses 16 × 16 grids.
Claude alone keeps the compact layout without a mascot.

The outer ring and upper percentage represent five hours. The inner pie and lower
percentage represent the week. Reserve enough width for 100% and use monospaced
digits. Respect light and dark appearances. With thresholds enabled, warn at 80%
in orange for session and yellow for weekly, then red at 100%.

Use short English labels. Settings uses a sidebar. Stats pairs a chart with a timeline.

Each provider uses the higher available session or weekly percentage before rounding.
UsageMascot switches poses at 50% (focused), 75% (tired), 90% (exhausted) and
100% (resting). Below 50% or without readings, show the original artwork.
Keep these poses independent of the color warning thresholds.
