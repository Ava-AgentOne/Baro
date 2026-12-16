# Baro — dev log

Called Barometer until 2026-12-05 (see "Phase 4, part 2" below).

**Status (2026-12-07):** Phase 5 done: **Baro is released to everyone** on its GitHub page,
https://github.com/Ava-AgentOne/Baro/releases/latest. First 0.8.0, then the same day 0.8.1, which
replaced the release key because the old one ended up in a chat log. **0.9.0** (2026-12-07) added
the Network reading and readings on hover; **0.10.0, released the same day, adds Battery**, a
5m/1h/12h/1d switch on the graphs with a day of saved readings, and memory used on the RAM graph.
This Mac runs it (last entries). Baro looks for new versions by itself and installs them when asked. It has all four side panels (CPU, RAM, SSD, GPU), temperatures, CPU speed, SSD health, both menu bar
icon styles, the Settings window with start at login, its own app icon (the dial on grey) and a
blue icon beside each menu row; a full audit on 2026-12-05 fixed four bugs. Next, when the owner
asks: the blocks under "Later" or the Mac Studio day. Each new version goes out the same way:
a test release first, then promoted.

## Roadmap

- [x] **Phase 0 — Name and plan** (2026-12-04)
- [x] **Phase 1 — Pictures first.** Mockups of the menu bar icon (two or three bar
      styles, on a light and a dark menu bar), the open menu with its four rows, and the
      RAM hover panel. Approved before any code. *Approved 2026-12-04: icon styles B
      and D, plus the menu and RAM panel.*
- [x] **Phase 2 — First working app.** The moving CPU graph (style B) live in the menu
      bar; click → the Mac's name and chip, then CPU, RAM, SSD and GPU rows with live
      numbers and bars; Quit. Installed in /Applications, built on the module structure.
      *Done 2026-12-05 (v0.1.0).*
- [x] **Phase 3 — Hover panels, temperatures and the core-bars icon (style D)**, one
      panel per row, in the spirit of the iStat Menus screenshots:
      *2026-12-05: all four panels, temperatures and the core-bars icon built (v0.3.0);
      CPU speed added in v0.4.0; SSD health in v0.5.0. Phase 3 done.*
  - CPU: history graph (user and system), one ring per core grouped by core type (the
    names come from the Mac: "Super" and "Performance" on this M5 Pro), speed,
    temperature, busiest apps, load, uptime
  - RAM: pressure ring, memory ring with app / wired / compressed / free, busiest apps,
    swap
  - SSD: used / purgeable / free, read and write speed graph, busiest apps by disk use,
    health and temperature
  - GPU: usage, memory, temperature, plus speed and frame rate where the Mac reports them
- [x] **Phase 4 — Finishing.** Settings: icon style (moving graph or one bar per core),
      colour or plain (black/white), appearance (automatic, light or dark), refresh
      speed. Start at login, app icon, About. *Done 2026-12-05: Settings and start at
      login (v0.6.0), then the short name Baro and the app icon (v0.7.0).*
- [x] **Phase 5 — Release on GitHub for friends.** A public download page; the app
      checks for updates and installs them after a pop-up, the same way PenPilot does.
      Test release first, then the real one. Before it: decide on a paid Apple account
      (see 2026-12-04 below), check which Macs and macOS versions the friends have, pick
      a licence, scrub the history of personal details. *Started 2026-12-05: plan and
      pictures, then the updater, built and tested in 0.8.0. The licence (MIT) is done, and
      every commit in the public history carries only the GitHub noreply address. The release
      key and the test release followed, and the test release updated this Mac. Done
      2026-12-06: 0.8.0 released to everyone, without a paid Apple account (the owner's
      choice). The same day 0.8.1 replaced the release key, also released to everyone. Still
      open: which macOS the friends' Macs run (Baro asks for 14 or newer).*
- [x] **Network** (2026-12-07, 0.9.0, released the same day).
- [x] **Battery** (2026-12-07, 0.10.0, released the same day).
- [x] **Temperature graphs** for the CPU and GPU (asked 2026-12-08, before Fans and the Neural
      Engine): his pick, option 1, built the same day (0.11.0, released the same day).
- [x] **Fans** (2026-12-08): pictures approved with one change (the row above Battery), built into
      0.11.0 the same day (released the same day). The Neural Engine is dropped: "no need for the
      NPU". Network speeds in bits (with a choice in Settings) came in the same release.
- [x] **Device batteries** (asked 2026-12-10: mouse, keyboard, game controller): his pick 1, one
      Devices row under Battery, built the same day (0.12.0, not committed yet).
