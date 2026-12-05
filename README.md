# Baro

A small app that lives in the Mac's menu bar, at the top right of the screen. Its icon
is a set of live bars that rise and fall with how hard the Mac is working. Click it and
a short menu opens with four rows: CPU, RAM, SSD and GPU, each with its live number.
Rest the mouse on a row and a panel opens beside it with the details: graphs, the
busiest apps, temperatures and speeds, in the spirit of the iStat Menus panels.

(It was called Barometer until 5 December 2026; Baro is the short form.)

It is built to grow and to move with you:

- Each row is a self-contained block. Network, battery, fans or power can be added later
  as new blocks without touching the others.
- Nothing about the Mac is typed in by hand. When it starts, the app asks the Mac what
  it has (chip, core groups and their names, memory, disks, fans, battery), so the same
  app fits this MacBook Pro today and a Mac Studio later.

## Get it

Baro needs a Mac with Apple Silicon (M1 or later) and macOS 14 or newer.

1. Download `Baro-<version>.dmg` from the
   [Releases page](https://github.com/Ava-AgentOne/Baro/releases/latest) (from version 0.8.0).
2. Open it and drag **Baro** onto **Applications**.
3. Open Baro from Applications. The first time, macOS says it can't check Baro, because Baro
   isn't signed through Apple's paid developer program: click **Done**, open **System
   Settings › Privacy & Security**, scroll down and click **Open Anyway**. This happens once.

After that Baro keeps itself up to date (see Updates below).

## How to use it

- **Open it:** double-click **Baro** (the grey dial icon) in your Applications
  folder. No window opens; a small moving graph appears in the menu bar, left of your
  other icons. Each bar is one reading of CPU use (one a second, unless you choose a
  slower refresh in Settings), the newest on the right.
- **Look closer:** click the graph. The menu shows your Mac's name and chip, then CPU,
  RAM, SSD and GPU, each with its own small blue icon, live numbers, temperatures and bars.
- **Side panels:** rest the mouse on any row and its panel opens beside the menu:
  - CPU: usage, temperature, the last 2 minutes, every core by group with its speed,
    busiest apps, load and uptime
  - RAM: what the memory is used for, pressure over the last 10 minutes, busiest apps, swap
  - SSD: used and free space, temperature, health and data written, read and write speed,
    the apps using the disk
  - GPU: usage, temperature, the last 2 minutes, memory
- **Settings:** choose "Settings…" at the bottom of the menu (or open Baro again from
  Applications). Pick the icon style (moving graph or core bars), colour or plain, how
  often it refreshes, light or dark, whether Baro opens at login, and whether it checks
  for new versions by itself.
- **Colours:** blue is normal, amber means busy (70% and up), red means near the limit
  (90% and up). For RAM the colour follows memory pressure, because a Mac fills spare
  memory on purpose.
- **Quit:** "Quit Baro" at the bottom of the menu.
- **Start at login:** switch on "Open Baro at login" in Settings, and it starts by
  itself after every restart.
- **Updates:** a minute after it starts, and every few hours after that, Baro checks its
  GitHub page for a new version. When there is one, a blue line appears at the top of its
  menu, and a window shows what's new (by itself once for each version, without taking the
  keyboard from what you're doing). **Install Now** downloads it, and Baro closes and opens
  again as the new version within a few seconds. Settings › Software update can switch the
  checks off or check now. Nothing about your Mac is sent: Baro only downloads a small file,
  and it installs only versions signed with Baro's own release key.

## Status

**Phase 5 under way (2026-12-05), version 0.8.0:** Baro now looks for new versions and installs
them when you say so (the line in the menu, the update window, and a Software update section in
Settings). Tested on this Mac with throwaway copies. The first release for friends, 0.8.0, comes
next: first as a test release tried on this Mac, then for everyone.

**Before that, Phase 4 (2026-12-05):** all four side panels, temperatures, both icon styles, CPU
speed, SSD health, the Settings window, start at login, the short name Baro, its own app icon
and an icon beside each menu row. A full check of the app on 5 December fixed the light/dark
setting in the menu and two reading mistakes (see the dev log), and the core bars show each
core's own work in colour. Temperature dots turn orange only from 80°C. The code is on GitHub:
https://github.com/Ava-AgentOne/Baro.

Plan and history: [DEV-LOG.md](DEV-LOG.md).

## For developers

`./build.sh` builds Baro with Apple's Command Line Tools (no Xcode needed).
`Scripts/test-update.sh` tests the updater on this Mac without the internet, and
`./release.sh` publishes a release; the first lines of each say how to use it. What's new in
each version is in [CHANGELOG.md](CHANGELOG.md).

## Licence

Baro is free to use, copy, change and share under the MIT licence: see [LICENSE](LICENSE).
Whoever passes it on keeps the licence text with it; it comes without any guarantee.
