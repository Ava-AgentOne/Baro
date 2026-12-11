# Baro — design pictures

The app was called Barometer until 2026-12-05, so the canvas and the older pictures
still show that name.

**Phase 1 canvas (2026-12-04):** https://claude.ai/artifact/LP7i8uw2zkidEbVMuvN41T
(private until you share it)

What's on it:

- **Menu bar icon:** five styles, moving with sample numbers. Each is shown on a light
  and a dark menu bar, in colour and plain, plus a row at real size.
  - A · Four bars: one bar each for CPU, RAM, SSD and GPU
  - B · Moving graph: CPU over the last 16 seconds
  - C · With letters: the four bars with C, R, S and G underneath
  - D · Cores, heat: one bar per CPU core; colour = how hot each group of cores is
  - E · Cores, level: one bar per CPU core; colour climbs with the bar
- **Menu and RAM panel**, in dark and light: the menu that opens on a click, with the
  RAM row hovered and its panel open beside it.

**Colours:** blue is always the main number, orange the second, aqua the third, and grey
is empty space. In colour mode the icon's bars turn amber at 70% and red at 90%. The
colours were checked to stay easy to tell apart, colour-blind readers included, on both
light and dark menus.

**Stand-ins in the pictures:** the letter squares in "Busiest apps" stand for the real
app icons, which the app will show. The numbers come from the iStat screenshots.

**Approved (2026-12-04):** the menu and RAM panel as a start, in dark and light. Icon
styles: B (moving graph, the default) and D (one bar per core, heat colours), chosen
over A, C and E. The plain black/white bars stay as a setting.

**Sources:** `phase1-canvas/` holds the approved canvas files. They only display inside
the canvas, so open the link above to see them.

The approved pictures and decisions get recorded here and in `../DEV-LOG.md`.

**Changed 2026-12-05:** the RAM panel is thinner (240 points instead of 320) and has no
pressure dial; pictures `ram-panel-thin-light.png` and `ram-panel-thin-dark.png`. The
canvas still shows the earlier two-dial version.

**Changed 2026-12-05 (later):** each section of the RAM panel sits on its own subtle raised
card; pictures `ram-panel-cards-light.png` and `ram-panel-cards-dark.png`.

**Changed 2026-12-05 (later still):** the cards are 92% solid instead of nearly clear (dark)
or partly clear (light); pictures over a colourful wallpaper show the difference:
`ram-panel-cards-light-over-wallpaper.png`, `ram-panel-cards-dark-over-wallpaper.png`.

**Built 2026-12-05:** the CPU, SSD and GPU panels went straight into the app in the RAM
panel's thin card style (at his request to see them live), not as drawn on the canvas.
Pictures: `cpu-panel-*`, `ssd-panel-*`, `gpu-panel-*-over-wallpaper.png` (light and dark).

**Changed 2026-12-05 (v0.3.1):** every panel has its own almost-solid background around the
cards (light grey / near-black), because the light menu glass showed the wallpaper. Current
pictures: `ram-`, `cpu-`, `ssd-`, `gpu-panel-*-over-wallpaper.png`.

**Changed 2026-12-05 (v0.3.2):** the main menu sits on the same solid background as the
panels: `menu-light-over-wallpaper.png`, `menu-dark-over-wallpaper.png`.

**App icon (2026-12-05):** three options were drawn (`app-icon/options.png`): A · Dial, B ·
Bars and C · Barometer. **A · Dial was picked**, then its background was changed from deep
blue-black to dark grey on request (`app-icon/dial-black-vs-grey.png`), then made lighter twice
(`app-icon/dial-grey-vs-lighter.png`, then `app-icon/dial-lighter-still.png`). The final picture,
approved 2026-12-05, is `app-icon/icon-A-dial.png`, drawn by `app-icon/draw_icons.swift`.

**Renamed 2026-12-05 (v0.7.0):** the menu and Settings pictures now read "Baro":
`menu-*-over-wallpaper.png`, `settings-light.png`, `settings-dark.png`.

