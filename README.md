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

## How to use it

- **Open it:** double-click **Baro** (the grey dial icon) in your Applications
  folder. No window opens; a small moving graph appears in the menu bar, left of your
  other icons. Each bar is one update of CPU use (one a second, unless you choose
  slower updates in Settings), the newest on the right.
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
  often it updates, light or dark, and whether Baro opens at login.
- **Colours:** blue is normal, amber means busy (70% and up), red means near the limit
  (90% and up). For RAM the colour follows memory pressure, because a Mac fills spare
  memory on purpose.
- **Quit:** "Quit Baro" at the bottom of the menu.
- **Start at login:** switch on "Open Baro at login" in Settings, and it starts by
  itself after every restart.

## Status

**Phase 4 done (2026-12-05), version 0.7.5:** all four side panels, temperatures, both
icon styles, CPU speed, SSD health, the Settings window, start at login, the short name
Baro, its own app icon and an icon beside each menu row. A full check of the app on 5 December
fixed the light/dark setting in the menu and two reading mistakes (see the dev log), and the
core bars now show each core's own work in colour. Temperature dots turn orange only from 80°C. The code is on GitHub:
https://github.com/Ava-AgentOne/Baro. Next: Phase 5, a release friends can install that tells
them about updates.

Plan and history: [DEV-LOG.md](DEV-LOG.md).

## Licence

Baro is free to use, copy, change and share under the MIT licence: see [LICENSE](LICENSE).
Whoever passes it on keeps the licence text with it; it comes without any guarantee.