- [x] **Game overlay, for version 1.0** (asked 2026-12-11): he liked all three layouts ("I love all
      of them A, B, C"), so all three are choices; built the same day as 1.0.0 with 0.12.0's Devices
      (not committed yet).
- [ ] **Later:** Power (watts).
- [ ] **Mac Studio day:** install it, check that its core groups and sensors appear by
      themselves, add its sensor names to the table.

## 2026-12-04 — Phase 0: name and plan

**Request:** a menu bar app whose icon shows live bars; a click opens a simple menu with
CPU, RAM, SSD and GPU; hovering a row shows more detail. Five iStat Menus screenshots
were given as the example (CPU, memory, disk, GPU panels, and a small bar-graph icon).
It should be well structured so more readings can be added later, and adapt when moving
to a new Mac (a Mac Studio M5 Max is being considered).

**Name: Barometer.** The bars in the menu bar plus "meter", and a barometer reads
pressure, the headline number of the RAM panel. The shortlist was Barometer, Redline,
Telemeter and Readout; a web search found no Mac monitor app using any of them. Names
already used by Mac monitors, so avoided: Stats, iStat Menus, Pulse, MacVitals,
MiniGauge, Activity Bar, and SiliconScope (which ruled out "Siliscope").

**What already exists (checked first):** Mac Status, the browser dashboard built on
2026-11-10, already reads every number Barometer needs on this Mac with no admin
password, and its own notes list "menu-bar version" as not built. Barometer is that
menu-bar version, built as a proper Mac app in Swift (like App Cleaner and Remux) rather
than a page in the browser. Its hardware lessons are copied into CLAUDE.md so they are
not relearned.

**This Mac (read 2026-12-04):** Apple M5 Pro (Mac17,8), macOS 27.0.1, 48 GB. The Mac
itself reports two core groups, "Super" x6 and "Performance" x12, the same names iStat
shows. Build tools: Swift 6.3.2 (Command Line Tools), no Xcode.

**How it will adapt to a new Mac:** when it starts, the app asks the Mac for its chip,
core groups and their names, memory, GPU cores, disks, fans and battery. Rows that don't
apply hide themselves (a Mac Studio has no battery). The only per-chip list is which
temperature sensor is which; on an unknown chip every reading still shows, with plain
sensor labels until its names are added.

## 2026-12-04 — Phase 1: pictures drawn

**Where:** a private design canvas, "Barometer mockups":
https://claude.ai/artifact/LP7i8uw2zkidEbVMuvN41T (summary in `Design/README.md`).

**What's on it**

- **Menu bar icon**, three styles moving with sample numbers, each zoomed in on a light
  and a dark menu bar, in colour and plain, plus a row at real size:
  - A · Four bars: one bar each for CPU, RAM, SSD and GPU, left to right
  - B · Moving graph: CPU over the last 16 seconds, like the fifth screenshot
  - C · Bars with letters: the four bars with C, R, S and G underneath
- **The menu**, dark and light: the Mac's name and chip at the top ("MacBook Pro ·
  Apple M5 Pro · 18 cores · 48 GB", read from the Mac, so a Mac Studio shows its own),
  then CPU, RAM, SSD and GPU rows, each with a short detail line, its number and a thin
  bar, then Settings and Quit.
- **The RAM panel**, open beside the hovered RAM row: two dials (pressure 17% "Normal";
  used 50%, split into app, wired and compressed memory), the four amounts, a 10-minute
  pressure line, the six busiest apps, and swap. The icon sits near the right edge of
  the screen, so the Mac opens the panel on the menu's left side.

**Colour decisions:** blue is always the main number, orange the second, aqua the third,
grey is empty space. In colour mode the icon's bars turn amber at 70% and red at 90%.
Checked with the dataviz palette validator against the light (#f4f4f6) and dark
(#232326) menu backgrounds: passes for colour-blind separation in both; in light mode
orange and aqua are pale, which is fine because every coloured part has a labelled
amount next to it.

**Stand-ins:** letter squares stand for the real app icons; the numbers come from the
iStat screenshots.

**Waiting for:** the icon style (A, B or C), colour or plain, and any changes to the menu
or the RAM panel.

## 2026-12-04 — Phase 1 feedback and the release question

**Icon.** Style B, the moving CPU graph, is the pick. New request: a style where each bar
is one CPU core, going up and down with that core's use, "using color temp". Drawn two
ways, because that can mean two things:

- **D · Cores, heat:** the colour shows how hot each group of cores is (blue cool,
  amber from 60°C, red from 80°C). A Mac doesn't report a temperature for every single
  core, only for areas of the chip, so the 6 Super cores share one colour and the 12
  Performance cores another. If the sensors can't be tied to the groups (to be tested),
  all bars share the CPU temperature.
- **E · Cores, level:** the colour climbs with each bar, like a music level meter: blue
  at the bottom, amber higher up, red at the top.

On this Mac that is 18 bars, 6 Super then 12 Performance with a small gap between. On a
Mac with more cores the icon gets more bars by itself.

**Plain:** the black bars stay as a choice: a Colour / Plain setting (black on a light
menu bar, white on a dark one).

**Menu and RAM panel:** good as a start, with dark and light versions; appearance becomes
a setting (automatic, light or dark). Styles A and C were not picked; they stay on the
canvas as a record.

**Release goal:** once built, publish it on GitHub so friends can use it and get updates.
Plan (Phase 5): the same method PenPilot has used since 2026-10-19: a public releases
page with an update feed; the app checks it, downloads the new version, checks it is
intact, swaps itself and restarts, after a pop-up. No paid Apple account is needed for
that. The catch: without one, a friend's very first open needs System Settings › Privacy
& Security › Open Anyway, once. A paid Apple developer account (about $99 a year)
removes that step, but Apple then writes the account holder's name into the app's
signature: a personal name, or a company name with a company account. Decide before
release.

**New Macs (question asked):** the app reads the Mac's chip, core groups and their names,
memory and disks each time it starts, so usage, memory, disk and GPU numbers work on a
new chip without an update. What can need a small update on a brand-new chip: which
temperature sensor is which, and CPU/GPU speeds, because Apple sometimes renames these.
Until then those few readings show as plain or hide; nothing wrong is shown and the app
keeps running. The fix reaches friends through the update pop-up.

## 2026-12-04 — Phase 1 approved

**Pick:** D, one bar per core in heat colours, over E. The app will offer two icon
styles: B, the moving CPU graph (the default), and D, the core bars. Both come in Colour
or Plain.

**Saved:** the approved canvas files are copied into `Design/phase1-canvas/`, so the
exact sizes and colours are kept in this folder too.

**Next, Phase 2 (first working app):** Barometer appears in the menu bar with the moving
CPU graph. A click opens the menu: the Mac's name and chip, then live CPU, RAM, SSD and
GPU numbers with their bars, then Quit. It runs from /Applications and is measured to
make sure it uses almost no CPU itself. The hover panels, temperatures and the
core-bars icon follow in Phase 3.

## 2026-12-05 — Phase 2: first working app (v0.1.0)

**What you see:** Barometer is in Applications. Opened, it puts a small moving graph in
the menu bar (style B: one bar per second of CPU use, the last 16 seconds). Clicking it
opens the menu: "MacBook Pro" and "Apple M5 Pro · 18 cores · 48 GB" at the top (read
from the Mac), then CPU, RAM, SSD and GPU with live numbers, a short detail line and a
thin bar, then Quit. Resting the mouse on a row highlights it and opens a side panel,
which for now says "The RAM panel arrives in Phase 3".

**Built:** a Swift app built without Xcode (`./build.sh`), in the structure planned in
CLAUDE.md: one module per reading, one shared one-second clock, the Mac's details read at
launch. While the menu is closed only the CPU is read; opening the menu reads everything
at once and keeps it live.

**Checked**

- Readings against Apple's own tools (`./build.sh --selftest`): RAM pressure 18%, the same
  as macOS's own figure; wired and compressed memory match `vm_stat`; GPU 11% and 1.0 GB
  match the graphics driver's statistics; SSD 564 GB free of 995 GB matches `df`; the 6
  Super + 12 Performance cores and the 20-core GPU come straight from the Mac.
- On screen (2026-12-05, 05:03): the graph shows in the menu bar; the menu matches the
  approved picture; the numbers keep changing while it is open; hovering RAM highlights
  the row and opens its side panel. That answers the open question from Phase 1: rows
  drawn by hand can still open side panels.
- Its own CPU use with the menu closed: the first build used 1.23% of one core, almost
  all of it macOS repainting the icon on both screens (built-in and 5K) every second.
  Now it sends a new image only when the graph would look different: 0.81% of one core
  over 90 seconds (about 0.05% of the whole 18-core chip), with 53 MB of memory. The
  graph moves every second, so on a Mac that is never fully idle most seconds still
  change the picture. The "refresh speed" setting planned for Phase 4 (for example every
  2 seconds) would roughly halve it.

**Decisions**

- Bundle id `com.avaagentone.barometer` (same naming as PenPilot). Version 0.1.0.
- Rows are drawn with AppKit, not SwiftUI, so they redraw reliably while the menu is open.
- RAM's bar colour follows memory pressure, not use.
- Swift 5 language mode: Swift 6 mode refuses a system value the CPU reader needs.
- Minimum macOS 14 for now; confirm before release.
- Git: a local repo with the private GitHub noreply identity; transcripts are ignored
  (tested with `git check-ignore`). Nothing committed yet.

**Testing note:** the screen-testing tools can't see menu-bar-only apps, so on-screen
checks start Barometer with `--args --dock` (a Dock icon, for testing only) and restart
it normally afterwards. Rule 6 in CLAUDE.md.

**Next, Phase 3:** the hover panels (RAM first, as drawn), temperatures, CPU speed and
the core-bars icon (style D).

## 2026-12-05 — Phase 3, part 1: RAM panel, temperatures, core-bars icon (v0.2.0)

**Pictures:** the CPU, SSD and GPU panels are drawn on the canvas (dark and light, row
"Phase 3"), in the same style as the approved RAM panel: two dials, a graph, details.
Waiting for approval before they are built. They promise only what the Mac reports:
CPU speed per core group (Mac Status already reads it), SSD read/write speed, SSD
health only if the SSD reports it, no GPU speed (it could not be read on M5).

**Built**

- **Temperatures** from the Mac's sensor chip (SMC), no admin rights: this Mac has 23 CPU,
  42 GPU, 3 SSD and 3 battery sensors. Each read costs about 0.2 ms, so after one full
  pass each read refreshes a rotating eight. The list of sensors is found once (0.04 s)
  and remembered per Mac model. The menu rows now show them: CPU 33°, SSD 26°, GPU 33°.
- **Core groups** from the Mac's own description of its cores: Super = cores 12–17,
  Performance = cores 0–11. A different chip fills this in by itself.
- **Core-bars icon (style D)**: one bar per core, Super first, a small gap, then
  Performance, each on a faint track; coloured by the CPU temperature (blue below 60°C,
  amber from 60, red from 80). The Mac doesn't say which sensor belongs to which group,
  so all bars share the CPU's average for now. Until Settings exist it is switched on with
  `defaults write com.avaagentone.barometer iconStyle cores`.
- **RAM panel, as approved:** pressure and used dials, app / wired / compressed / free,
  pressure over the last 10 minutes (read every 15 s even with the menu closed), the six
  busiest apps with their real icons, and swap. Apps are grouped with their helpers the
  way Activity Monitor does it (Safari includes its web pages), using their own names
  ("Windows App", not its file name). Their memory is the resident memory of all their
  processes, as in Mac Status.

**Checked**

- `--selftest`: the core groups, the sensor counts and averages, and the app list.
- On screen: the RAM panel opens beside the menu and matches the picture
  (`Design/phase3-ram-panel.jpg`); the core-bars icon shows in the menu bar.
- New `--render <folder>` switch: draws the RAM panel (light and dark) and both icons into
  pictures, so drawing can be checked without taking over the screen.
- A scare: on screen the 10-minute pressure line already spanned the whole width. Tested
  with the real clock in code: the history holds one point per 15 seconds, and the panel
  draws a short line after 50 seconds. The full line was most likely real: Barometer had
  been running for about 10 minutes while the screen-control prompt waited.
- Its own CPU use with the menu closed, 90 seconds each: moving graph 0.63% of one core,
  core bars 1.00% (18 bars change more often than one graph, plus a temperature read
  every 3 s). That is 0.03–0.06% of the whole 18-core chip; memory about 54 MB. The
  "refresh speed" setting in Phase 4 can lower both.

**Next:** your OK on the CPU, SSD and GPU panels, then build them with CPU speed and SSD
read/write speed.

## 2026-12-05 — RAM panel made thinner

**Request:** keep the RAM panel, but make the side panel thinner and remove the pressure
gauge.

**Done:** the panel is now 240 points wide instead of 320. One "Used" dial (app, wired,
compressed) sits above the four amounts in a single column. Memory pressure is still
shown in the menu row ("pressure 15%"), on the 10-minute line with today's figure at its
end, and as a state ("Normal", "Warning" or "Critical") on that line's heading; a warning
or critical state adds an amber or red dot. Pictures: `Design/ram-panel-thin-light.png`
and `Design/ram-panel-thin-dark.png` (drawn with `--render`). Installed in Applications.
Not re-checked on screen: the menu sizes a side panel to the panel's own width.

**Open:** whether the CPU, SSD and GPU panels (drawn at 320 points with two dials each)
should get the same thinner shape.

## 2026-12-05 — Section cards in the RAM panel

**Request:** a subtle square around each section to tell them apart, maybe with a 3D
touch.

**Done:** each section of the RAM panel now sits on its own rounded card: the used dial
with the four amounts, the pressure line, the busiest apps, and swap. The cards are
slightly lighter at the top than at the bottom, with a hairline edge, a light line along
the top edge and a faint shade along the bottom, so they read as slightly raised tiles in
both light and dark menus. The panel stays 240 points wide; it is a little taller (598
points). The card drawing lives in `PanelDrawing.card`, ready for the other panels.
Pictures: `Design/ram-panel-cards-light.png` and `Design/ram-panel-cards-dark.png`
(drawn with `--render`). Installed in Applications; not re-checked on screen.

## 2026-12-05 — Cards made less see-through

**Request:** less see-through (after asking how transparent the background is).

**What it was:** the panel's own background is macOS's frosted menu glass (macOS sets its
transparency; "Reduce transparency" in System Settings makes it solid). The cards on top
were white at 4–9% in dark mode and 62–92% in light mode, so in dark mode they showed
almost all of the wallpaper.

**Done:** the cards are now 92% solid (`PanelDrawing.cardOpacity`, one number): a grey a
little lighter than the menu in dark mode (#3a3a3e fading to #2e2e32), near-white in light
mode (#ffffff fading to #f4f4f6). Only a faint hint of the wallpaper shows through them;
the gaps between cards keep the frosted glass. Because the dark cards are now grey, the
empty part of the "Used" dial was darkened to a groove (#232326) so it doesn't vanish into
the card. Checked with `--render`, including new pictures over a colourful wallpaper
(`Design/ram-panel-cards-*-over-wallpaper.png`). Installed in Applications.

## 2026-12-05 — Phase 3, part 2: CPU, SSD and GPU panels live (v0.3.0)

**Request:** "I want to see it live, apply it", while looking at the CPU, SSD and GPU panel
pictures. Built straight into the app instead of redrawing the pictures first, in the RAM
panel's new style (240 points wide, one dial, sections on raised cards), so all four panels
match. The canvas pictures (320 points, two dials) are now out of date; the record is the
set of pictures in `Design/` (`cpu-`, `ssd-`, `gpu-panel-*-over-wallpaper.png`).

**CPU panel:** usage dial split into user and system; temperature with its hottest sensor;
user and system over the last 2 minutes (a point every 2 s); every core by group ("Super ·
6 cores", "Performance · 12 cores") with each group's average, coloured by temperature like
the core-bars icon; the five busiest apps as a share of one core (as Activity Monitor
shows it; the first 3 seconds say "Measuring…"); load averages and uptime.

**SSD panel:** used dial (used and purgeable) with used, purgeable and free amounts and the
temperature; read and write speed over the last 2 minutes (reads up, writes down, a point
every 4 s), with the current speeds below; the five apps reading and writing most.
Limits: the speed counts every disk connected, not only the internal SSD; per-app disk use
can't be read for system processes owned by root (Spotlight's indexer, for one), so those
never appear in the list.

**GPU panel:** usage dial with the 2-minute average; temperature; usage over the last 2
minutes (a point every 4 s); memory in use and memory set aside. No GPU speed: M5 doesn't
report one that can be trusted (Mac Status found the same).

**Behind it:** disk read/write counters and the GPU are now also read every 4 seconds with
the menu closed, so their 2-minute graphs are full when a panel opens. The app lists run
only while a panel is open. Shared panel frame: `CardPanelView`. New drawing pieces in
`PanelDrawing`: two-line graph, read/write bars, core bars, label-and-value rows.

**Checked:** all panels drawn with `--render` in light and dark, plain and over a colourful
wallpaper; installed in Applications (0.3.0). Its own CPU use with the menu closed: 0.84% of
one core over 90 s (0.63% before the new background reads; the Mac's own activity moves
this too); memory 53 MB. Not opened on screen in this step.

## 2026-12-05 — Solid background around the panels (v0.3.1)

**Request:** a screenshot of the live CPU panel in light mode, with the area around and
between the cards marked: "the transparency on the light mode is bad".

**Why it happened:** macOS draws every menu on frosted glass, and on this macOS the light
glass lets the wallpaper show strongly. The cards were already solid, but the gaps, the
title line and the edges showed the wallpaper. Apps can't change how strong that glass is.

**Done:** every side panel now paints its own almost-solid background (97%,
`PanelDrawing.panelOpacity`) under the cards: light grey #ebebee in light mode,
near-black #1c1c1e in dark mode, with rounded corners. The shared frame
(`CardPanelView`) draws it, and the RAM panel now uses that frame too, so all four panels
match. A thin strip of the menu's own glass can still show at the very edges, where macOS
keeps its own padding. The main dropdown menu (the rows) is unchanged: still macOS's glass.
Checked with `--render` over a colourful wallpaper, light and dark; installed as 0.3.1.
Not checked on screen: screen captures here don't show the wallpaper behind other apps.

## 2026-12-05 — Main menu on the same solid background (v0.3.2)

**Request:** "Yes, match it": the dropdown menu should get the side panels' solid
background too.

**Done:** every piece of the main menu now paints the same 97% solid background: the
Mac's name at the top (rounded top corners), the four rows, the two dividing lines, and
the Quit line at the bottom (rounded bottom corners). The dividing lines and the Quit
line are now drawn by Barometer, because macOS's own separators and items sit on glass.
A menu item drawn by its own view gets no click action from macOS, so the Quit line quits
on click itself; ⌘Q and Return still work through the menu item.

**Checked:** `--render` now also draws the whole menu (`Design/menu-*-over-wallpaper.png`).
On screen (07:37): the menu opens on the solid background; resting the pointer on Quit
highlights it; clicking it quit Barometer, which was then started again. Installed as
0.3.2. A thin edge of macOS's glass can still show at the very top and bottom, where macOS
keeps its own padding.

## 2026-12-05 — No more see-through strip at the top and bottom (v0.3.3)

**Request:** a screenshot of the main menu with a thin see-through line marked at the top
and bottom: "same for the second panels".

**Why:** macOS adds a few points of spacing above the first item and below the last in
every menu, and fills it with its own glass. Barometer can't paint there.

**Done:** NSMenu has a hidden switch for exactly that spacing (`_setHasPadding:onEdge:`,
found by listing NSMenu's methods; tested first: menus start with spacing at the top and
bottom, and the switch turns both off). Barometer switches it off for the main menu and all
four side panels. It checks the switch exists first, so a future macOS without it just
keeps the strips; nothing breaks.

**Checked on screen (09:34):** the main menu and the RAM panel now have the solid background
right to their rounded top and bottom edges
(`Design/live-0.3.3-menu-and-ram-panel.jpg`). The 10-minute pressure line was full in that
check, and correctly so: the test copy had been running since 07:41 while the
screen-control prompt waited. Installed as 0.3.3 and restarted normally.

## 2026-12-05 — CPU speed (v0.4.0)

**Request:** "Add CPU speed".

**How it's measured (Mac Status's method, ported to Swift):** macOS's performance counters
(IOReport, group "CPU Stats", "CPU Core Performance States"; no admin rights) say how long
each core spent at each speed step. The chip's own device tree (the "pmgr" node) lists the
megahertz of every step: on this M5 Pro, the Super cluster has 20 steps from 1.31 to 4.61
GHz (`voltage-states5-sram`) and each Performance cluster 15 steps from 1.34 to 4.38 GHz
(`voltage-states22/23-sram`). A cluster's speed is its time-weighted step speed while it
was working; groups and the whole CPU are weighted by how long each cluster worked. A step
table is only used when its length matches the steps IOReport reports, so a chip that lays
its tables out differently shows no speed rather than a wrong one.

**Where it shows:** the CPU row now reads "38° · 1.58 GHz", as in the approved Phase 1
picture (user and system use moved to the CPU panel's dial; they show in the row until the
first speed arrives). The CPU panel shows each group's use and speed: "6 Super · 4% · 2.18
GHz", "12 Performance · 11% · 1.50 GHz" (labels shortened to make room).

**Cost:** one reading takes 5–8 ms, so speed is read only while the menu is open, every 2
seconds (about 0.3–0.4% of one core while open; nothing extra while closed). The first
reading after opening only starts a measuring window, so the speed appears about 2 seconds
after the menu opens (the last known speed stays up meanwhile).

**Checked:** against Mac Status under load (three busy processes on the Super cores): both
read the Super cluster at 4.61 GHz (its top) and the Performance cores at about 1.5 GHz.
Drawn with `--render`; installed as 0.4.0.

## 2026-12-05 — SSD health; Phase 3 done (v0.5.0)

**Request:** "Check SSD health".

**Found:** the internal SSD (APPLE SSD AP1024Z, an `IOEmbeddedNVMeBlockDevice`) says
"NVMe SMART Capable", and macOS's own summary rates it "Verified". Apple's NVMe SMART
interface (`NVMeSMARTLibExternal.h`, in the SDK on this Mac) gives the full health log to a
normal app, no admin rights. Tested first in a small program: no warnings, spare capacity
100%, 1% used (so 99% health, the same figure iStat showed), 12.8 TB written, 26.4 TB read,
422 power-on hours, 267 power cycles, 9 unsafe shutdowns, 0 media errors.

**Done:** the SSD panel's first card now ends with "Health ● 99%" and "Data written
12.8 TB". Health is the drive's own figure: 100% minus its wear. The dot is blue normally,
amber below 50%, red below 20% or if the drive raises a warning. It is read when the SSD
panel opens and then once a minute. If a drive doesn't report it, the line says "Not
reported". The panel grew to 594 points tall.

**Also:** app lists now show full names for processes outside apps (ps cuts them to 16
letters: "SetStoreUpdateSe" became "SetStoreUpdateService").

**Checked:** `--selftest` (health line) and `--render`; installed as 0.5.0.

**Phase 3 is done:** four side panels, temperatures, core-bars icon, CPU speed, SSD
health. Next is Phase 4: settings (icon style, colour or plain, appearance, refresh speed),
start at login, app icon, About.

## 2026-12-05 — Phase 4, part 1: Settings (v0.6.0)

**Request:** "Start Phase 4".

**Settings window** (menu › "Settings…", ⌘,; or open Barometer again from Applications or
Spotlight while it runs, since it has no Dock icon). Every change applies at once:
- Menu bar icon: style (moving graph or core bars, each with a live preview), colour or
  plain (black or white like Apple's icons), how often it updates (every 1, 2 or 5 seconds;
  the menu itself stays at once a second while open).
- Menu and panels: appearance (automatic, light or dark).
- General: open Barometer at login (macOS's own login items; any problem shows a plain
  note, e.g. if macOS wants it allowed in System Settings › General › Login Items).
- A short About line: the version, and that it only reads the Mac's own sensors.
The menu's bottom now has "Settings…" above "Quit Barometer", both on the solid background.
Built with SwiftUI (outside the menu, where live updating isn't an issue).

**Checked:** drawn with `--render` (`Design/settings-light.png`, `-dark.png`). On screen,
mostly with background clicks: the window first opened as a bare title bar (fixed: it now
takes its size from its contents); choosing "Core bars" saved it; "Dark" turned the window
dark at once; "Open at login" switched on and was still on after Barometer restarted
(macOS kept the login item). Everything was then set back: moving graph, automatic, and
open at login OFF, to be switched on by the owner if wanted. Clicking "Settings…" in the
menu highlights the line and opens the window. Installed as 0.6.0.

**App icon:** three options drawn on the macOS icon grid (`Design/app-icon/options.png`,
with the drawing script): A · Dial (the panels' gauge with a needle), B · Bars (the menu bar
graph), C · Barometer (a classic barometer face, drawn flat). Waiting for a pick.

## 2026-12-05 — Phase 4, part 2: the name Baro and the app icon (v0.7.0)

**Requests:** "A · Dial" (the app icon pick), then "i want to change the name of the app to
something short", then "can you make the icon background dark grey instead of black",
then "A bit lighter" and "Lighter still".

**New name: Baro**, short for Barometer. Four short names were checked for existing Mac
apps first: Baro, Dial, Gauge and Tach (none found; a menu bar monitor called MiniGauge
exists, close to Gauge). The owner picked Baro. Everything that shows the name changed:
the app in Applications, "Quit Baro" in the menu, the Settings window ("Open Baro at
login", "Baro 0.7.0"), the project folder, the code folder and the build script. Behind
the scenes the app's id is now `com.avaagentone.baro`: the owner's own settings (core bars,
dark) were copied over to it, then the old Barometer.app and its settings were removed. The
hub's `sync.py` now files the old folder name under Baro, so earlier conversations land
here. "Open at login" belongs to the app's id, so it starts off for Baro.

**App icon: A · Dial on grey.** The gauge from the side panels (blue to amber to red,
white needle) above three small bars. First drawn on a deep blue-black tile; on request the
tile became dark grey, then lighter twice, ending as a mid grey
(`Design/app-icon/icon-A-dial.png`; each step before and after in `Design/app-icon/`:
`dial-black-vs-grey.png`, `dial-grey-vs-lighter.png`, `dial-lighter-still.png`). The owner
approved this mid grey ("Looks right"). Made into `Resources/AppIcon.icns` with `sips`
and `iconutil`; `build.sh` puts it in the app, and the install step refreshes Finder's
picture of it.

**Checked:** clean build after the rename, `--selftest` and `--render` (every label reads
Baro). The icon macOS itself shows for the installed app, drawn at Finder sizes: the dial
exactly as drawn from 64 pixels up; at 32 and 16 pixels macOS sets it on a light tile, as it
does for Remux, App Cleaner and PenPilot. On screen (one full-screen screenshot): Baro's core
bars are in the menu bar, leftmost of the icons.

**Phase 4 is done.** Next is Phase 5, the GitHub release with update pop-ups, when the owner
says go.

## 2026-12-05 — An icon beside each menu row (v0.7.1)

**Request:** "in the main pannel Can you add an icon next to each category, CPU icon, Ram
Icon, etc".

**What you see:** each row of the menu now starts with a small icon (grey, later blue) in its own column,
centred beside the name and the bar: a chip for CPU, a memory stick for RAM, a drive for
SSD and a cube for GPU. They are Apple's own built-in icons (SF Symbols), so they match the
rest of macOS; Apple has no graphics-card icon, and a 3D cube is the usual stand-in for
graphics. When the mouse is on a row, its icon turns white with the rest of the row. The
menu is 20 points wider so the detail lines keep their room.

**For later readings:** each module names its own icon (`symbolName`), so Network, Battery
or Fans will bring theirs ("network", "battery.100", "fanblades" exist).

**Checked:** drawn with `--render` in light and dark (`Design/menu-light-over-wallpaper.png`,
`Design/menu-dark-over-wallpaper.png`); installed as 0.7.1.

**Made blue (build 15):** asked "Keep the icons grey?", the owner chose "Make them blue".
The icons now use the bars' blue (`Palette.accent`, a lighter step in dark mode) and still
turn white on the highlighted row, whose background is blue itself. Checked: redrawn in
light and dark, where the icons and the bars measure the same colour; the two menu
pictures in `Design/` were replaced; installed as 0.7.1 (build 15). Not yet seen with the
real menu open on screen.

## 2026-12-05 — A graphics card for the GPU row (build 16)

**Request:** "can we change the GPU icon, give me examples". Twelve options were drawn as the
real GPU row, dark and light (`Design/gpu-icon/options-dark.png`, `options-light.png`): the
cube of the time, three drawn for Baro (Apple has no graphics-card symbol) and eight of
Apple's own icons. The owner picked **B, a graphics card with two fans**.

**What you see:** the GPU row now starts with a small graphics card (the bracket on the left,
two fans, the connector below), in the same blue as the other icons and white on the
highlighted row. It fits the other rows' classic hardware pictures: chip, memory stick, drive.

**How:** a row's icon is now either one of Apple's symbols or one Baro draws itself
(`RowIcon`; `DrawnIcon.graphicsCard` in `UI/RowIcons.swift`). Modules name theirs as
`rowIcon` (was `symbolName`). The drawing is the same as option B in
`Design/gpu-icon/draw_gpu_options.swift`.

**Checked:** built, redrawn with `--render` in light and dark (the card measures the same
blue as the bars), the two menu pictures in `Design/` replaced, installed as 0.7.1 (build 16).
Not yet seen with the real menu open on screen.

## 2026-12-05 — Full audit (v0.7.2)

**Request:** "please do Full Audit on the App, i notice one bug were i switched to dark buut
did not change".

**What was checked:** every source file (38 files, about 3,600 lines), read line by line; the
readings against macOS's own tools (`--selftest` against `sysctl`, `vm_stat`, `df`,
`ioreg`); Baro's own CPU, memory and leaks (`ps`, `footprint`, `leaks`, `sample`); crash
reports; the folder and the built app for anything personal; the menu on the real screen.

**Found and fixed:**

1. **Dark/Light didn't reach the menu (the reported bug).** The setting changed the app's
   look (`NSApp.appearance`), but a menu opened from the menu bar takes its look from the
   menu bar, so with Dark chosen on a light Mac the menu and side panels stayed light. Now
   `MenuController.applyAppearance()` gives the menu and every panel the chosen look
   (`NSMenu.appearance`), at launch and whenever the setting changes (through the settings
   observer in `AppDelegate`); Automatic still leaves it to macOS.
2. **False disk-speed spike.** Read/write was one sum over all disks; ejecting a disk (a USB
   stick, a mounted disk image) took its bytes out of the sum, the subtraction then wrapped
   to an enormous speed for one reading, and the 2-minute chart was squashed flat for two
   minutes. Now each disk driver is counted on its own (`DiskActivity.counters()` by
   registry ID, `change(from:to:)`), so a disk that comes or goes never counts as activity.
   The per-app disk figures got the same guard (a new process reusing an old one's number).
3. **The CPU panel's "Last 2 minutes" wasn't 2 minutes.** It took one point per two
   readings: with updates every 2 s (the owner's setting) the graph covered 4 minutes, with
   5 s 10 minutes, and the spacing changed when the menu opened. Now one point per 2 s of
   real time.
4. **The built app named the account it was built in.** Its debug map listed the build
   folder's full path (78 entries). `build.sh` now strips it (`strip -S -x`); checked: no
   paths left, and the program shrank to 456 KB. Needed before the GitHub release (rule 4).

**Checked and fine:** readings match macOS (pressure 17–18% against
`kern.memorystatus_level` 83; wired 3.9 GB; cached files 15.2 GB; swap 4 MB of 1 GB; 560 GB
free of 995 GB; GPU memory 1.0 GB); core layout and speeds as before; SSD health 99%. No
crash reports. Memory: 40 MB footprint, steady; `leaks` finds 417 small leaks (20 KB) left by
macOS's own frameworks at launch, the same number minutes later, so nothing grows. CPU with
the menu closed (core bars, updates every 2 s): 0.57% of one core once settled (1.6% in the
first two minutes after launch). Code: no risky force-unwraps, hardware handles released,
impossible temperatures filtered out, app lists read off the main thread. No names, emails or
network addresses in the code, notes or pictures; the git identity is the noreply address.

**Not changed (the owner's call):** SSD read/write counts every disk, not only the internal
SSD; a temperature sensor that stops answering keeps its last value in the average; Baro
wakes every second even with slower updates chosen; `--render` pictures are a little lighter
blue than the screen (a measuring mistake: see the next entry); the Design pictures show the owner's own app list (allowed by rule 4).

**Checked on screen:** with macOS in Light mode and Baro set to Dark, the menu and the CPU
panel are dark (`Design/live-0.7.2-dark-menu-cpu-panel.jpg`); switched to Light, the
Settings window, the menu and the RAM panel turned light at once
(`Design/live-0.7.2-light-menu-ram-panel.jpg`); then set back to Dark, the owner's choice.
The highlighted row's icon turns white; the blue icons and the graphics card look as drawn.

Installed as 0.7.2 (build 17).

## 2026-12-05 — The audit's smaller items (v0.7.3)

**Request:** "Fix them too" (the five smaller items the audit left open).

**Done:**

1. **SSD read/write is the SSD only.** USB drives and opened disk images no longer count. A
   storage driver counts when its device is built in ("Internal") and solid state: on this Mac
   that is the SSD, not the SD card slot (built in, but it names no medium type) and not a
   mounted disk image (solid state, but it sits in a "File"). A Mac where nothing matches counts
   every disk rather than none.
2. **Temperatures never go stale.** A sensor value older than a minute is left out instead of
   counting forever, and the first reading after a pause of more than 15 s (the menu was
   closed) reads every sensor again, so values from the last time the menu was open never mix
   with fresh ones. The CPU, GPU and SSD rows no longer hold on to an old temperature.
3. **Baro wakes only when a reading is due.** The clock ticked every second; now it sleeps
   until the next reading (updates every 2 s, menu closed: CPU every 2 s, disk and GPU every
   4 s, RAM every 15 s). Checked first with a stand-alone timer test: a later wake-up time set
   while the timer fires is kept (it fired at 1.1, 3.2, 5.3, 7.4, then 12.5 s). A changed update
   speed takes effect at once (`Sampler.reschedule()`). Measured: 0.49% of one core settled,
   menu closed (0.57% in 0.7.2).
4. **Pictures show sample apps, not the owner's.** `--render` now lists Apple's own apps
   (Safari, Photos, Mail, Music, Notes, Preview, Finder) with made-up figures
   (`ProcessList.showSample`), and the Design pictures were redrawn. Pictures that can't be
   redrawn and show the owner's apps (screenshots of the real menu, early RAM panel drawings)
   stay on this Mac: `.gitignore` keeps them out of the public repository. The Phase 1 mockup's
   app list now names Apple apps too.
5. **Correction: the pictures' colours were never wrong.** The audit said `--render` pictures
   came out a shade lighter than the screen. Reading the stored pixels directly shows the exact
   colours (#257de0 light, #338ced dark): the measuring script had read them through the
   Generic RGB profile. Nothing needed fixing; the claim was a measuring mistake.

**Asked meanwhile:** "the colors are not changing the CPU bar menue one color orange". The
core-bars icon gives every bar the CPU temperature's colour, orange from 60°C, and this M5 Pro
sits at 60–68°C in normal use, so it is nearly always orange. Three options drawn in
`Design/core-bars-colours/options.png`: A as today; B temperature with limits for Apple chips
(orange from 80°C, red from 95°C); C each bar by its own core's work (orange from 70%, red
from 90%, like the moving graph). He picked C (next entry).

Installed as 0.7.3 (build 18).

## 2026-12-05 — Core bars coloured by each core's work (v0.7.4)

**Request:** "the colors are not changing the CPU bar menue one color orange", then the pick
from `Design/core-bars-colours/options.png`: "C, each core's work".

**What you see:** every bar of the core-bars icon has its own colour from its own core's
use: blue, orange from 70% busy, red from 90%, like the moving graph. On a quiet Mac most bars
are blue and a busy core stands out. The CPU side panel's core bars follow the same rule (they
took the temperature's colour too and were always orange). The temperature still shows in the
menu's CPU row and the panels, where its dot kept the 60/80°C steps (raised to 80/95°C in
0.7.5, next entry). Settings now says "One bar
per core, coloured by how busy it is".

**Also:** with the menu closed the CPU temperature is no longer read at all (only the core bars
needed it), and the icon's VoiceOver text is just the CPU use.

**Checked:** the icon drawn with `--render` in light and dark, normal use and heavy work
(`Design/core-bars-colours/built-icon-cores-*.png`); the CPU panel and Settings pictures
redrawn; installed as 0.7.4 (build 19) with the owner's settings unchanged.

## 2026-12-05 — Temperature dots: orange from 80°C (v0.7.5)

**Request:** asked whether the temperature dots in the panels should also move to orange from
80°C (they turned orange from 60°C, so on this M5 Pro at 60–68°C they were nearly always
orange): "Yes, 80°C".

**What you see:** the dot beside each temperature in the CPU, SSD and GPU panels is blue up to
79°C, orange from 80°C and red from 95°C, the limits shown as option B in
`Design/core-bars-colours/options.png` (`Heat.step`).

**Checked:** a small test of the rule (65°C and 79.9°C blue, 80°C and 94.9°C orange, 95°C red,
no reading blue); the panel pictures redrawn; installed as 0.7.5 (build 20) with the owner's
settings unchanged.

## 2026-12-05 — First commit, now public on GitHub

**Request:** "commit this", then "push it to GitHub".

**Done:** the first commit, `1111c47` on `main` (82 files, the GitHub noreply identity), after
checking every text file for names, email addresses, network addresses and folder paths. Asked
whether the repository should be public or private, the owner chose **public**: it is
https://github.com/Ava-AgentOne/Baro, created with `gh` and pushed over HTTPS like PenPilot.

**Checked online:** the same commit on GitHub, its author the noreply address, all 82 files,
and none of the pictures that show the owner's own apps (they are kept out by `.gitignore`).

**Still open for Phase 5:** the public releases repository with its `latest.json` feed and the
update checker in the app, a licence (without one, others may read the code but not reuse it),
and the Developer ID question.

## 2026-12-05 — MIT licence

**Request:** "add an MIT licence".

**Done:** `LICENSE` with the MIT text, the same file as ollama-intel's: "Copyright (c) 2026
Ava-AgentOne", the GitHub name rather than a personal one (rule 4). The README says in plain
words what it allows. Still open for Phase 5: the releases feed, the update checker and the
Developer ID question.

## 2026-12-05 — Phase 5 started: the plan, and pictures of the update screens

**Request:** "start Phase 5".

**Read first:** how PenPilot updates itself (its updater and its release script). Baro will
work the same way, with the two changes explained below.

**Pictures (waiting for his OK):** `Design/updates/update-screens-dark.png` and `-light.png`.

1. **In the menu:** while a new version waits, a blue line under the Mac's name: "Baro 0.8.0
   is ready · Install…".
2. **The update window:** what's new, then Later or Install Now; a progress bar while it
   downloads; and a message if Baro can't replace itself (for example when it was opened
   straight from Downloads instead of Applications). Nothing changes in that case.
3. **In Settings:** a new Software update section: check automatically (on at first), Check Now,
   and when it last looked. "Updates" (how often the icon moves) is renamed "Refresh" so the two
   aren't mixed up, and the note at the bottom now says that Baro looks at its GitHub page for
   new versions.

**His choice:** A, the update window also opens by itself, once for each new version, without
taking the keyboard from what he is doing; or B, only the line in the menu.

**How it will work:**

- **Where releases live:** on Baro's own GitHub page, under Releases. The first plan had a
  second, download-only repository like PenPilot's. PenPilot needed one because its code was
  private when its updater was built; Baro's code is already public, so one page is simpler
  for friends.
- **Each release** holds a disk image for a first install (open it, drag Baro into
  Applications), a zip that the updater uses, and `latest.json`: the version, what's new, and
  the zip's address, size and check code.
- **Test first, as with PenPilot:** a new version goes up as a test release that nobody is
  offered. This Mac tries it by pretending to be the older version; then it is promoted, and
  friends' copies of Baro offer it.
- **In the app:** about a minute after it starts, and then every 6 hours, Baro fetches that
  small file; nothing about the Mac is sent. To install, it downloads only from Baro's own
  releases page and compares the check code. It unpacks the zip and checks that it is Baro, in
  the promised version. It swaps it in with a backup (the old one comes back if anything
  fails), clears the "downloaded from the internet" mark, and reopens.
- **Proposed extra lock:** each update is also signed with a key kept only on this Mac, with a
  copy in the owner's password manager. Baro installs nothing without that signature, so even
  someone who got into the GitHub account couldn't send a fake Baro to friends. If the key were
  lost, friends would download the next version by hand once.

**Still to decide before the first public release:**

- **Apple account:** a paid Apple account (about $99 a year; Apple writes the account holder's
  name into the app), or none (each friend clicks Open Anyway once in System Settings › Privacy
  & Security).
- **Friends' Macs:** which macOS versions they have. Baro needs an Apple Silicon Mac with
  macOS 14 or newer.

**How the pictures were made:** `Design/updates/draw_update_screens.swift` is compiled
together with Baro's own code (the build line is at its top), so the menu's header, rows and
commands are the real ones; only the new pieces are drawn there. The readings are made up.
Off-screen windows count as inactive, so macOS greys their blue controls: the script draws the
main button, the progress bar and the switch that is on in their usual blue.

## 2026-12-05 — Phase 5: the updater is built (0.8.0)

**His pick:** "A, open by itself": the update window also opens by itself, once for each new
version. The pictures were approved with that answer.

**What's new on screen (0.8.0, installed in Applications):**

- **Menu:** while a new version waits, a blue line under the Mac's name: "Baro 0.8.1 is ready ·
  Install…". Clicking it opens the update window.
- **Update window:** what's new, then Later or Install Now; a progress bar while it downloads;
  and a message if Baro can't update itself (nothing changes then). It opens by itself once
  for each new version, in front, but the app being used keeps the keyboard.
- **Settings:** "Updates" is now called "Refresh". A new Software update section has the switch
  "Check for new versions automatically" (on at first), Check Now, and when it last checked; once
  a new version waits, Check Now becomes Install…. The note at the bottom mentions the check.
- Pictures from the real app: `Design/updates/built-*.png` and `Design/settings-*.png`.

**How it works:**

- **Checking:** a minute after Baro starts, then every 6 hours (an hour after a try that
  failed, e.g. offline at login), Baro fetches `latest.json` from the newest release on its
  GitHub page. Test releases are never "the newest", so nobody is offered them. Nothing about
  the Mac is sent.
- **Installing:** Baro downloads only from its own releases page and compares the check code.
  It also checks the release key's signature, so even someone in the GitHub account couldn't
  pass off a fake Baro. It unpacks the zip and checks that inside is Baro, in the promised
  version, with an intact signature. A small helper then waits for Baro to quit, moves the old
  copy aside and copies the new one in. If the copy fails, it puts the old one back. It clears
  the "downloaded from the internet" mark and opens Baro again. If Baro then starts as the old
  version, the window says the update didn't finish.
- **The release key** was made on the owner's OK ("Yes, go ahead", 2026-12-05). It stays in
  this Mac's Keychain (an item called "Baro release key"), and its public half is in the app
  (`BaroUpdatePublicKey` in `Resources/Info.plist`). A copy built without it installs nothing.
  Reading it back from the Keychain worked without any prompt. The owner keeps a copy in his password manager:
  `swift Scripts/release-tool.swift backup-key` puts it on the clipboard (run it yourself), and
  `restore-key` brings it to another Mac, such as the Mac Studio. If it were lost, friends would
  download the next version by hand once.
- **Releasing** (`release.sh`):
  1. `test 0.8.0` builds, packs (a disk image for new friends, a zip for the updater), signs
     and publishes a test release.
  2. Try it on this Mac: the installed Baro pretends to be older and is offered it (the script
     prints the line).
  3. `promote 0.8.0` releases it to everyone.

  What's new comes from `CHANGELOG.md`.

**Checked:**

- `Scripts/test-update.sh`: **16 of 16 pass.** It uses throwaway copies under another app id
  (the real Baro, its settings and login item untouched) and a throwaway key, all offline:
  - A copy updated itself from 0.8.0 to 0.8.1 and reopened in about 3 s. No old copy was left,
    its signature was intact and it had no quarantine mark. The reopened copy reported "swapped
    in the new copy".
  - Five bad updates were refused, and the copy stayed 0.8.0: a damaged download, another key's
    signature, a download from elsewhere, a zip holding another version, and a copy built
    without the key.
  - Only newer versions are offered (0.10.0 counts as newer than 0.8.1).
  - The window opened by itself while the app in front kept the keyboard, and didn't open
    again for the same version.
- Against the real GitHub page: "No version of Baro has been published yet.", which is correct.
- The pictures from the real app match the approved ones. The self-test is unchanged.
- The installed 0.8.0 made its first check a minute after it started, as planned ("No version
  of Baro has been published yet"; it tries again in an hour).
- Still light: 0.49% of one core with the menu closed, measured over 90 s once settled (the same
  as 0.7.3), and a 17 MB footprint before the menu was first opened.

**Still open:**

- He said "Yes, go ahead" to the release key, the commit, the push and 0.8.0 as a test
  release. Then comes the real test on this Mac, from GitHub into Applications, and then the
  release for everyone, on his OK.
- To watch on that test: that the swap works inside Applications as it did in the test folder,
  and that "Open Baro at login" stays on after an update.
- The paid Apple account (yes or no), and the friends' macOS versions.

## 2026-12-05 — The release key, the commit and the test release (0.8.0)

**Request:** "Yes, go ahead": to the release key, the commit and push, 0.8.0 as a test release,
and the test on this Mac.

**Done:**

- **The release key** is in this Mac's Keychain, as "Baro release key". Its public half is in
  `Resources/Info.plist`, and reading it back worked without any prompt. **Backup: the owner
  runs `swift Scripts/release-tool.swift backup-key` himself** in the Baro folder, and pastes it
  into his password manager.
- **Commit `5868de6`** "Baro 0.8.0: updates (Phase 5)", pushed. The identity is the noreply
  address, and the scan for personal details came back clean.
- **Test release:** https://github.com/Ava-AgentOne/Baro/releases/tag/v0.8.0, marked as a
  pre-release. It holds `Baro-0.8.0.dmg` (592 KB), `Baro-0.8.0.zip` (545 KB) and `latest.json`.

**Checked:**

- GitHub's `latest.json` is the local one, and the zip's SHA-256 matches.
- What friends' copies of Baro read, the newest non-test release, still answers "No version of
  Baro has been published yet". Nobody is offered the test release.
- The disk image holds Baro next to a shortcut to Applications. The app inside is intact,
  version 0.8.0, and carries the key.
- **The real update on this Mac:**
  - The installed Baro was started as if it were 0.0.1 and told to install without asking. It
    read the test release's feed, downloaded 0.8.0 from GitHub, checked it, replaced itself in
    Applications and opened again as a normal copy.
  - That took about 2 seconds. The log: checked 19:38:01.08, installing 19:38:01.47, then
    "swapped in the new copy" at 19:38:02.70.
  - The installed app is now exactly the one in GitHub's zip, with the same code hash. Its
    signature is intact, it has no quarantine mark, and no old copy was left behind.
  - macOS didn't stop the swap inside Applications.
- "Open Baro at login" is off on this Mac, so whether it stays on after an update wasn't
  tested.

**Next, on his OK:**

- **Apple's paid account:** decide yes or no. Without it, each friend clicks Open Anyway once.
- **Release to everyone:** `./release.sh promote 0.8.0`.
- **These notes:** they are in the folder, and get committed with that step.

## 2026-12-06 — 0.8.0 released to everyone (Phase 5 done)

**Request:** "Yes, release it", to the question "Release 0.8.0 to everyone, without Apple's paid
account?"

**Decided:** no paid Apple account for now. The first time a friend opens Baro, macOS says it
can't check it, and they click Open Anyway in System Settings › Privacy & Security, once. The
release page and the README say how.

**Done:**

- `./release.sh promote 0.8.0`: yesterday's test release is now the newest release, and the line
  saying nobody is offered it is gone from its page:
  https://github.com/Ava-AgentOne/Baro/releases/tag/v0.8.0. Its files didn't change.
- Yesterday's notes and these are committed and pushed.

**Checked:**

- GitHub names v0.8.0 as its newest release, no longer a test.
- The file every copy of Baro reads, `releases/latest/download/latest.json`, now offers 0.8.0, and
  it is byte for byte the one signed here. Asked as if it were 0.0.1, Baro is offered 0.8.0 with
  the right size, check code and download address. The copy in Applications, which is 0.8.0, is
  offered nothing.
- The disk image a new friend gets through the README's Releases link downloads, and it is byte
  for byte the one built here.

**Still open:**

- Which Macs the friends have: Baro needs Apple Silicon and macOS 14 or newer.
- Whether "Open Baro at login" stays on after an update. It is off on this Mac, so it wasn't
  tested.

**Later that day:** the owner ran `swift Scripts/release-tool.swift backup-key` himself, which put
the release key on the clipboard for his password manager.

## 2026-12-06 — A new release key (0.8.1)

**Why:** while the release key was being backed up, it ended up in the chat as well, so it now
sits in that chat's logs (on this Mac, and in the conversation sent to Anthropic). The hub's
copies of the chat stay out of the repository (checked with `git check-ignore`). On its own the
key can't reach anyone: Baro takes updates only from its own GitHub releases page. But it is
meant as a second lock behind the GitHub account, so the owner chose to replace it: "Yes,
replace it".

**How a key is replaced** (the same for any later change):

1. `swift Scripts/release-tool.swift rotate-key` keeps the old key in the Keychain as "Baro
   release key (previous)", makes a new one and prints its public half.
2. The new public half goes into `Resources/Info.plist`, with a new version.
3. `./release.sh test` sees that the newest release (0.8.0) carries the old key, and signs this
   one version with it. Copies of 0.8.0 install it like any update, and from then on they take
   only the new key.
4. After the promotion, `swift Scripts/release-tool.swift forget-previous-key` deletes the old
   key from the Keychain.

A copy that skips that version (still 0.8.0 when a later version is the newest) refuses the
later one, and its owner downloads Baro by hand once. 0.8.0 is one day old.

**Done:**

- `release-tool.swift`: `rotate-key`, `forget-previous-key`, `public-key --previous`, and
  `feed --previous-key`. The feed still checks the signature against the key the installed
  copies trust.
- `release.sh test` reads which key the newest release carries (from its tag in git) and signs
  with the previous key when that differs. It also checks that Info.plist and the build carry
  this Mac's release key. `promote` reminds about `forget-previous-key` while the old key is
  still there.
- The new key is made, and Info.plist carries its public half, with version 0.8.1 (build 22).
  The old key is in the Keychain as the previous key.
- CHANGELOG: "Updates are now signed with a new release key. Nothing else changes."
- `Scripts/test-update.sh` has a fifth part: a copy that trusts the old key installs an update
  signed with the old key that carries a new one. After that it refuses the old key and takes
  the new one.

**Checked:** all 19 update checks pass (the 16 from before and the three new ones). The build is
0.8.1 and carries the new key. The app itself didn't change: it already checks only the key it
carries.

**Then, the same day:**

- Commit `66dcd67` "Baro 0.8.1: a new release key", pushed.
- `./release.sh test 0.8.1` noticed the new key by itself and signed 0.8.1 with the previous
  one: https://github.com/Ava-AgentOne/Baro/releases/tag/v0.8.1 (a pre-release).
  - GitHub's three files are the ones made here.
  - The zip's signature checks out with the old key, which 0.8.0 carries, and not with the new
    one.
  - The app inside is 0.8.1 with the new key, and so is the one in the disk image.
- What every copy reads still offers 0.8.0, so nobody else is offered 0.8.1 yet.
- **The real update on this Mac:** the installed Baro (0.8.0, with the old key) read the test
  release, installed 0.8.1 and opened again as a normal copy.
  - It took about 2 seconds from the check to the swap.
  - It now carries the new key and is exactly the app in GitHub's zip, with the same code hash.
  - Its signature is intact, it has no quarantine mark, and no old copy was left behind.

**Released to everyone:** on his "Yes, release it", `./release.sh promote 0.8.1`.

- GitHub names v0.8.1 as its newest release, no longer a test.
- What every copy reads now offers 0.8.1, byte for byte the file signed here (with the old key,
  so copies of 0.8.0 take it). The disk image behind the README's link is the one built here.
- The copy in Applications, 0.8.1, is offered nothing.

**The old key is gone:** on his "Yes, delete it", `forget-previous-key` deleted it from the
Keychain. Only the new key is left there, and it matches Info.plist and the copy in Applications.

**Still open:** the owner backs up the new key with `backup-key`, into his password manager.

## 2026-12-06 — A README for people who use Baro

**Request:** tidy up the README on GitHub for people to see: the app icon, an explanation of the
app instead of the phases, some screenshots, and a look at other repositories first.

**Looked at:** PenPilot's README (icon and name centred, a download link, features with bold
lead-ins) and two popular Mac menu bar apps, Stats and Ice (a big picture near the top, short
install steps, questions and answers).

**Done:**

- `README.md` rewritten for people who use Baro, top to bottom:
  - the app icon, the name, one line on what Baro is, the download and what's-new links, and
    four small badges (version, macOS 14, Apple Silicon, licence);
  - a picture of the menu open under Baro's icon, with the pointer on CPU and its panel;
  - the features, a picture of the memory, SSD and GPU panels, and the two icon styles;
  - install steps, Settings (the window behind a "See the Settings window" fold), updates,
    questions, building it yourself, and the licence.
  - No phases: they stay in this log.
- Every picture comes in light and dark, and GitHub shows the one that matches the reader's
  look.
- `Scripts/readme-pictures.swift` puts the `--render` drawings on a made-up desktop (a menu bar
  with Baro's icon, the menu, the panels with rounded corners and shadows, a pointer) and writes
  them, with the app icon, to `docs/`.
- `--render` also:
  - fills the history graphs with made-up readings before the live ones, like its sample apps;
  - draws the menu with the pointer on the CPU row, and the icons without a background;
  - shows Safari's icon without the small arrow (`/Applications/Safari.app` is a link).
- Nothing changes in the app itself, so it wasn't reinstalled: the installed copy stays the
  0.8.1 release.

**Checked:**

- Each picture was looked at here before it went into `docs/`. Nothing in them comes from this
  Mac's own apps.
- The page was tried first on a temporary branch on GitHub, in light and in dark, with the
  Settings fold opened. That led to two fixes: the questions got lines of their own, and a code
  comment was shortened so it isn't cut off.
- Then it went to main (commit `a3fbd62`), and the temporary branch was deleted.

## 2026-12-06 — The GitHub page's sidebar: topics and the language bar

**Request:** "Yes, tidy it", for the sidebar of Baro's GitHub page.

**Done:**

- Ten topics in the page's About box, so a search on GitHub finds Baro: macos, menu-bar,
  menubar-app, system-monitor, apple-silicon, swift, appkit, cpu-monitor, gpu-monitor and
  temperature-monitor (`gh repo edit --add-topic`).
- `.gitattributes` marks the Design folder as documentation, so the language bar counts only the
  app and its scripts. Before, it showed Swift 87%, HTML 8% (the Phase 1 mockups) and Shell 5%.
  GitHub recounted about 12 minutes after the push: now Swift 93% and Shell 7%.

## 2026-12-07 — Baro next to iStat Menus: what each costs

**Request:** "before the network reading, how is the App CPU usage compare to istat".

**Measured** on this Mac with both apps running, side by side for 3 minutes, both menus closed.
Each 30 seconds was also read on its own; the ranges are in brackets.

| | Baro 0.8.1 | iStat Menus 7.50 |
|---|---|---|
| In the menu bar | one bar per core, redrawn every 2 s | network speed and battery (its CPU, memory, disk and sensor items are switched off in its settings) |
| Processor, % of one core (Activity Monitor's scale) | **0.57%** (0.46–0.63) | **1.65%**: menu bar app 1.52% (1.39–1.85), background service 0.13%, helper 0% |
| Energy of that processor work | 1.5 mW | 7.1 mW for the menu bar app; the background service runs as root and can't be read |
| Memory | 44 MB | 202 MB (menu bar app 175, helper 27), plus the background service |

**How:** `ps -o time=` as before, and macOS's own usage record per process (`proc_pid_rusage`:
processor time, energy in nanojoules, memory footprint), read every 30 s by a throwaway meter in
the scratch folder. The two agreed on processor time to within 0.1 point.

**What it means:** set up here to show less, iStat uses about three times Baro's processor time,
about five times its energy and four to five times its memory. Baro is where earlier measurements
put it (0.49–0.57%).

**Not measured:** either app with its menu open (both read much more then), and the drawing of
the menu bar itself, which macOS does in its own processes for every app.

**Next:** after the Network reading, measure again the same way.

## 2026-12-07 — Network: pictures first

**Request:** "Yes, show pictures", for the Network reading, the next block on the roadmap.

**Checked first, on this Mac, the way a normal app would read it:**

- **Speeds:** macOS's byte counts per connection, about 1 ms per read. They reach normal apps
  only 32 bits wide (already known from Mac Status), so a speed is the difference between two
  reads.
- **VPN:** with one on (as here), its traffic shows twice: inside the VPN and again on the
  Wi-Fi. Baro will add up only the real connections (Wi-Fi and Ethernet).
- **Apps:** `nettop` lists each app's network use without admin rights, about 10 ms per look.
  Baro would look every 3 s while the panel is open, as it runs `ps` for the other panels.
- **Wi-Fi:** signal, noise, link speed, band, channel and standard can be read. The network's
  name can't: macOS shows it only to apps allowed to see your location, so it's left out.

**Pictures:** `Design/network/network-dark.png` and `-light.png`, drawn
by `Design/network/draw_network_screens.swift` together with Baro's own code. The readings, apps
and addresses in them are made up.

1. **In the menu:** a fifth row, Network: the download speed, with upload and the connection
   under it. Its bar shows how much of the connection's speed is in use.
2. **Its panel:** download and upload now and over the last 2 minutes; the connection (standard,
   band, signal, link speed, address, VPN); the five apps using the network most.
3. **In the menu bar, his choice:** A nothing new (the network is read only while the menu is
   open), B the two speeds beside the CPU bars, or C a small graph. B and C add one setting
   (Network in the menu bar: Off, Speeds or Graph).
4. **On a cable** (the Mac Studio): the Connection card shows the cable's speed in place of the
   Wi-Fi lines.

**For the build:**

- A menu row starts its detail line 42 points after the name. "Network" is longer, so its
  detail starts after the name.
- At full speed, 10-gigabit Ethernet fills the 32-bit counts in about 3.4 s, so on the Mac
  Studio the counts must be read at least every 2 s, even when Refresh is set to 5 s.

**His pick:** "i like B also make the numbers same color as the arrow": B, with each number in its
arrow's colour (orange up, blue down). The pictures were redrawn that way; the row and panel
were approved as drawn.

## 2026-12-07 — Network built (0.9.0)

**Request:** the pick above, B with the numbers in the arrows' colours.

**Built, as drawn:**

- **A fifth row, Network:** the download speed, then upload and the kind of connection under
  it. The bar shows how much of the connection's speed is in use. "Network" is longer than the
  other names, so a row now starts its detail line after its own name when it needs to.
- **Its panel:**
  - download and upload now, and bars for the last 2 minutes (download up, upload down);
  - the connection: on Wi-Fi the standard, band and channel, signal and link speed; on a cable
    its speed; then the address and whether a VPN is on;
  - the five apps using the network most, from `nettop` about every 3 s while the panel is open.
  - On a cable the panel is shorter: it takes its height each time the menu opens.
- **Speeds in the menu bar:** right beside the CPU bars, in the same menu bar item, upload over
  download, each number in its arrow's colour, always the same width (first built as a second
  item: see "On screen" below). It follows Colour or Plain and the Refresh
  speed. Settings has one new switch (Menu bar › Network speeds, off at first); the section is
  now called "Menu bar". It is switched on here.
- Release notes for 0.9.0 are in `CHANGELOG.md`; the version is 0.9.0 (build 23).

**Checked:**

- Built without warnings; `--selftest` reads Wi-Fi on en0, its link speed, an address and the
  VPN (on here), the Wi-Fi's standard, band, channel and signal, and the busiest app.
- `--render` draws the panel, the menu with the fifth row and the speeds item as designed.
- Installed in /Applications and running.
- **What it costs** (3 minutes each, menu closed, 2 minutes after launch): with the speeds off,
  0.57% of one core and 1.4 mW, the same as 0.8.1. With them on, 0.88% and 2.7 mW: the second
  menu bar item is redrawn every 2 seconds. iStat Menus, showing network and battery, used about
  1.5% in the quiet minutes of the same run. The app list costs Baro about 3 ms of processor
  time per refresh, only while the panel is open.

**On screen** (his "Yes, check it", with full-screen control):

- His Mac has two displays. On the external one (HP P224) the speeds showed, but as a second
  item macOS put them to the left of the CPU bars, not to the right as drawn.
- On the MacBook's own screen the menu bar is full (the camera notch takes the middle), and
  Baro's icon doesn't show there at all, with the speeds or without them.
- So the speeds are now drawn into the CPU icon's own item, right of the bars. That also leaves
  the menu attached to one item, as before (two items shared it). Checked again on the external
  display: the bars, then the speeds, as in the picture.
- Not checked: clicking it and the Network panel on screen. Clicks in the menu bar opened no
  menu during this check, not even the Apple menu, so the menu and panel were only checked with
  `--render`.

**Not released:** 0.9.0 waits for his word (test release, then promote). Before releasing, the
README needs Network in its list and new pictures (the menu now has five rows).

## 2026-12-07 — Before committing 0.9.0: the speeds' background, frames, and readings on hover

**Requests:** "the network speed is barely visible, can you add a dark transparent background?";
then "in the App menu Icon add white rectangle around the icon for both the CPU and network. In
the graph for each panel if i hover it should give me the percentage or usage and the time";
then, with a picture of his menu bar, "the white rectangle looks ugly... match the look of istat,
make it less white to grey... the corners pixelation are showing... less rounding".

**Done:**

- **The speeds' background:** the speeds sit on a dark see-through pill, in brighter steps of the
  orange and blue so they read on a light menu bar too.
- **Frames:** the CPU bars and the speeds each sit in a thin frame, as in iStat Menus: a 1-point
  see-through grey line with small corners, on whole pixels so it stays sharp on his 1× external
  display. The first, bright white version with rounder corners lasted one look. The speed text
  is half a point smaller so the "/" of the lower line stays off the frame.
- **Readings on hover:** in every panel's graph (CPU, RAM pressure, SSD, GPU, Network), resting the
  pointer marks the reading under it with a thin line and shows its value and time in a small
  solid label, e.g. "User 19% · System 6%" over "9:39:30 AM" (below the graph in the Network
  panel, so it doesn't cover the speeds now). Each graph point now keeps the time it was taken.
  An open panel also checks where the pointer is ten times a second, in case the menu doesn't
  pass mouse moves to a panel (the panels' menu items can't be chosen, on purpose).

**Checked:**

- Built without warnings; installed and running.
- Pictures: `Design/network/built-frames.png` (the frames, drawn at 1× and checked pixel by pixel
  against his screenshot of iStat's), `Design/hover-light.png` and `Design/hover-dark.png` (the
  five panels with the pointer resting on each graph).
- **Cost, 3 minutes with the menu closed throughout:** 0.78% of one core with the speeds on
  (0.88% as a second item, 0.57% with them off).
- Not on screen: the hover in the real menu. Menus couldn't be opened with the screen tools today,
  neither by a click nor from Baro's own code (tried and taken out again). It needs a try by hand.

**Then:** "looks good, make the dark background for the network 30% more transparent and also add
the options in the setting to hide the network menu bar". The speeds' background is now 52% black
instead of 75%. On his brown menu bar the numbers still read well; on a very light menu bar they
read less well than before. The switch to hide the speeds was already there: Settings › Menu bar ›
Network speeds (`Design/settings-*.png` now show it).

**Committed and pushed** on his word ("commit and push it"): 0.9.0 is on GitHub's `main`. It is
not released: no test release yet, and friends' copies are offered nothing.

## 2026-12-07 — 0.9.0: the README, then the test release

**Request:** "Yes, prepare it": update the README and make a 0.9.0 test release.

**README:** Network is now in the tagline, the introduction and the features (its panel, the
speeds beside the icon, and any moment in the graphs on hover). The menu bar section has a picture
of the graph with the speeds, Settings lists the Network speeds switch, and a new question says why
Baro doesn't show the Wi-Fi's name. The pictures are new, from `--render`:

- **The main picture:** the five-row menu, the icon with the speeds, and the CPU panel with the
  pointer resting on its graph. The made-up history ends at 9:41, the made-up clock's time, so the
  label's time fits.
- **The panels picture:** memory, SSD, GPU and network, side by side.

`Scripts/readme-pictures.swift` draws the main picture wider (680 points) and adds the panel.

**Checked:** `Scripts/test-update.sh`: 19 passed. Every picture was looked at, light and dark;
nothing personal in them.

**Then:** committed and pushed, then `./release.sh test 0.9.0`.

**Test release:**

- `./release.sh test 0.9.0` published v0.9.0 as a pre-release. GitHub's newest release is still
  0.8.1, so no copy of Baro is offered it yet.
- This Mac's Baro, pretending to be 0.0.1 and reading the test feed, updated itself from GitHub
  into /Applications and reopened in about 7 s, the check and the download included.
- The installed app has the same code hash as the release's zip (`8ecf3280…`), and the zip's
  SHA-256 matches its `latest.json`.

**Released to everyone** on his "Yes, release it": `./release.sh promote 0.9.0` made v0.9.0
GitHub's newest release. The feed every copy reads serves exactly the `latest.json` signed here,
the release holds the disk image, the zip and the feed, and this Mac's copy is offered nothing
(`--check-update`: "No newer version"). Friends' copies offer 0.9.0 at their next check.

## 2026-12-07 — Graph ranges, RAM use and Battery: pictures first

**Request:** "in the RAM panel, in the Graph instead of pressure show the RAM usage"; "for the graph
add the option to log the Data up to 24 Hours, with toggle option of (5 Min, 1 hour, 12 hours,
1 day), for all graph except SSD"; "For the battery show me a pic of how your going to lay it down".

**Checked first:** the battery reports everything shown here without admin rights
(`AppleSmartBattery`): charge, charging, time to full or empty, cycles and the design's cycle count,
the design capacity, the charger's watts, and the power telemetry (what the Mac draws, what comes
in, what goes into the battery). Its temperature comes from the battery sensors Baro already reads.

**Pictures (waiting for his OK):** `Design/battery/battery-dark.png` and `-light.png`.

1. **Graphs:** a switch on every graph but the SSD's (5m, 1h, 12h, 1d). One choice serves all
   graphs and is remembered. Baro keeps a day of readings and saves them, so a restart or an update
   doesn't empty the graphs; a gap is a time the Mac was asleep. The RAM graph shows memory used,
   and pressure moves into the card above it.
2. **Battery (MacBooks only):** a sixth row (the charge, then charging or the time left; its bar
   amber below 20%, red below 10%) and a panel: charge and time left, temperature, the charge over
   the chosen time, power, health, and the apps using the most energy. Not in the menu bar unless he
   asks.

**His answer:** "nice i like what you have done", with one change: "for the Battery make the icon in
different colors not just blue for the 3 status, with RED color only when it reach 20%". The
picture was redrawn that way: green on the charger, blue on battery, red from 20% down.

## 2026-12-07 — Graph ranges, RAM use and Battery, built (0.10.0)

**Built, as approved:**

- **Graph ranges:** the CPU, RAM, GPU, Network and Battery graphs have a switch: 5m · 1h · 12h ·
  1d. One choice serves all of them and is remembered (5 minutes at first).
  - Each graph keeps, per range, 60 readings averaged over 5 s, 1 min, 12 min or 24 min: up to a
    day, placed by their time, with a gap where the Mac slept. The hover label shows the time,
    and the day when it isn't today.
  - The readings are saved to `graphs.json` (Application Support) every 5 minutes, when Baro
    quits or updates, and when it is stopped from the command line; Baro reads them back when it
    starts.
- **RAM:** the graph shows memory used. Pressure moved into the first card, and memory is read every
  5 s (pressure was read every 15 s).
- **Battery** (MacBooks only), as in the picture:
  - **The row:** its icon shows the charge, with a bolt while charging. The icon and the bar are
    green on the charger, blue on battery, and red from 20% down.
  - **The panel:** the charge, what it is doing and the time left; the battery's temperature; the
    charge over time; power; health; the apps using the most energy.
  - On a Mac without a battery the row is hidden.
- The version is 0.10.0 (build 24), and `CHANGELOG.md` has its notes.

**Checked:**

- **Build:** no warnings.
- **`--selftest`:** it reads the battery as `ioreg` does. It showed 70%, "Not charging" (a 20-W
  charger giving 7.9 W while the Mac used 8.2 W), 47 of 1,000 cycles and a maximum capacity of
  100%. The energy list ranked his apps by milliwatts, at about 10 ms a look.
- **`--render`:** every panel has its switch, and the RAM and Battery panels look as approved.
- **Saving:** stopping Baro wrote `graphs.json`, and the next launch read it back.
- **Cost:** 0.67% of one core over 3 minutes with the menu closed and the speeds on (0.78% before).
  The extra reads cost nothing measurable.

**Not checked on screen:** clicking the switch and hovering in the real menu. The screen-control card
timed out while he was away. A click reaches the switch as a mouse-down or through the panel's own
look at the mouse button (30 times a second while it is open), in case the menu passes it on to
neither.

**Before a release:** the README needs Battery and the graph ranges, and new pictures (the menu now
has six rows).

**Then:** "yes check them but also you have text over lap", with a picture of the Battery panel's
title, where "Not charging · 20-W charger" ran over "Battery".

- **Fixed:** a panel title's detail now gets only the room its title leaves (cut short with "…"
  if it must be). The Battery's detail names only the charger ("20-W charger", or "On battery"),
  since its state is under the dial. Checked with `--render`; installed.
- **The on-screen check, tried again with his OK, still couldn't open a menu.** Not Baro's,
  and not even the Apple menu: the clicks reached the menu bar but nothing opened.
  - A window of macOS's Screenshot tool (`screencaptureui`, running since Dec 4) has covered the
    MacBook's own screen all along; it may be what stops menus opening.
  - So clicking the switch and hovering in the real menu are still unchecked.

**Checked by him in the real menu:** "Both work": the range switch reacts to clicks, and the
pointer's reading and time show on the graphs.

**Committed and pushed** on his word ("Yes, commit and push"): 0.10.0 is on GitHub's `main`, not
released (no test release yet; friends' copies are offered nothing).

## 2026-12-07 — 0.10.0: the README, then the test release

**Request:** "Yes, prepare it": update the README and make a 0.10.0 test release.

**README:**

- **Text:** Battery is now in the tagline, the introduction and the features (its panel, in the
  state's colours), and so are the graph ranges ("Look back up to a day"). The memory panel's line
  now says memory used over time.
- **The main picture:** the six-row menu with the green Battery row, and the CPU panel with the
  switch and the pointer's reading.
- **The panels picture:** two rows, memory, SSD and GPU over network and battery (drawn by
  `Scripts/readme-pictures.swift`).

**Checked:** `Scripts/test-update.sh`: 19 passed. Every picture was looked at; nothing personal in
them.

**Then:** committed and pushed, then `./release.sh test 0.10.0`.

**Test release:**

- `./release.sh test 0.10.0` published v0.10.0 as a pre-release; GitHub's newest is still 0.9.0.
- This Mac's Baro, pretending to be 0.0.1, updated itself from it and reopened in about 7 s. The
  app in /Applications was replaced at that moment and has the same code hash as the release's zip
  (`9b856722…`; the copy installed before was built from the same code, so its hash was the same).
- The zip's SHA-256 matches its `latest.json`. `Scripts/test-update.sh`: 19 passed.

**Released to everyone** on his "Yes, release it": `./release.sh promote 0.10.0` made v0.10.0
GitHub's newest release. The feed every copy reads serves exactly the `latest.json` signed here,
the release holds the disk image, the zip and the feed, and this Mac's copy is offered nothing.
Friends' copies offer 0.10.0 at their next check.

## 2026-12-08 — CPU and GPU temperature graphs: pictures first

**Request:** "before adding the fan and NPU, i want add another graph for CPU and GPU temp, i am
not sure if ram have it".

**What the sensors measure** (checked on this Mac before drawing):

- **Memory:** no temperature of its own. Neither the SMC nor macOS's other list of sensors (the
  one with "PMU tdie", "NAND CH0 temp" and "gas gauge battery") has anything named for the memory,
  which sits inside the chip's package. Seven SMC sensors (`TfC*`) warmed the most while six cores
  copied memory as fast as they could, but nothing says what they measure, so Baro doesn't show
  them as the memory's.
- **The CPU has two sets of sensors.** Loading the core groups one at a time:
  - The 23 `Tp` sensors follow the 6 Super cores: +13 °C in 3 s with only those cores busy, while
    `Tm` rose 2.
  - The 40 `Tm` sensors follow the 12 Performance cores: +12 °C in 3 s once those worked too.
  - Until now Baro's CPU temperature came from `Tp` alone, so the Performance cores were left out.
- **Cost:** one sensor read takes about 0.2 ms, but only 0.02 ms of it is Baro's own processor
  time (the rest is waiting for the chip's controller). A day of history means reading them with
  the menu closed too; that should cost very little, to be measured once built.

**Pictures:** `Design/temperature/temperature-light.png` and `temperature-dark.png`, drawn by
`draw_temperature_screens.swift` with Baro's own drawing code (made-up readings and apps):

1. (my pick) The temperature graph under the use graph, in the same card, with one switch for both.
   The CPU gets one line per core group, the GPU one line. The scale is fixed at 30–110°, with a
   dashed line at 80°, where the temperature dot turns amber. Pointing at it shows both readings.
2. The same graph on a card of its own, with its own switch.

**Open:** his pick, then the build. The build also brings the Performance cores' sensors into the
CPU temperature, the menu row's included.

## 2026-12-08 — Temperature graphs built (0.11.0)

**Request:** "Build option 1".

**What changed:**

- **CPU and GPU panels:** a temperature graph under the use graph, in the same card, drawn as
  approved:
  - It uses the same 5m · 1h · 12h · 1d switch as the use graph.
  - The scale is fixed at 30–110°, with a dashed amber line at 80°.
  - The CPU has a blue line for the Super cores and a green one for the Performance cores, with
    each group's temperature under the graph. The GPU has one line, with "Now" and the graph's
    highest point.
  - Pointing at a temperature graph shows its readings and time **above** the graph. The only change
    from the picture: below the graph, the label hung out of the card.
- **The CPU temperature now counts the Performance cores.** On Macs with Performance (M) cores, Baro
  reads their 40 `Tm` sensors along with the 23 `Tp`. The menu row and the panel's temperature line
  show the average and the hottest of all 63. On other Macs the CPU stays one line. The remembered
  sensor list moved to a new version, so every Mac looks again; the old list is removed.
- **With the menu closed**, Baro reads the temperatures every 4 s for the graphs:
  - The CPU reads every sensor. Under load, six or a dozen of them strayed up to 2° from the full
    average.
  - The GPU reads six sensors, which agree within 0.2°.
  - They are saved with the other graphs, so restarts and updates keep them.
- Version 0.11.0 (build 25), with two lines in CHANGELOG.

**Checked:**

- `--selftest` against a raw read of every sensor:
  - CPU: 41.0° (Super 41.2°, Performance 40.8°); the raw read a moment later gave 41.3°
    (41.7° and 41.0°).
  - GPU: 40.6°, against 40.7° raw.
- Under load, the right group warmed:
  - With six busy threads, which macOS puts on the Super cores: Super 57.7°, Performance 45.3°.
  - With all 18 cores busy: 62.3° and 62.5°.
- `--render`: the CPU and GPU panels in light and dark, with the pointer on each graph. Looked at.
- Installed in /Applications as 0.11.0. The remembered list holds 111 sensors (63 for the CPU).
- **Cost with the menu closed** (`ps -o time=` over 90 s; his settings: core bars, network speeds in
  the menu bar, 2-s refresh):
  - 0.10.0, after running 29 hours: 0.76% of one core, 96 MB.
  - 0.11.0, 2½ minutes after starting: 0.68%, 60 MB.
  - The difference is within run-to-run variation: the temperature readings cost too little to
    show. Each CPU pass is 63 reads of 0.02 ms of processor time.
- `graphs.json`, saved 5 minutes after the start, holds both new graphs: the CPU's with two lines, the
  GPU's with one. Each has 59 readings in the last 5 minutes, all taken with the menu closed.

**Open:** his look at the real panels (the tools can't open the menus on this Mac). Then commit,
README and release when he asks.

## 2026-12-08 — Fans: pictures, then built (0.11.0)

**Request:** after "ok now what is next": "i like the fan no need for the NPU". So the Neural
Engine is off the list, and Fans came next, pictures first.

**What the fans report** (checked before drawing):

- The SMC gives the number of fans (`FNum`: 2 here) and, for each, its speed (`F0Ac`, `F1Ac`), its
  lowest speed (`F0Mn`, 1,350 for both) and its top speed (`F0Mx`: 5,349 and 5,777). All are read
  without admin rights.
- In light use both fans stop (0 rpm). After a load they turn at about 1,350 and 1,460.
- Each read costs about 0.02 ms of processor time.

**Pictures:** `Design/fans/fans-light.png` and `fans-dark.png`.

- **The row:** the fans' average speed in rpm, with how close they are to their top speed. It says
  "Off" while they rest, and "their lowest speed" when they turn slowly. The bar turns amber from
  70% of top speed and red from 90%, like the other rows.
- **The panel:** the speed now on a dial, each fan against its own top speed, the speed over the
  chosen time (on the same switch as the other graphs), and the CPU and GPU temperatures that drive
  the fans.
- The first drawing gave each fan its own line, but they lay on top of each other, so the graph
  shows their average.

**Approved** with one change: "looks great, move it above the battery in the main panel". The
picture was redrawn that way.

**Built** (still 0.11.0, which isn't released yet; build 26):

- A fan reader (`FanSensor`) and a Fans row above Battery, with its panel. The row is hidden on a
  Mac without fans.
- With the menu closed, the fans are read every 4 s for the graph, which is saved like the others
  (`fans` in `graphs.json`).
- The panel's temperatures are the ones the CPU and GPU rows already read (`Temperatures.current`),
  so no row reads another's.
- Baro only reads the fans; it never changes their speed.

**Checked:**

- `--selftest` against a raw read: both fans off, lowest 1,350, tops 5,349 and 5,777: the same
  figures. The row said "Off · 2 fans · resting, the Mac is cool".
- Under load (all 18 cores for 50 s) the fans came on after about 40 s:
  - Baro read 1,349 and 1,455 rpm; the raw read a moment later gave 1,348 and 1,461.
  - The row said "1,400 rpm · 2 fans · their lowest speed".
- `--render`: the panel, light and dark, with the pointer on the graph, and the menu with Fans above
  Battery. Looked at.

## 2026-12-08 — Network speeds in bits, with a choice in Settings (0.11.0)

**Request** (while the Fans build was being measured): "in the network make the speed in Kbit and
Mbit, and an option in setting to switch between them". A change of units and one new setting on
screens that already exist, so it was built straight away, as with the speeds-in-the-menu-bar
switch.

**What changed** (build 27):

- **Every network speed is in bits now:** "850 Kbit/s", "9.6 Mbit/s", "124 Mbit/s", "1.2 Gbit/s",
  counted in steps of 1,000, as networks are. That covers:
  - the row and its upload line;
  - the panel's two big numbers, the graph's peak and the pointer's label;
  - the busiest apps;
  - the speeds beside the icon, and what VoiceOver reads for the icon.
- **The choice:** Settings › Menu and panels › "Network speeds in": "Kbit/s, Mbit/s" (the default)
  or "KB/s, MB/s" (`networkInBytes`). The speeds beside the icon follow it too.
- **The SSD's read and write speeds stay in bytes.**
- **Widths:**
  - The speeds beside the icon are sized for the widest speed in the chosen unit, so in bits that
    item is a few points wider.
  - In the panel, a long speed ("680 Kbit/s") shrinks a little where it wouldn't fit its half of the
    card.
  - The row's upload line is cut short with "…" rather than run into the number, as before.

**Checked:** `--render` in bits (the menu, the panel, the speeds beside the icon, Settings) and once
in bytes, set for that run only (`-networkInBytes YES`; nothing saved): the speeds beside the icon
were back to "85 KB/s" at their old width.

**Cost of the Fans row and the new units** (`ps -o time=` over 90 s, about 4 minutes after each
start, his settings):

- Build 26 (Fans): 0.83% of one core.
- Build 27 (units): 2.51% in the first run, then 0.74% in a second run straight after.
- A 10-second profile between the two runs found Baro idle, so the high first run most likely
  covered him using the menu and its panels (he was looking at the network speeds then).
- With the menu closed it stays where 0.10.0 was (0.76%). Memory: a footprint of 59 MB after the
  menu had been opened. The larger `ps` figure, 128 MB, also counts shared system libraries.
- The saved history holds the new `fans` graph (61 readings in the last 5 minutes, all 0 rpm: the
  fans were resting).

**Committed and pushed** on his word ("Commit and push"): 0.11.0 (build 27) is on GitHub's `main`,
not released (no test release yet; friends' copies are offered nothing). Before it:
`Scripts/test-update.sh`: 19 passed, and a scan of the changes found nothing personal.

## 2026-12-08 — 0.11.0: the README, then the test release

**Request:** "Yes, prepare it": update the README and make a 0.11.0 test release.

**README:**

- **Text:** Fans joins the tagline, the introduction, the one-click line and the panels list. The
  CPU and GPU lines now say use and temperature over time, which also replaces "the last 2 minutes"
  (out of date since the 0.10.0 switch); so does the Network line. Settings gains "Network speeds
  in", and Questions gains "Why do the fans show Off?".
- **Pictures:**
  - The main picture shows the seven-row menu with Fans, speeds in Kbit/s and Mbit/s beside the
    icon, and the CPU panel with its temperature graph.
  - The panels picture is two rows of three: memory, SSD and GPU over network, fans and battery.
  - The menu bar picture is wider in bits (shown 399 wide, was 381).
- **`--render` uses made-up temperatures now too**, to fit its made-up graphs. The live ones, from a
  Mac warmed by the drawing itself, had given the GPU "Now 69°" beside "Highest 56°". This only
  changes the pictures, not the app.
- Every picture was looked at: sample apps and made-up readings only, nothing personal.

**Then:** committed and pushed (`05257a1`), then `./release.sh test 0.11.0`.

**Test release:**

- `./release.sh test 0.11.0` published v0.11.0 as a pre-release, with the disk image, the zip and
  `latest.json`. GitHub's newest is still 0.10.0, so no copy is offered it yet.
- `latest.json`: version 0.11.0, the zip's SHA-256 (`afd401e0…`, checked against a fresh
  download), its signature, and the four "- " lines of CHANGELOG as the notes.
- This Mac's Baro, pretending to be 0.0.1, updated itself from the test release and reopened in
  about 6 s. The app in /Applications was replaced at that moment and has the same code hash as
  the release's zip (`c7170634…`).
- `--check-update` afterwards: "No newer version (this copy is 0.11.0)".

**Released to everyone** on his "Yes, release it":

- `./release.sh promote 0.11.0` made v0.11.0 GitHub's newest release. What every copy now reads:
  "Newer version 0.11.0", with the four notes and the zip's SHA-256.
- The feed every copy reads serves exactly the `latest.json` signed here, and the disk image behind
  the README's link is the one built here (both compared byte for byte).
- The release holds the disk image, the zip and the feed. This Mac's copy is offered nothing ("No
  newer version (this copy is 0.11.0)") and still has the release's code hash.
- Friends' copies offer 0.11.0 at their next check.

## 2026-12-10 — Other devices' batteries: pictures first

**Request:** "under the battery can we add other devices batteries too? Like, for example, mouse
keyboard and game controller?"

**What this Mac reports** (checked before drawing):

- **Found through `pmset`'s list:** two Bluetooth LE devices, a Logitech mouse at 90% and a Logitech
  keyboard at 50%, along with the Mac's own battery. Baro can read the same list without admin rights.
  The call isn't in Apple's published headers, so Baro would look it up while running and simply
  show no devices if a future macOS drops it.
- **Each device comes with:** its name, its charge, the level macOS warns at (20%), whether it is on
  battery, and its connection.
- **The device's kind is unreliable:** macOS calls the keyboard a "Mouse", and the devices' input
  descriptions can't tell the two apart (both declare keyboard, mouse and pointer). So Baro would use
  the name as well to pick the icon.
- **Apple's own Magic devices** put their charge in another place (the IORegistry). None is
  connected here, so that wasn't tried.
- **Game controllers:** their charge comes from Apple's game controller support. None was connected,
  so it couldn't be tried yet.

**Pictures:** `Design/devices/devices-light.png` and `devices-dark.png` (made-up devices):

1. (my pick) One "Devices" row under Battery: the lowest charge and whose it is, red from 20% down.
   Its panel lists each device with its charge and what it is doing, then all of them over the
   chosen time; a gap means a device wasn't connected. It also works on a Mac Studio, where the
   Battery row is hidden, and hides when no such device is connected.
2. A row for each device under Battery: easier to see at a glance, but the menu grows by a row per
   device, and rows come and go as devices connect.

Inside the Battery panel was left out: on a Mac Studio there is no Battery row to open.

**Open:** his pick. Then connect a game controller to check what it reports.

## 2026-12-10 — Devices: built (0.12.0)

**Request:** "Build option 1": one Devices row under Battery, with its panel.

**What changed:**

- **The reader** (`DeviceBatteries`) reads macOS's list of accessory batteries (what `pmset -g accps`
  shows) and adds game controllers through Apple's game controller support, unless the list already
  has them.
  - By then the list also held his AirPods (the earbuds together, and the case on its own), so
    headphones came in as well.
  - A device's kind is taken from its name first, then from macOS's category: macOS calls his
    keyboard a "Mouse", and its name gives it away.
- **The row** shows the lowest charge among the devices that aren't charging, and whose it is:
  "50% · 4 devices · lowest: keyboard". It is red from 20% down (the level macOS warns at). It hides
  whenever no such device is connected; that is checked each time the menu opens, which modules can
  now ask for (`isShown`).
- **The panel** lists each device with its icon, name, charge bar and state, then their charge over
  the chosen time.
  - Each device keeps its own graph, saved with the others; a graph is dropped once it has nothing
    from the last day.
  - The pointer's label lists every device's charge at that moment. With three devices it didn't fit
    one line, so labels can now take more lines, and this one sits above the graph: the one change
    from the picture.
- **With the menu closed**, the devices are read every 20 s for the graphs (one list costs 0.06 ms of
  processor time). That is often enough for the 5-minute graph to draw lines rather than dots.
- Version 0.12.0 (build 28), with its line in CHANGELOG.

**Checked:**

- `--selftest` against `pmset -g accps`: the earbuds case 61%, the AirPods 80% and charging, the mouse
  90% and the keyboard 50%, the same four figures. The keyboard is called a keyboard.
- `--render`: the panel, light and dark, with the pointer on the graph (the label on two lines), and
  the menu with the Devices row. Looked at. Every other pointer label looks as before.
- Installed in /Applications as 0.12.0.

**Not tried yet:** a game controller (none connected), and Apple's Magic devices (none here).
- **Cost** with the menu closed (`ps -o time=` over 90 s, about 4 minutes after starting): 0.72% of
  one core, the same as 0.11.0, with a 19 MB footprint before the menu was first opened.
- The 5-minute save holds the four devices' graphs, 14 readings each in the last 5 minutes.

## 2026-12-11 — Devices: the graph taken out (0.12.0, build 29)

**Request:** "remove the graph from the device batteries panel".

**What changed:**

- **The panel** is now the list of devices alone: each one's icon, name, charge bar and state.
- **No reading with the menu closed:** with no graph to fill, Baro no longer reads the devices every
  20 s. They are read as the menu opens (which also decides whether the row shows), then every 5 s
  while it is open.
- **No saved history:** the devices' graphs are no longer saved. The ones the first 0.12.0 build
  saved on this Mac are dropped from `graphs.json` the next time Baro starts.
- **The pointer's label** went back to one line. It had been made to wrap only for that graph; every
  other graph's label is one line.
- Still 0.12.0 (build 29), not committed. The CHANGELOG line no longer mentions the charge over time.

**Checked:** built without warnings. `--render` drew the panel with the list alone. Installed;
`--selftest` still reads the four devices (earbuds case 61%, AirPods 80% charging, mouse 90%,
keyboard 50%).

**Committed and pushed** on his word ("commit and push"): 0.12.0 (build 29) is on GitHub's `main`,
not released (no test release yet; friends' copies are offered nothing). Before it:
`Scripts/test-update.sh`: 19 passed, and a scan of the changes and pictures found nothing personal.

## 2026-12-11 — 0.12.0: the README, then the test release

**Request:** "Yes, prepare it": update the README and make a 0.12.0 test release.

**README:**

- **Text:** the tagline now says "fans and batteries". The introduction says a Devices row shows which
  wireless device needs charging first. Devices joins the one-click line and the panels list, and a
  new question explains which devices show their battery.
- **Pictures:**
  - The main picture's menu has eight rows, the last one Devices.
  - The panels picture puts the short Devices panel under the Fans panel, so it keeps its size: the
    script now stacks panels within a column.
  - Made-up devices only.
- Every picture was looked at: nothing personal.

**Then:** committed and pushed (`a4af02d`), then `./release.sh test 0.12.0`.

**Test release:**

- `./release.sh test 0.12.0` published v0.12.0 as a pre-release, with the disk image, the zip and
  `latest.json`. GitHub's newest is still 0.11.0, so no copy is offered it yet. `latest.json` carries
  the zip's SHA-256 (`82e70afe…`, checked against a fresh download) and the one CHANGELOG line.
- This Mac's Baro, pretending to be 0.0.1, updated itself from it. The installed copy, built this
  morning from the same source, already had the release's code hash, so the hash alone proved
  nothing. The swap itself was watched instead: about 6 s after the start the app in /Applications
  was replaced and Baro reopened as a new process without the test switches. It has the release's
  code hash (`22cf1cc2…`).
- `--check-update` afterwards: "No newer version (this copy is 0.12.0)".

## 2026-12-11 — The game overlay, for 1.0: plan and pictures

**Request:** "one last thing to make this a worthy Version 1.0: let's build a telemetry window while
I am playing games that is fully customizable; look at other examples on the internet. This should
be optional, triggered by me when I want it. Let's plan first and show me how you are going to do it."

**What other overlays do** (looked up the same day):

- **MangoHud** (Linux): pick the readings; corner or edge position; a horizontal layout; font size;
  background opacity; a key to show and hide it.
- **MSI Afterburner with RivaTuner:** each reading is "shown in the on-screen display" or not, as text
  or a graph, with colours. RivaTuner places it, sizes it and has a layout editor.
- **Steam:** levels from a lone frame rate, to a strip across the top, to a box with temperatures,
  to everything.
- **The Xbox Game Bar's Performance widget:** pick the readings, accent colour, a transparency slider,
  and whether clicks go through to the game.
- **On the Mac:** Apple's own Metal Performance HUD shows a game's frame rate. It is switched on with
  a setting (`MTL_HUD_ENABLED`) that macOS passes to games started afterwards. No other app can read
  a game's frame rate.

**The plan:**

1. **Pictures** (this entry): `Design/overlay/`. Three layouts over a made-up game (A strip, B list,
   C graphs), the new Settings section, and a new menu line. Wait for his OK and his choices.
2. **The overlay window:**
   - A small see-through panel above everything, full-screen games included, on every desktop.
   - Clicks go straight through it, and it never takes the keyboard from the game.
   - It stays out of screenshots and recordings unless he chooses otherwise.
3. **Showing it:**
   - A keyboard shortcut that works anywhere (⌃⌥⌘O at first, changeable in Settings), with no extra
     permission needed.
   - "Show game overlay" in Baro's menu.
   - Never on its own: only when he asks.
4. **Settings › Game overlay**, all live on the overlay:
   - the layout;
   - which readings and their order (dragged);
   - the position (a corner or edge, or dragged while Settings is open);
   - the size, how see-through the background is, the colours and how often it updates.
5. **Readings** from Baro's own rows:
   - CPU use, temperature and speed; GPU use and temperature; memory; fans; network; the controller's
     and the Mac's battery; a clock.
   - While the overlay shows, only the chosen ones are read, at the chosen speed. Hidden, it costs
     nothing.
6. **Frames per second:** a switch for Apple's own counter in games, macOS's documented setting.
   - It works for Metal games opened after switching it on, and lasts until logout.
   - Baro can't count a game's frames itself.
7. **Checked with a real game** in full screen on both displays, and the cost measured while playing.
8. **Version 1.0.0:** a README section with pictures, CHANGELOG, a test release that updates this Mac,
   then the release. 0.12.0 (Devices) goes out with it, unless he wants it released first.

**Open:** his OK; which layout to start with; whether power (watts) belongs in 1.0 (it is on the
roadmap, and RivaTuner-style overlays often show it).

## 2026-12-11 — The game overlay: built (1.0.0)

**Request:** "haha i love all of them A, B, C". So all three layouts are choices in Settings, with
the list first.

**What was built:**

- **The overlay:** a see-through panel above everything, full-screen games included, on every
  desktop.
  - Clicks go through it, and it never takes the keyboard.
  - It stays out of screenshots and recordings unless he switches that on.
- **Showing it:**
  - The shortcut ⌃⌥⌘O, which works whichever app is in front and needs no permission. It can be
    changed in Settings (click it, then type the new one).
  - "Show game overlay" in the menu, above Settings, with the shortcut beside it.
  - The switch in Settings.
  - It starts hidden at every launch.
- **Settings now has two tabs:** "Baro" (as before) and "Game overlay".
  - The overlay's choices: layout; position (eight spots, or dragged while Settings is open); size;
    background; colours (Baro's, all white or all green); refresh (twice a second, every second,
    every 2 s); and screenshots and recordings.
  - Which readings show and in what order: a tick and up and down arrows for each.
  - The switch for Apple's frame-rate counter in games.
- **Readings:** from Baro's own rows. While the overlay shows, only the ones it needs are read, at
  its speed. Readings of one kind in a row share a line ("CPU 34% 62° 4.2 GHz"), and a controller
  shows only while one is connected.
- Version 1.0.0 (build 30). CHANGELOG's 0.12.0 section became 1.0.0, with the overlay's two lines
  on top.

**Checked:**

- `--render` drew each layout and the new Settings tab from the app's own code. Looked at.
- Installed, then started with the test switch `--test-overlay`. macOS's own list of on-screen
  windows showed the overlay at the screen-saver level (layer 1000), 14 points from the top-left
  corner of the main display, 233 × 132 points: the list with his readings, without the controller
  line (none connected).
- **Cost while it shows** (`ps -o time=` over 90 s, about 4 minutes after starting, with his readings
  on the list): 2.27% of one core, against about 0.7% with it hidden. On this 18-core Mac that is
  about a tenth of a percent of the whole processor.
  - A 10-second profile: about 0.9% goes to redrawing it (and the menu bar icon) each second, and
    about 0.65% to reading its readings each second, most of all the CPU speed.
  - Hidden, it reads and draws nothing.
- Baro was then started again without the test switch: the overlay is hidden until he asks for it.

**Open:** his try in a real game, in full screen, with the shortcut. Then the controller line with
his controller connected, and his choice of shortcut if ⌃⌥⌘O clashes with a game.

## 2026-12-11 — FPS in the overlay

**Request:** "add the FPS also to the list of options to add".

**What was built** (still 1.0.0; build 31):

- **The idea:** macOS doesn't give an app another app's frame rate. So Baro counts how many new
  frames the screen in front shows each second, through macOS's screen capture service
  (ScreenCaptureKit). It uses a tiny 32 × 18 picture it never looks at.
- **What it measures:** with a game in full screen, that is the game's frame rate, up to the
  display's refresh rate. The overlay itself is left out of the capture, so its own updates don't
  count.
- **The reading:** "Frames per second (FPS)" is now the first reading in the list, in yellow (as in
  RivaTuner). It is off at first, and "–" until it counts.
- **The permission:** it needs Screen Recording.
  - Ticking FPS (or "Allow…" under "Frames per second" in Settings) brings up macOS's question once.
    After that, the button opens System Settings' Screen Recording list. Settings shows "Allowed"
    once it is.
  - Baro is ad-hoc signed, so macOS may ask again after an update.
- **When it runs:** only while the overlay shows with FPS ticked. Hidden, or with FPS off, nothing is
  captured.
- Apple's own counter stays as the second switch under "Frames per second".

**Checked:**

- Built without warnings. `--render` draws FPS at the top of the list and the strip.
- Installed.
- Not counted yet: the permission is his to give (System Settings), so the first real count comes
  with his try in a game.

**Committed and pushed** on his word ("commit and push"): 1.0.0 (build 31, the game overlay with FPS)
is on GitHub's `main`, not released (no 1.0.0 test release yet; friends' copies are offered nothing).
Before it: `Scripts/test-update.sh`: 19 passed, and a scan of the changes and pictures found nothing
personal.

## 2026-12-11 — 1.0.0: the README, then the test release

**Request:** "Yes, prepare it": update the README and make the 1.0.0 test release.

**README:**

- **Text:**
  - The tagline adds "an overlay of live readings for your games", and the introduction says to press
    ⌃⌥⌘O while playing.
  - The features gain "A game overlay", and "Light on your Mac" says what it costs while it shows.
  - A new section, "The game overlay": how to show it, what Settings › Game overlay holds, and how FPS
    works.
  - The Settings list gains the overlay's part.
  - A new question explains why FPS needs Screen Recording.
- **Pictures:**
  - `docs/overlay.png`: the list over a made-up game. Only shapes: no real game is shown.
  - `docs/overlay-layouts.png`: the strip and the graphs.
  - The Settings pictures, now including its game-overlay part.
  - The main picture's menu with "Show game overlay".
  - `--render` now also draws each layout on nothing (`overlay-*-clear.png`) for
    `Scripts/readme-pictures.swift`.
- **One change to the app on the way** (build 32): Settings' two parts are chosen with a two-part
  switch at the top instead of a tab view, whose tabs came out blank in the picture. It is the same
  kind of switch as the overlay's layout choice.
- Every picture was looked at: made-up readings and the made-up game; the Settings pictures show this
  Mac's own choices, as before.

**Then:** committed and pushed (`7c0d386`), then `./release.sh test 1.0.0`.

**Test release:**

- `./release.sh test 1.0.0` published v1.0.0 as a pre-release, with the disk image, the zip and
  `latest.json`. GitHub's newest is still 0.11.0 (0.12.0 stays a test release; 1.0.0 replaces it).
  `latest.json` carries the zip's SHA-256 (`f8426021…`, checked against a fresh download) and the
  three CHANGELOG lines.
- This Mac's Baro (build 31, so a different build from the release's 32), pretending to be 0.0.1,
  updated itself from it. About 6 s after the start the app in /Applications was replaced and Baro
  reopened without the test switches, with the release's code hash (`092b0522…`).
- `--check-update` afterwards: "No newer version (this copy is 1.0.0)".
- The overlay starts hidden after the restart, as at every launch. If he gave Screen Recording to the
  previous build, macOS may want it again for this one (a new code hash).

## 2026-12-11 — FPS shows "–" after the update

**Report:** "the FPS is not showing", after this Mac updated itself to the 1.0.0 test release.

**Cause:** macOS's Screen Recording permission belongs to one exact build of Baro.
- Baro is signed without a certificate (ad-hoc). Its signature names only that build's code hash
  (`designated => cdhash H"…"`), and macOS keeps the permission against that hash.
- macOS's permission log (tccd) answered Baro's checks with "allowed" from 10:26 to 10:46 (the build
  installed with 1.0.0), and "unknown" from 10:48, right after the update swapped in the release's
  build.
- Baro's own note at 10:51: "FPS: Screen Recording isn't allowed for this copy of Baro".
- So every update, and every build installed here, needs the permission again. System Settings may
  still show Baro switched on, but that switch belongs to the earlier build.

**Changed:** the frame counter now writes what happens to the system log (subsystem
com.avaagentone.baro, category `overlay`): not allowed, counting on which display, or the error.
Installed here.

**Found on the way:** in Claude's shell `log` is zsh's own builtin, so `log show …` printed nothing
(its error went to /dev/null). Use `/usr/bin/log` (now in CLAUDE.md, rule 5).

**Open:** signing Baro with its own certificate, made on this Mac (no Apple account, no name in it),
would let macOS recognise later versions as the same app and keep the permission. It needs a signing
key in this Mac's Keychain, so it waits for his answer.

## 2026-12-11 — Baro signed with its own certificate

**Request:** "Yes, sign it": sign Baro so that Screen Recording (FPS) survives updates.

**Done:**
- **The certificate:** `Scripts/make-signing-cert.sh` made "Baro Code Signing" in this Mac's login
  keychain. It is self-made and valid 20 years, with no Apple account and no name but Baro's.
  - It isn't marked as trusted, so no password was needed. codesign signs with it anyway.
  - Its key may be used only by codesign. Fingerprint `ED5D4390…D976`.
  - MacCleaner's script (its "MacCleaner Dev") showed the way, including the trap with Homebrew's
    OpenSSL. Unlike it, this one skips the trust step, which asked for the password.
- **The scripts:**
  - `build.sh` signs with the certificate when the Keychain has it, else ad hoc, and says so.
  - `release.sh` refuses a build that isn't signed with this exact certificate (`SIGNING_CERT`).
  - `Scripts/test-update.sh` signs its update copies like releases. Its installed copies stay ad
    hoc, like every copy made before 1.0.0, and a new check confirms the update arrived signed with
    the certificate: 20 checks now.
- **Texts:** Settings › Game overlay and the README's FPS answer now say Screen Recording is
  allowed once, and updates keep it.
- **Installed here:** 11:08:58, signed with the certificate.

**Checked:**
- **The signature:** codesign's strict check passes.
- **What macOS keeps:** `identifier "com.avaagentone.baro" and certificate leaf = H"ed5d…"` instead
  of one build's code hash.
- **A later build:** a second copy with other contents (another code hash) meets the first one's
  requirement (`codesign --verify -R`), so macOS sees the same app.
- **The updater's own test** (`SecStaticCodeCheckValidity`, the same flags) accepts it.
- **`Scripts/test-update.sh`:** 20 passed. The first run reported a false failure: under
  `pipefail`, `grep -q` ended the pipe early, and codesign's broken pipe failed the check. Fixed
  there and in build.sh and release.sh by reading the whole output first.
- **Gatekeeper on a downloaded copy** (quarantine mark): "rejected", just like an ad-hoc copy, now
  with origin=Baro Code Signing. Friends still choose Open Anyway once. The dialog itself wasn't
  tried.
- **release.sh's check,** run by hand: it would release the signed build and refuses an ad-hoc one.

**Open:**
- He allows Screen Recording once more for this copy. Then the log should say "FPS: counting the
  frames of display …", and a later build should keep it.
- Not committed. The 1.0.0 test release on GitHub is still the ad-hoc build. Replacing it before
  the promotion would mean friends only ever get signed copies, so nobody allows anything twice.

**15:28, first try:** after his "Done", macOS still answered "unknown" for the signed copy, even
after a restart ("FPS: Screen Recording isn't allowed for this copy of Baro"). The permission log
holds only the checks, never the changes (this morning's grant isn't in it either), so it can't show
what the switch did. Most likely Baro's old entry, tied to the ad-hoc build's code hash, is still
there. Next: remove that entry (`tccutil reset ScreenCapture com.avaagentone.baro`, on his OK), so
that Allow… makes a fresh one for the signed copy.

**15:3x, on his "Yes, remove it":** `tccutil reset ScreenCapture com.avaagentone.baro` ("Successfully
reset", once for each of macOS's two permission stores). Baro has no Screen Recording entry now. Next:
he presses Allow… in Settings › Game overlay and switches Baro on, so that macOS stores the signed
copy's requirement.

**17:48, second try:** after his "Done", macOS still answered "unknown", even after a restart.
- Since the reset, no request from Baro had reached macOS. Had Baro asked, macOS would have made an
  entry and answered "denied" or "allowed".
- So the Allow… button wasn't reached. It sits at the very bottom of Settings › Game overlay, below
  the twelve readings.
- **Changed:**
  - Showing the overlay with FPS now asks macOS once a launch, when Screen Recording isn't allowed
    (`CGRequestScreenCaptureAccess`; macOS shows its question only while Baro has never been answered).
  - Every ask is noted in the log ("FPS: the overlay asked macOS…", "FPS: Settings asked macOS…",
    "opened System Settings").
- Installed, signed.

**17:53–17:56, third try: it works.**
- **His side:**
  - 17:53:43: he showed the overlay. Baro asked macOS, and macOS put Baro in the list, switched off
    ("denied").
  - He switched it on and chose Quit & Reopen (17:54:01). macOS answered "allowed" from 17:54:19.
- **Counting:** restarted with the overlay showing, Baro noted "FPS: counting the frames of
  display 2". The counter had never run on this Mac before (no permission).
- **Carry-over, proven:** build 33 (CFBundleVersion 33, other code: code hash `c7aa0a8a…` instead of
  the allowed `38650d72…`), installed and started at 17:55:45.
  - It counted at once, with no question and no "not allowed".
  - It noted "FPS: first count, 59 new frames a second": the display's refresh rate, as something on
    the desktop was moving.
  - That note is new in build 33, to show frames arrive.
- Baro was then restarted normally (17:56:15).

**Open:**
- Not committed or pushed.
- The 1.0.0 test release on GitHub is still the ad-hoc build 32. To replace it with build 33:
  delete that pre-release and its tag (release.sh refuses an existing tag), then
  `./release.sh test 1.0.0` again. Needs his OK.

## 2026-12-11 — Question: why Screen Recording for FPS, how iStat does it, what it costs

**His question:** "why screen recording the FPS? how does istat doing it? does this take CPU usage?"

**Found:**
- **iStat Menus 7.50:** it shows "Frames Per Second" under GPU. It doesn't capture the screen: its
  statistics framework and its admin helper call `CGSGetPerformanceData`, a hidden window-server
  function, so it needs no permission.
- **On macOS 27:** that function answers a plain process, without admin rights or a permission.
  - It returned about 31 a second on the desktop, while Baro's counter read 59.
  - They count differently: the window server's drawn frames versus one screen's changed pictures.
  - It costs 4 µs a call.
- **Baro's counter:** about 1.5% of one core while the overlay shows FPS (Baro +0.55%, macOS's
  capture service replayd +0.9%, 60 s each), nothing when hidden.
- Details in CLAUDE.md, "Hardware facts" › Frame rate.

**Open:**
- Switching Baro's FPS to the window server's figure would drop the permission and nearly all of
  the cost, but it is a hidden function that a macOS update could change.
- Which figure matches a game's real frame rate needs a test with a game, against Apple's Metal HUD.

## 2026-12-11 — FPS from the window server ("iStat's way")

**Request:** "Yes, try it": switch Baro's FPS to iStat's way, then test both against a game.

**Done:**
- **`WindowServerFrames` (new):** the window server's frames a second, through
  `CGSGetPerformanceData` (found with dlsym). It returns four 4-byte floats, the first the rate,
  and nil shows as "–". The overlay's FPS uses it: no permission, 4 µs a reading.
- **The old screen count** (`FrameCounter`, through ScreenCaptureKit) now runs only under the new test
  switch `--test-fps-log`. That switch notes both figures in the log at each refresh ("FPS test:
  window server 31.6, screen count 31.5").
- **Settings › Game overlay:** the Screen Recording row (Allow…) is gone. The FPS section says the
  figure comes from the window server, with no permission needed.
- **Installed:** build 33, signed.

**Checked:** with the overlay showing (18:10:52–18:11:02), the two figures agreed within about one
frame a second. The window server said 31.5–33.5, the screen count 31.5–32.5; its first figure, 44.5,
came from the counting's start.

**Game test, set up at 18:11:**
- Baro runs with `--test-fps-log`.
- Apple's counter and its log are on (`launchctl setenv MTL_HUD_ENABLED 1` and `MTL_HUD_LOG_ENABLED 1`).
  Both were unset before, and are to be unset after.
- Games opened from now on show Apple's counter, and write one "metal-HUD:" line a second listing
  every frame's present interval.

**Not yet:** the README still says FPS needs Screen Recording. It changes after the game test decides.

**18:13–18:17, the game test:**
- **The setup:** he played a full-screen Metal game for about four minutes on display 2 (the 60 Hz
  external), with Baro's overlay and Apple's counter showing.
- **The referee:** Apple's counter logged one "metal-HUD:" line a second. macOS keeps the per-frame
  part of it private in the log, but each line starts with its first frame's number, so frame
  numbers over time give the game's own rate.
- **The result,** over the 2 s before each of Baro's 250 lines:
  - The window server's figure: typical gap 0.4 fps (average 4.3), within 2 fps 73% of the time.
  - The screen count: typical gap 0.5 fps (average 4.3), within 2 fps 74%.
  - The game itself ran 8–60 fps, median 60, and both figures followed it: 60/60/60, 8.0 against
    8.3, 30.0 against 30.7.
- **The larger gaps** came when the game ran slower than the screen (35 against 41.7): both of
  Baro's figures count everything that moves on screen.
- **Not tested:** a game on the 120 Hz built-in display.
- **Afterwards:** Apple's counter and its log were unset again (both had been unset before), and
  Baro was restarted normally.

**Decided by the test:** FPS stays with the window server. The screen count stays only behind
`--test-fps-log`.

**Texts:**
- The README's FPS paragraph now says no permission is needed. Its question "Why does FPS need Screen
  Recording?" became "Where does the FPS come from?".
- CHANGELOG's FPS line (the release notes) and Settings' FPS caption say the same.
- Installed at 18:19.

**Open:** not committed. The 1.0.0 test release on GitHub is still the ad-hoc build 32, with the
screen count.

## 2026-12-11 — The old FPS way removed

**Request:** "remove the old way of doing FPS and commit after that".

**Removed:**
- `FrameCounter.swift`: the ScreenCaptureKit screen count, its Screen Recording asks, and its notes.
- The test switch `--test-fps-log`, and the overlay's code that ran the count.
- Baro no longer uses ScreenCaptureKit (`otool -L`: no link).

**Added:** `--selftest` prints the FPS ("FPS 59.6 frames a second (window server)").

**Checked:** the build is clean and installed (18:24, build 33, signed). The self-test read 59.6.

**Kept:** Baro's own certificate. FPS no longer needs a permission, but a stable signature keeps any
future one across updates.

## 2026-12-11 — 1.0.0 test release redone with build 33

**Request:** "Yes, push and redo".

**Done:**
- **Update test:** `Scripts/test-update.sh` on build 33 passed all 20 checks.
- **Pushed:** `b3d5c12` (GitHub main = local).
- **Old test release deleted:** the first v1.0.0 (ad hoc, build 32, with the screen-capture FPS)
  went, with its tag, on GitHub (`gh release delete --cleanup-tag`) and here (`git tag -d`). Before
  that, it was checked to be a test release: copies were offered 0.11.0, so nobody had it but this
  Mac.
- **New test release:** `./release.sh test 1.0.0` published v1.0.0 again as a pre-release, its tag at
  `b3d5c12`, passing the new check for Baro's certificate. GitHub's newest is still 0.11.0.

**Checked, on a fresh download:**
- The zip's SHA-256 (`70cee120…`) is the one `latest.json` names, with the three CHANGELOG lines.
- Inside: 1.0.0, build 33, signed by Baro Code Signing, codesign's strict check passes, no
  ScreenCaptureKit.
- Its code hash (`d7db2798…`) equals the one built here from the same commit.

**This Mac updated itself from it:**
- The installed Baro, pretending to be 0.0.1, took it in about 6 s.
- It reopened at 18:28:06 without the test switches, and the app in /Applications was replaced.
- The updater noted "the update to 1.0.0: swapped in the new copy".
- `--check-update`: "No newer version (this copy is 1.0.0)".

**Open:**
- Promoting it (`./release.sh promote 1.0.0`), on his word.
- These notes aren't committed.

## 2026-12-11 — 1.0.0 released to everyone

**Request:** "Yes, release it".

**Done:** `./release.sh promote 1.0.0`. GitHub's newest release is v1.0.0 (not a test release), build
33, signed with Baro's certificate. 0.12.0 was never promoted: 1.0.0, which includes its Devices
row, replaced it.

**Checked:**
- The feed every copy reads (`releases/latest/download/latest.json`) is byte for byte the one signed
  here.
- The README's download button (`releases/latest`) lands on the v1.0.0 page, and the disk image there
  (803,101 bytes) is byte for byte the one built here.
- A copy pretending to be 0.11.0 is offered it: "Newer version 1.0.0 (this copy is 0.11.0)".
- Friends' 0.11.0 copies are ad hoc, and this is the first update signed with the certificate.
  `Scripts/test-update.sh` checks exactly that move, and it passed (20 checks).
- Copies look 60 s after launch and every 6 hours.

**Open:** these notes aren't committed.

## 2026-12-16 — AirPods: left, right and case; a wider Devices panel

**Request:** his picture of the Devices panel showed three rows under one name: "it showing 3 device
with the same name, i think this for the case and each ear pod?" Then: "label them left, right and
case, and also make the panel wider, some of the texts are cuts".

**Found:** with one earbud out of the case, macOS's accessory list gives each part on its own, all
under the pair's one name and one `Group Identifier`:
- `Part Identifier` "Left": 80%, charging, in the case.
- `Part Identifier` "Right": 63%, out of the case.
- `Part Identifier` "Case": 27%, charging, warning at 25%.

On 2026-12-10, with both earbuds together, it gave one entry for both.

**Done:**
- **Each part is labelled.** The state line names the earbud ("Charging · Left earbud", "Bluetooth ·
  Right earbud"); the case stays "Case". The menu row says "lowest: right earbud".
- **Symbols:** one earbud each (`airpodpro.left` / `.right`, else `airpod.left` / `.right`).
- **Order:** a pair is listed left, right, then case, as Apple's Batteries widget does.
- **Width:** the Devices panel fits its longest name (beside "100%") or state: 240 points at least,
  360 at most; a longer name still ends in "…". It is set each time the menu opens.
- **Checks:** `--selftest` prints the part ("Left earbud 80% charging"), and `--render` draws a second
  sample, `devices-panel-pair`: a pair apart under a long made-up name.

**Checked:**
- Self-test with his AirPods: "Left earbud 80% charging (Bluetooth); Right earbud 62% (Bluetooth);
  Case 41% charging (Bluetooth)".
- The pair sample, light and dark: 270 points wide, the long case name whole beside "27%", labels and
  symbols as above.
- The README's sample panel (mouse, keyboard, controller) stays 240 points, so its pictures don't
  change.
- Installed at 08:24.

**Open:**
- Not committed.
- The wider panel is still to be seen in the real menu.

## 2026-12-16 — 1.0.1 prepared

**Request:** "Release 1.0.1".

**Done:**
- Version 1.0.1, build 34.
- CHANGELOG `## 1.0.1`, two lines: AirPods' parts labelled, and the wider Devices panel.
- The README's devices answer now says how AirPods show: one row while both earbuds are together;
  with one out of the case, the left earbud, the right earbud and the case.
- `./build.sh` and `Scripts/test-update.sh`: 20 passed.

**Next:** commit and push, the test release, this Mac updating from it, then the promotion on his
word.

**Then:**
- **Committed and pushed:** `f9b27b5` (the Devices change) and `5402dd6` (1.0.1).
- **Test release:** `./release.sh test 1.0.1` published v1.0.1 as a pre-release, its tag at
  `5402dd6`. GitHub's newest is still 1.0.0.
- **On a fresh download:** the zip's SHA-256 (`fefa7148…`) is the one `latest.json` names, with the two
  CHANGELOG lines. Inside: 1.0.1, build 34, signed by Baro Code Signing, codesign's strict check
  passes.
- **This Mac updated itself from it** (pretending to be 0.0.1): it reopened at 08:28:27 as 1.0.1, with
  the release's code hash (`011b4367…`), and the updater noted "the update to 1.0.1: swapped in the
  new copy".
- **Open:** the promotion, on his word. These notes aren't committed.

## 2026-12-16 — 1.0.1 released to everyone

**Request:** "Yes, release it".

**Done:** `./release.sh promote 1.0.1`. GitHub's newest release is v1.0.1, not a test release.

**Checked:**
- The feed every copy reads is byte for byte the `latest.json` signed here.
- The README's download button lands on the v1.0.1 page, and its disk image (808,639 bytes) is byte
  for byte the one built here.
- A copy pretending to be 1.0.0 is offered it: "Newer version 1.0.1 (this copy is 1.0.0)".

**Open:** these notes aren't committed.