**Changed 2026-12-05 (v0.7.1):** each menu row starts with its category's icon in a column
on the left (chip, memory stick, drive, cube), built straight into the app at his request.
The icons were grey at first; he chose blue, the bars' blue (build 15). Current pictures:
`menu-light-over-wallpaper.png`, `menu-dark-over-wallpaper.png`.

**GPU icon options (2026-12-05):** he asked to change the GPU row's cube and to see examples.
`gpu-icon/options-dark.png` and `gpu-icon/options-light.png` show twelve, each as the real GPU
row: A today's cube; B, C and D drawn for Baro (two graphics cards and a chip made of cores,
since Apple has no graphics-card symbol); E to L Apple's own icons. Drawn by
`gpu-icon/draw_gpu_options.swift`. He picked **B, the graphics card with two fans**; it is in
the app since build 16 (`DrawnIcon.graphicsCard`), and the menu pictures show it.

**Checked live 2026-12-05 (v0.7.2, after the audit):** `live-0.7.2-dark-menu-cpu-panel.jpg`
(Baro set to Dark on a light Mac) and `live-0.7.2-light-menu-ram-panel.jpg` (set to Light):
the appearance setting now reaches the menu and the side panels. (These two stay on this Mac.)

**Sample apps (2026-12-05, v0.7.3):** the panel pictures now list Apple's own apps with made-up
figures instead of the owner's. Pictures that show his own apps (the `live-*` and
`phase3-ram-panel` screenshots, the early `ram-panel-cards-*` and `ram-panel-thin-*` drawings)
stay on this Mac: `.gitignore` keeps them out of the public repository.

**Core bars colours (2026-12-05):** `core-bars-colours/options.png` (drawn by
`draw_core_bar_options.swift`): A today (CPU temperature, orange from 60°C), B temperature with
limits for Apple chips (orange from 80°C, red from 95°C), C each bar by its own core's work.
He picked **C, each core's work**: built in 0.7.4 (`built-icon-cores-*.png`).

