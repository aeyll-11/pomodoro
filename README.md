# Pomodoro

A simple Pomodoro timer that lives in your Mac's menu bar. Work in focused sprints, take breaks, and keep track of how much you get done each day.

Requires macOS 14 (Sonoma) or later.

## Build & Install

Build the app bundle and copy it to your Applications folder:

```bash
# 1. Build the .app bundle
./scripts/build-app.sh

# 2. Install to Applications
cp -R .build/Pomodoro.app /Applications/

# 3. Launch
open /Applications/Pomodoro.app
```

Now it's in Launchpad and Finder like any other app. To have it start automatically, open **Settings → Behavior → Launch at Login**.

To run without installing (just try it):

```bash
open .build/Pomodoro.app
```

## Getting Started

Open the app — the timer appears in your menu bar (top-right of the screen). There's no Dock icon; click the menu bar item any time to open the panel.

## The Timer

Click the menu bar item, then:

- **Start** — begin a work session.
- **Pause / Resume** — take a moment without losing your spot.
- **Skip** — jump straight to the next break or work session.
- **Reset** — start the current session over.

The panel shows what you're doing (work or break), the time left, and a progress bar. A **Today** counter shows how many work sessions you've finished today.

## Choosing a Routine

Pick a preset from the dropdown:

- **Classic** — 25 min work, 5 min break, longer break every 4 rounds.
- **50/10** — 50 min work, 10 min break.
- **Deep Work** — 90 min work, 20 min break.
- **Custom** — set your own work and break lengths in Settings.

The timer automatically moves from work to break and back, with a longer break after a few rounds.

## Floating Widget

Turn on **Floating Widget** to keep a small timer pill on your screen while you work.

- **Drag** it anywhere you like.
- **Click** it to pause or resume.
- **Right-click** for quick controls (start, pause, skip, reset).

You can give the widget a custom image (like a photo or GIF) in Settings.

## Settings

Open **Settings** from the panel to:

- Choose a preset or set custom work / break times.
- Turn notifications, sound, and the screen flash on or off.
- Pick a custom widget image.
- Auto-advance to the next session automatically.
- Launch the app at login so it's always ready.

## Stats

Open **Stats** to see your last 7 days as a chart, your current streak, and a history of your sessions — a quick way to see how consistent you've been.

## Quitting

Click **Quit** in the panel to close the app.
