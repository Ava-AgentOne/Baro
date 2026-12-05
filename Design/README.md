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