**Update screens (2026-12-05, Phase 5, waiting for his pick):** `updates/update-screens-dark.png`
and `updates/update-screens-light.png`, drawn by `updates/draw_update_screens.swift` together with
Baro's own code. They show 1 the line in the menu while a new version waits; 2 the update
window (ready, installing, and if it can't update itself); 3 Settings with a Software update
section ("Updates" becomes "Refresh"). The choice: A, the window also opens by itself once for
each new version, or B, only the line in the menu.

**Update screens, picked and built (2026-12-05, 0.8.0):** he picked **A**: the window also opens
by itself, once for each new version. Built as drawn; the real app's pictures are
`updates/built-menu-update-*.png` (the menu line), `updates/built-update-{ready,downloading,problem}-*.png`
(the window; the real buttons show grey because the pictures are drawn in an inactive window),
and `settings-*.png` (the Software update section, and "Refresh").

**Network (2026-12-07):** `network/network-dark.png` and
`network/network-light.png`, drawn by `network/draw_network_screens.swift` together with Baro's own
code. They show 1 a fifth row, Network, and its side panel (download and upload now and over 2
minutes, the connection, the busiest apps); 2 the choice for the menu bar: A nothing new, B the
two speeds beside the CPU bars, or C a small graph; 3 the Connection card on Ethernet, as on a Mac
Studio. The readings, apps and addresses are made up.

**Network, picked and built (2026-12-07, 0.9.0):** he picked **B**, the speeds beside the CPU
bars, and asked for each number in its arrow's colour (orange up, blue down); the pictures were
redrawn that way. The row and panel were approved as drawn and built as drawn; in Settings the
speeds are one switch (Settings › Menu bar › Network speeds).

**Network speeds on a pill (2026-12-07):** on his external display's light menu bar the coloured
numbers were barely visible, so he asked for a dark see-through background. They now sit on a
dark pill, in brighter orange and blue, drawn into the CPU icon's own item, right of the bars:
`network/built-speeds-pill.png` shows it on a light, a beige and a dark menu bar (made-up numbers).

**Frames and the reading under the pointer (2026-12-07):** two changes he asked for, built straight
in (small look changes, as he prefers). Every part of the menu bar icon sits in a thin frame: first
white; he found it too bright and its corners jagged, and asked for iStat Menus' look, so it is now
a see-through grey line with small corners. `network/built-frames.png` shows the CPU bars and the
speeds on a light, a brown and a dark menu bar. And every panel's graph now shows the reading under the pointer and its time:
`hover-light.png` and `hover-dark.png` show the five panels with the pointer resting on each graph
(sample apps and made-up history).

**Graph ranges, RAM use and Battery (2026-12-07):** `battery/battery-dark.png`
and `battery/battery-light.png`, drawn by `battery/draw_battery_screens.swift` with Baro's own code.
1 Every graph except the SSD's gets a switch (5m, 1h, 12h, 1d); one choice serves all of them, and a
day of readings is kept and saved, with gaps where the Mac slept. The RAM graph shows memory used,
and pressure moves into the card above it. 2 Battery (MacBooks only): a sixth row and its panel,
with the charge, time left, temperature, the charge over time, power, health and the apps using the
most energy. The readings and apps are made up.

**Approved and built (2026-12-07, 0.10.0):** "nice i like what you have done", with one change: the
battery's icon and bar take each state's colour, green on the charger, blue on battery and red only
from 20% down (the picture was redrawn that way). Built as drawn, except that the real panel's
graphs show a gap where the Mac slept without the word "asleep".

**Temperature graphs (2026-12-08):** `temperature/temperature-light.png` and
`temperature/temperature-dark.png`, drawn by `temperature/draw_temperature_screens.swift` with
Baro's own code. 1 (proposed) A temperature graph under the use graph in the CPU and GPU panels, in
the same card with one switch: the CPU with one line per core group (Super, Performance), the GPU
with one line, on a fixed 30–110° scale with a dashed line at 80°. 2 The same graph on a card of
its own. RAM gets none: no memory temperature can be read. The readings and apps are made up.

**Approved and built (2026-12-08, 0.11.0):** "Build option 1". Built as drawn, except that the
pointer's label sits above the temperature graph: below it, the label hung out of the card.

**Fans (2026-12-08):** `fans/fans-light.png` and `fans/fans-dark.png`, drawn by
`fans/draw_fans_screens.swift` with Baro's own code: a Fans row (the fans' average speed in rpm,
or "Off" while they rest), its panel (the speed now, each fan against its own top speed, the speed
over the chosen time, the CPU and GPU temperatures), and the row at rest, at work and working hard.
The graph shows the two fans' average, since their own lines lay on top of each other. The
readings are made up, in the range this MacBook's fans report.

**Approved and built (2026-12-08, 0.11.0):** "looks great, move it above the battery in the main
panel". The picture was redrawn with Fans above Battery, and built as drawn.

**Other devices' batteries (2026-12-10):** `devices/devices-light.png` and `devices/devices-dark.png`,
drawn by `devices/draw_device_screens.swift` with Baro's own code. 1 (proposed) One "Devices" row
under Battery showing the lowest charge and whose it is, with a panel listing each device (its
charge and what it is doing) and all of them over the chosen time. 2 A row for each device under
Battery. Both in the battery's colours: green while charging, red from 20% down. The devices and
their charge are made up.

**Approved and built (2026-12-10, 0.12.0):** "Build option 1". Built as drawn, except that the
pointer's label on the Charge graph sat above it and wrapped onto a second line, since three devices'
readings didn't fit the panel's width on one. **2026-12-11:** "remove the graph from the device
batteries panel": the panel is now the list of devices alone.

**Game overlay (2026-12-11, for 1.0):** `overlay/overlay-layouts.png` (three layouts over a made-up
game: A strip, B list, C graphs) and `overlay/overlay-settings-light.png` / `-dark.png` (the Settings
section and the menu line), drawn by `overlay/draw_overlay_screens.swift` with Baro's own code. The
readings and the game scene are made up.

**Approved and built (2026-12-11, 1.0.0):** "haha i love all of them A, B, C": all three layouts are
choices in Settings, the list first. Built as drawn, except that the readings are reordered with
up and down arrows on each line, a more reliable way than dragging inside Settings.
