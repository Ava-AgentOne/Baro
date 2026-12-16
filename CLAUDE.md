# Baro — rules for Claude sessions

**What this is:** a native macOS menu bar app. The menu bar icon shows live activity as
bars (style B: a moving CPU graph; style D: one heat-coloured bar per core); a click opens a menu with one row per reading; hovering a row opens a side
panel. Started 2026-12-04 as "Barometer"; renamed **Baro** on 2026-12-05 (the owner wanted a short
name). **Status: Phase 5 done. v0.8.1 is released to everyone and installed here (0.8.0 and 0.8.1
both promoted 2026-12-06, without a paid Apple account: his choice): the updater (a line in the
menu, the update window that opens by itself once per version: his choice A; Settings › Software
update), on top of Phase 4 (Settings, start at login, the name Baro, the app icon, row icons, the
full audit's fixes). Public on GitHub since 2026-12-05: https://github.com/Ava-AgentOne/Baro
(`main`, remote `origin`). The first release key (2026-12-05) ended up in a chat log on
2026-12-06, so it was replaced the same day on his OK: the new key is in this Mac's Keychain (the
old one deleted the same day with `forget-previous-key`, on his OK), and 0.8.1 carries it, signed
with the old key so 0.8.0 copies install it (DEV-LOG, last entry). Before each promotion the TEST
release updated this Mac from GitHub into /Applications (about 2 s, same code hash as GitHub's
zip); 0.8.1 moved it to the new key. Next: whatever he asks (DEV-LOG roadmap); he backs up the
new key himself. 0.9.0 (2026-12-07) adds the Network reading (pictures approved: speeds in the
menu bar, his pick B) and readings on hover in every panel graph: RELEASED to everyone the same
day (test release first, which updated this Mac; then promoted on his word). 0.10.0 (2026-12-07,
RELEASED to everyone the same day after its test release updated this Mac): the Battery reading, a 5m/1h/12h/1d switch
on every graph but the SSD's with a day of readings saved, and the RAM graph showing memory used. 0.11.0 (2026-12-08, RELEASED to everyone the same day after its test release updated this Mac): a temperature graph under the use graph in the CPU and GPU panels (his pick, option 1 in `Design/temperature/`; RAM has no sensor), the CPU temperature counting the Performance cores too, a Fans row above Battery (pictures `Design/fans/`, approved with that change), and network speeds in Kbit/s and Mbit/s with a choice in Settings to go back to KB/s and MB/s. The Neural Engine is dropped ("no need for the NPU"). 1.0.0 (2026-12-11; committed and pushed, README too; TEST release published, which updated this Mac; not promoted yet; later that day Baro signed with its own certificate, and FPS from the window server with no permission (build 33, b3d5c12, pushed); the TEST release was redone with build 33 (the first one, ad hoc, deleted with its tag), and it updated this Mac; RELEASED to everyone the same day, on his word: the first release signed with Baro's certificate): the game overlay (all three layouts, his pick; `Design/overlay/`) on top of 0.12.0's Devices row. 1.0.1 (2026-12-16, on his "Release 1.0.1"; committed and pushed; TEST release published, which updated this Mac; RELEASED to everyone the same day, on his word): AirPods apart shown as left earbud, right earbud and case, and a Devices panel that widens to fit its names. 0.12.0 (2026-12-10; committed and pushed 2026-12-11, README too; TEST release published, which updated this Mac; never promoted: 1.0.0, which includes it, was released instead): a Devices row under Battery with the batteries of other devices (mouse, keyboard, headphones, game controller), his pick 1 in `Design/devices/`.** Roadmap and history: `DEV-LOG.md`. `README.md` is the public page for people who use Baro
(plain language, no phases; its pictures come from `Scripts/readme-pictures.swift`, into `docs/`).

**Target Macs:** the current MacBook Pro (Apple M5 Pro, Mac17,8, 6 Super + 12
Performance cores, 20-core GPU, 48 GB, macOS 27.0.1) and a planned Mac Studio (M5 Max).
The same build must run on both without code changes.

## Working rules

1. **Pictures first.** Every new screen, panel or icon style is shown as a mockup and
   approved before it is built. Approved mockups go in `Design/` (Phase 1 sources:
   `Design/phase1-canvas/`); the canvas link and the decisions are in `Design/README.md`.
2. **Log each phase in `DEV-LOG.md` as it lands** (what was done, how it was checked,
   what is still open) and keep the capability inventory below current. The owner
   reads this folder, not git.
3. **Plain language** in README, DEV-LOG summaries and chat: describe what appears on
   screen, not the code.
4. **Keep the folder publishable.** No personal names, email addresses or home-network
   addresses in code, comments, commit messages or the built app. The repo-local git
   identity is the GitHub noreply address (set 2026-12-05): check `git config
   user.email` before every commit. Commit only when the owner asks.
5. **Build without Xcode** (Command Line Tools only):
   - `./build.sh` builds `build/Baro.app` (signed with Baro's own certificate, "Baro Code
     Signing", when this Mac's Keychain has it, else ad hoc with a note; `strip -S -x` leaves out
     the debug map, which held the build folder's full path and so the account name: rule 4)
   - `Scripts/make-signing-cert.sh` made that certificate (2026-12-11, once per Mac; see the
     release plan). Use Apple's `/usr/bin/openssl`: Homebrew's OpenSSL 3 comes first in PATH here,
     and the Keychain rejects its .p12 files.
   - `./build.sh --install` also replaces `/Applications/Baro.app` and starts it.
     The owner launches it from /Applications, so install after every change he should see.
   - `./build.sh --selftest` prints what the Mac reports plus three readings; compare
     them with `vm_stat`, `sysctl`, `df` and `ioreg` after touching a reader.
   - `Scripts/test-update.sh` (after `./build.sh`) tests the updater offline: throwaway copies
     under the bundle id `com.avaagentone.baro.updatetest` and throwaway keys, 20 checks
     (a good update, which also moves an ad-hoc copy to one signed with the certificate, five
     refused ones, version order, the window opening by itself once, and a move to a new release
     key). The installed copies are ad hoc, the updates signed as releases are.
     Run it after touching `Update/` and before every release. In Claude's shell run it with
     `TMPDIR=<scratchpad>`: elsewhere the sandbox adds warnings to the copies' output.
   - System log: in Claude's shell `log` is zsh's own builtin and prints nothing useful; use
     `/usr/bin/log show --last 10m --predicate 'subsystem == "com.avaagentone.baro"'`.
   - README pictures (after `./build.sh`): `build/Baro.app/Contents/MacOS/Baro --render <folder>`,
     then `swift Scripts/readme-pictures.swift <folder> docs`. They show sample apps and sample
     history, never this Mac's apps; the Settings picture shows this Mac's own settings. Look at
     each picture before committing it (rule 4).
   - Version: `CFBundleShortVersionString` / `CFBundleVersion` in `Resources/Info.plist`.
   - App icon: `swift Design/app-icon/draw_icons.swift <folder>` draws `icon-A.png`; copy it
     to `Design/app-icon/icon-A-dial.png`, make the ten sizes with `sips -s format png -z N N`
     (16, 32, 128, 256, 512 and each @2x, named `icon_16x16.png`, `icon_16x16@2x.png`, …) in
     an `AppIcon.iconset` folder, then `iconutil -c icns AppIcon.iconset -o
     Resources/AppIcon.icns`. `build.sh` copies it into the app; `--install` touches and
     re-registers the installed app (`lsregister -f`) so Finder shows a new icon at once.
6. **Checking it on screen.** The computer-use tools can't list menu-bar-only apps, and
   the status item is not a window to the background tools. To test: quit it, start
   `open /Applications/Baro.app --args --dock` (adds a Dock icon), grant
   `com.avaagentone.baro`, ask for full-screen control (clicks and hover need the real
   pointer; screenshots show only granted apps), then `pkill -x Baro; open
   /Applications/Baro.app` to return to normal. On macOS 27 the menu bar icons are drawn
   by MenuBarAgent: the window list (`CGWindowListCopyWindowInfo`) and the background
   tools don't see Baro's icon, and Accessibility isn't granted, so even "is the icon
   there?" needs one full-screen screenshot. Each full-screen check needs the
   owner to approve a prompt, and the app keeps running meanwhile (histories fill up).
   **2026-12-07:** his Mac has two displays (switch with `switch_display`). Baro shows on the
   external HP P224's menu bar; the built-in one is full (camera notch), and Baro's icon is
   hidden there. Clicks in the menu bar opened no menu that day, not even the Apple menu, and
   neither did opening the menu in code (`performClick`, `popUp`, tried and taken out again); a
   macOS Screenshot overlay covered the built-in display at the time. So the menu and panels were
   checked with `--render` only.
   Check drawing first without the screen: `build/Baro.app/Contents/MacOS/Baro
   --render <folder>` writes the RAM panel and both icon styles, light and dark, as PNGs.

## Structure (built 2026-12-05)

```
Baro/
  LICENSE                MIT, holder "Ava-AgentOne" (as ollama-intel; no personal name)
  Package.swift          SwiftPM, macOS 14+, Swift 5 language mode (see below)
  build.sh               build / --install / --selftest
  release.sh             test / promote / notes: publishes a version on Baro's GitHub page
  CHANGELOG.md           what's new per version; release.sh takes its "- " lines as the notes
  Scripts/               release-tool.swift (release key and its replacement, signatures,
                         latest.json), test-update.sh, readme-pictures.swift (the README's pictures),
                         make-signing-cert.sh (Baro's signing certificate, once per Mac)
  docs/                  the README's pictures, light and dark (from --render: sample apps and history)
  .gitattributes         Design/ counts as documentation (keeps the mockups out of GitHub's language bar)
  Resources/Info.plist   bundle id com.avaagentone.baro (PenPilot's naming), LSUIElement,
                         BaroUpdatePublicKey (the release key's public half, once made)
  Resources/AppIcon.icns the app icon, made from Design/app-icon/icon-A-dial.png
  Sources/Baro/
    App/        main.swift, AppDelegate, StatusItemController (icon), MenuController, SelfTest,
                Settings (+ LoginItem), SettingsWindow (SwiftUI)
    Core/       TelemetryModule (+ RowSummary, SampleLevel), ModuleRegistry, Sampler,
                History (readings with their times), GraphSeries (+ GraphRange, GraphClock,
                HistoryStore: a day of readings per graph, saved to graphs.json), HardwareProfile
    Hardware/   Sysctl, HostCPU (per-core ticks), HostMemory (VM stats, pressure, swap),
                DiskSpace, DiskActivity (+ SystemLoad), GPUStats, SMC + Temperatures, CoreLayout,
                CPUFrequency (IOReport + pmgr speed-step tables), SSDHealth (NVMe SMART log),
                ProcessList (+ AppIcons; CPU, memory and per-app disk use), NetworkInterfaces
                (byte counters, the connection in use, Wi-Fi details), NetworkDetails (each app's
                network use via `nettop`, and the Wi-Fi, off the main thread), BatterySensor
                (AppleSmartBattery), EnergyList (each app's energy, `ri_energy_nj`), FanSensor
                (the fans' speeds and ranges from the SMC), DeviceBatteries (other devices'
                batteries: macOS's accessory list, game controllers)
    Modules/    CPU/, Memory/, Storage/, GPU/, Network/, Fans/, Battery/, Devices/: one module and its panel view each
    Overlay/    the game overlay (1.0): OverlaySettings (+ AppleFPSCounter), HotKey (Carbon), OverlayReadings,
                OverlayView (strip, list, graphs), OverlayController (the panel), OverlaySettingsView,
                WindowServerFrames (FPS from the window server)
    Update/     UpdateFeed (latest.json, version order), Updater (check, download, verify,
                swap), UpdateWindow (the window, SwiftUI)
    UI/         Format, Palette (validated colours), IconRenderer (styles B and D, network speeds),
                MenuRowView (+ MenuHeaderView), RowIcons (+ DrawnIcon), PanelDrawing (cards, dials, charts, bars, rows),
                CardPanelView (the shared 240-pt panel frame), UpdateBannerView (the menu's update line)
  Design/       approved mockups
```

- **One module per reading.** `TelemetryModule`: `id`, `title`, `rowIcon` (the row's icon: an SF Symbol, or a `DrawnIcon` Baro draws when Apple has none), `isAvailable` (false
  hides the row, e.g. Battery on a Mac Studio), `menuInterval`, `sample(_ level:)` with
  `.icon` / `.menu` / `.panel`, `isShown` (false hides the row until the menu next opens: Devices
  with none connected), and `row: RowSummary` (value, detail, bar fraction, alert
  level for the bar colour), `backgroundInterval` (light reads while the menu is closed:
  RAM pressure every 15 s) and `makePanelView()` (its side panel; nil shows a placeholder).
  Adding a reading = one new
  folder + one line in `ModuleRegistry`. No module knows about another.
- **Sampler:** one `Timer` in `.common` run-loop mode (otherwise it freezes while the menu
  is open) that sleeps until the next reading is due (its fire date is moved after each
  tick; every second while the menu is open). Menu closed: only the icon's modules (the CPU, for both styles;
  the network too while its speeds are in the menu bar) plus background reads. An icon module is read at
  the refresh speed, but never less often than its own background interval. Menu opens: every module is read at once, then each at its own
  interval (SSD every 15 s). The module whose panel is open is read at `.panel` level
  (RAM: the app list via `ps` about every 3 s, off the main thread).
- **HardwareProfile is read at launch, never hard-coded:** product name from
  IODeviceTree `/product` `product-name` ("MacBook Pro (16-inch, M5 Pro)"), `hw.model`,
  `machdep.cpu.brand_string`, core groups from `hw.nperflevels` + `hw.perflevelN.name /
  .logicalcpu`, `hw.memsize`, `gpu-core-count` from the accelerator. Screen labels come
  from these names.
- **Per-chip knowledge lives in one table** (temperature-sensor key → meaning, Phase 3).
  An unknown chip still shows every reading; only the sensor labels fall back to generic.
- **Menu:** AppKit `NSStatusItem` + `NSMenu`. Rows are custom `NSView`s drawn by hand
  (not SwiftUI) so they redraw reliably during menu tracking. They draw their own
  highlight from `enclosingMenuItem.isHighlighted`, and the menu delegate repaints them
  in `menu(_:willHighlight:)`. **Verified 2026-12-05: a custom-view row does open its
  submenu on hover**, so the Phase 3 panels can be submenus. macOS picks the side the
  panel opens on (right when there's room). Panels are AppKit-drawn too (`PanelDrawing`);
  the panel's menu item is disabled so nothing inside it highlights.
- **Swift 5 language mode on purpose:** Swift 6 mode rejects imported C globals such as
  `mach_task_self_`, which `HostCPU` needs.
- **RAM row colour follows memory pressure, not use**; macOS fills spare memory on purpose.
- **Disk:** "/" on APFS reports the whole container; used = total − (free + purgeable),
  where purgeable = important-usage capacity − free. Read/write speed is counted per storage
  driver (registry ID) between two reads, so a disk added or ejected never shows as a burst,
  and only for the built-in SSD (Internal + Solid State: not the SD slot, USB drives or disk images).
- **Light on the Mac:** only cheap readings while the menu is closed; process lists and
  full sensor sweeps only while a panel is open. v0.1.0 measured 0.81% of one core with the
  menu closed (DEV-LOG, Phase 2); v0.7.2 measured 0.57% settled (core bars, 2-s updates), v0.7.3 0.49% (wakes only when due),
  40 MB, leaks not growing (2026-12-05; the first two minutes after launch run higher); v0.8.0
  with the updater the same 0.49%, 17 MB footprint before the menu was first opened; v0.8.1
  (2026-12-07, 3 min beside iStat Menus 7.50) 0.57%, 1.5 mW, 44 MB, against iStat's 1.65%,
  7.1 mW, about 200 MB while it showed only network speed and battery (DEV-LOG); v0.9.0 with the
  Network reading 0.57% and 1.4 mW with its speeds off (no change), 0.88% and 2.7 mW with them in
  the menu bar as a second item, 0.78% once drawn into the CPU icon's own item with the frames
  (2026-12-07, 3 min, the menu closed throughout), 19 MB before the menu was first opened. v0.11.0
  (2026-12-08: temperature graphs, Fans, both read every 4 s with the menu closed) 0.68–0.74% with the
  speeds in the menu bar, against 0.76% for 0.10.0; a run with the menu in use measured 2.5%. Footprint
  59 MB after the menu had been opened (`footprint <pid>`; `ps`'s 128 MB counts shared libraries).
  Re-measure after adding any reader. Measure with `ps -o
  time=` over 60–90 s, not `%cpu`.

## Hardware facts proven on this Mac

From `../Mac Status/CLAUDE.md` (the owner's Python browser dashboard, 2026-11-10), plus
Baro's own checks (2026-12-05). Re-check each on the Mac Studio.

- `kern.memorystatus_level` is the share of memory still available; pressure = 100 −
  it (matched macOS: 18%). `kern.memorystatus_vm_pressure_level`: 1 normal, 2 warning,
  4 critical.
- GPU: the accelerator's `PerformanceStatistics` has "Device Utilization %" and "In use
  system memory"; `gpu-core-count` = 20. "Device Utilization %" sometimes reads 0 once
  in the middle of steady work: hold one 0, believe two in a row.
- Core layout (device tree `IODeviceTree:/cpus`, `cluster-type`): cores 0–11 are type M
  (two clusters: the 12 "Performance" cores), 12–17 type P (the 6 "Super" cores). Types
  are matched to the sysctl groups fastest-first (P, M, E) and checked by core count.
- SMC (2026-12-05): 23 CPU (`Tp`), 42 GPU (`Tg`), 3 SSD (`TH`) and 3 battery (`TB`)
  sensors. Finding them walks every key in 0.04 s; one read costs about 0.2 ms, so after
  one full pass reads rotate batches of 8 (a full pass again after a 15-s pause; values
  older than 60 s are dropped). The list is cached per model in UserDefaults
  (`temperatureKeys.v1.<model>`).
- `ps` + grouping: about 150–180 ms the first time (every process identified), then
  30–40 ms with the per-process cache. Helpers join their app through
  `responsibility_get_pid_responsible_for_pid` (dlsym), the link Activity Monitor uses.
- IOReport energy counters on M5 jump only every ~2.04 s: compute watts per jump, never
  energy / dt over a 1 s window (that alternates between 0 and double).
- A normal app can't read root-owned processes (WindowServer) through libproc; `/bin/ps`
  can. Mac Status runs `ps` every 3 s (20–40 ms each run).
- SMC temperature keys on M5 Pro: `Tp*` CPU (the Super cores), `Tm*` CPU (the Performance
  cores, found 2026-12-08), `Tg*` GPU, `TH0*` SSD, `TB0T`–`TB2T` battery, `TW0P` Wi-Fi. M5 has no
  `Te*` keys. Intel key names mean something else.
- Other devices' batteries (2026-12-10): the public `IOPSCopyPowerSourcesList(IOPSCopyPowerSourcesInfo())`
  lists only the Mac's own battery. `pmset -g accps` shows the accessories too, through
  `IOPSCopyPowerSourcesByType` (not in the SDK's headers; dlsym): asked for type 4 it gave a Bluetooth LE
  mouse and keyboard as `Type` "Accessory Source" with `Name`, `Current Capacity`/`Max Capacity`, `Low
  Warn Level` 20, `Power Source State` ("Battery Power"), `Transport Type` "Bluetooth LE", vendor and
  product IDs, and `Accessory Category`, which said "Mouse" for the keyboard too. Their HID usages
  (keyboard, mouse and pointer on both) can't tell them apart either, so a kind needs the name as well.
  No `BatteryPercent` in the IORegistry for them (Apple's own Magic devices put theirs there). AirPods
  came in the same list: one "Combined" entry (category Headset, with Left and Right in `Combined Parts`)
  and the case on its own (category "Audio Battery Case"), with `Is Charging`. With one earbud out of the case
  (2026-12-16) it lists each earbud on its own (`Part Identifier` "Left" / "Right", a `Part Name` ending in 🅛 /
  🅡, both under the pair's `Name`) plus the case (`Part Identifier` "Case", `Low Warn Level` 25), all with
  one `Group Identifier`. Device names are the owner's own ("<name>'s AirPods Pro"), so they stay in the app and out of pictures and notes. One read
  of the list: 0.16 ms, 0.06 ms of processor time. Game controllers: `GCController` gives
  `battery.batteryLevel` and `batteryState`; none was connected to try.
- Fans (2026-12-08): `FNum` = 2; `F0Ac`/`F1Ac` the speeds, `F0Mn`/`F1Mn` 1,350 (lowest while
  turning), `F0Mx` 5,349 and `F1Mx` 5,777 (top), all floats, read without admin rights. In light use
  both stop (0 rpm); after 40 s of all cores busy they came on at about 1,350 and 1,460 (one rests
  near 1,460, not its 1,350). `F0md` 0 (presumably automatic; not used).
- Temperature per core group (2026-12-08, loading each group in turn): the 23 `Tp` sensors follow
  the 6 Super cores (+13 °C in 3 s with only those busy, `Tm` +2), the 40 `Tm` sensors the 12
  Performance cores (+12 °C in 3 s once those worked too). Until then Baro's CPU temperature used
  `Tp` alone. No memory temperature: nothing in the SMC or in the HID sensor list ("PMU tdie1–14",
  "PMU tdev1–8" reading −9200, "NAND CH0 temp", "gas gauge battery") is named for the memory; the
  7 `TfC*` keys warm most under heavy memory copying, meaning unknown. One SMC read takes 0.2 ms,
  of which 0.02 ms is Baro's processor time. Under load, six or a dozen of the CPU's sensors strayed
  up to 2° from the full average (some sit by the busy cores), so the graph reads all of them; the
  GPU's 42 agreed within 0.2°, so six are enough.
- CPU cluster MHz: IOReport states map to the pmgr voltage-state tables only when the
  lengths match. GPU MHz could not be mapped on M5 (15 states vs 13 table entries), yet
  iStat Menus shows a GPU GHz: revisit in the GPU phase.
- CPU speed (2026-12-05): IOReport "CPU Stats" / "CPU Core Performance States" has 18
  channels (MCPU00–05, MCPU10–15, PCPU0–5); states DOWN, IDLE, then the speed steps
  slowest first ("V0P14"…). The pmgr node's `voltage-states5-sram` (Super, 20 steps,
  1308–4608 MHz) and `voltage-states22/23-sram` (Performance, 15 steps, 1344–4380 MHz)
  give the MHz (kHz units from M4 on). One reading 5–8 ms. Matched Mac Status at 4.61 GHz
  under load.
- SSD health (2026-12-05): the internal SSD is an `IOEmbeddedNVMeBlockDevice` with
  "NVMe SMART Capable" = Yes. Apple's NVMe SMART plug-in (user client AA0FA6F9-…, interface
  CCD1DB19-…, from the SDK's `NVMeSMARTLibExternal.h`; `SMARTReadData` at offset 40 of the
  interface table) returns the 512-byte NVMe log without admin rights: byte 5 = percentage
  used (health = 100 − it), byte 3 = spare %, 16-byte counters from byte 32 (data units of
  512,000 bytes).
- Battery (2026-12-07): `AppleSmartBattery` gives, without admin rights, CurrentCapacity, IsCharging,
  ExternalConnected, FullyCharged, AvgTimeToFull/Empty (65535 = not known), CycleCount,
  DesignCycleCount9C (1,000), MaxCapacity (percent of new), BatteryData › DesignCapacity (8,579 mAh),
  AdapterDetails › Watts, and PowerTelemetryData (SystemLoad: the whole Mac's mW; SystemPowerIn: from
  the charger). Voltage × InstantAmperage gives the battery's own watts (negative amounts arrive as
  huge unsigned numbers: read them as Int64). Its temperature comes from the SMC's `TB*` sensors.
  Each process's processor energy is `proc_pid_rusage` v6 `ri_energy_nj` (own processes only).
- Network (2026-12-07):
  - Byte counters reach normal apps only 32 bits wide (sysctl NET_RT_IFLIST2, as Mac Status
    found), and in steps of 1–4 KB. A speed is the difference of two reads, masked to 32 bits;
    Baro reads them at least every 4 s (every 2 s on links of 5 Gbit/s or more).
  - A VPN (here `utun8`, the primary interface) shows its traffic again on the Wi-Fi: only the
    interfaces macOS lists as Wi-Fi or Ethernet (`SCNetworkInterfaceCopyAll`) are counted. The
    system's own `utun0`–`utun7` carry no IPv4 address; a VPN's does.
  - `ifi_baudrate` gives the Wi-Fi's link rate (749 Mbit/s here) and a cable's speed. CoreWLAN's
    Tx rate (286 to 1201 Mbit/s here, as the Wi-Fi menu shows) is a different figure.
  - CoreWLAN gives signal, noise, Tx rate, channel, band and standard without permission (5–10 ms
    a read). The network's name (SSID) and BSSID need Location permission: left out.
  - `nettop -P -L 1 -J bytes_in,bytes_out -x -n` lists every process's bytes without admin rights
    (about 10 ms). Foundation's `Process.waitUntilExit` then waits about 66 ms more, idle: one
    refresh costs Baro about 2.6 ms of processor time.
- Process names come from other programs: show them as plain text only.
- Frame rate (2026-12-11):
  - **iStat Menus 7.50** shows "Frames Per Second" under GPU. Its statistics framework
    (BBRStatisticsKit) and its admin helper import `CGSGetPerformanceData`, a hidden function of
    the window server: no screen capture, no permission. None of its programs link ScreenCaptureKit.
  - **That function on macOS 27**, from a plain process without admin rights: no error, and four
    4-byte floats (not 8-byte). The first is about 31 a second on the desktop, while Baro's counter
    read 59 on display 2. The others (about 15 million, about 1,350, 0.5–3) are unexplained. It costs
    4 µs of processor time a call (16 µs waiting), so one call every 2 s is 0.0002% of one core.
  - **Baro's ScreenCaptureKit counter,** 60 s each with the overlay showing, the screen updating
    about 60 times a second: Baro 1.97% of one core with FPS and 1.42% without, and macOS's capture
    service `replayd` 0.90% and 0%. So FPS costs about 1.5% of one core. WindowServer varied more
    between runs (9.5% and 11.3%) than that, so its share couldn't be told apart.
  - **Game test** (18:13–18:17, a full-screen Metal game on display 2, the 60 Hz external):
    - **The referee:** Apple's counter logged with `launchctl setenv MTL_HUD_ENABLED 1` and
      `MTL_HUD_LOG_ENABLED 1`. Its "metal-HUD:" lines keep the per-frame part private in the log,
      but each starts with its first frame's number, so frame numbers over time give the game's own
      rate.
    - **Result,** over the 2 s before each of Baro's 250 `--test-fps-log` lines: window server
      typical gap 0.4 fps, within 2 fps 73% of the time; screen count 0.5 fps, 74%. The game ran
      8–60 fps, median 60.
    - **Larger gaps** came when the game ran slower than the screen (35 against 41.7): both of
      Baro's figures count everything that moves on screen.
    - **Untested:** the 120 Hz built-in display. OS X Daily says Quartz Debug's frame meter stops at
      90, which might hold for this figure too.

## Decided in Phase 1 (2026-12-04)

- Icon styles offered in settings: **B, the moving CPU graph** (the default), and **D, one
  bar per CPU core in heat colours** (chosen over E on 2026-12-04; since 2026-12-05 each bar is
  coloured by its own core's use instead, the owner's pick C in `Design/core-bars-colours/`). A, C and E are not
  built unless asked.
- **Colour or Plain** setting; plain = black bars on a light menu bar, white on a dark one.
- **Appearance** setting: automatic (follows macOS), light or dark.
- The menu and RAM panel on the canvas are the starting point. The RAM panel was since
  made thinner (240 pt, one dial; `Design/ram-panel-thin-*.png`).
- Apple Silicon has no per-core temperature, only sensors for areas of the chip. D colours
  each core group by its group's temperature if the sensors can be tied to the groups
  (untested). The CPU average coloured every bar, which on this M5 Pro (60–68°C in normal
  use) kept them all orange, so since 2026-12-05 the bars show each core's use. The
  temperature dots in the panels moved from 60/80°C to amber from 80°C, red from 95°C (same
  day, on request; `Heat.step`); tune them with real readings, e.g. on the Mac Studio.

## Release plan (friends, on GitHub)

- Public on GitHub: rule 4 covers everything, git history included. The repository
  exists: https://github.com/Ava-AgentOne/Baro (public by the owner's choice, first push
  2026-12-05). MIT licence since 2026-12-05 (`LICENSE`). Push only when he asks. Its About box:
  the description and ten topics (macos, menu-bar, menubar-app, system-monitor, apple-silicon,
  swift, appkit, cpu-monitor, gpu-monitor, temperature-monitor; set 2026-12-06).
- Updates the PenPilot way (its `desktop/app/updater.cjs`), built in 0.8.0 (2026-12-05), with
  two changes. **Releases live on Baro's own GitHub page**, not in a second repository: PenPilot
  needed one while its code was private, and Baro's is public. **Each zip is also signed** with
  the release key (Ed25519).
  - The feed is `releases/latest/download/latest.json`, the newest non-test release. Test
    releases are pre-releases, so they are never "latest".
  - Downloads are allowed only from `releases/download/`. The app checks the SHA-256, the
    signature, the bundle id and version inside, and the code signature.
  - A script started with `posix_spawn` + `POSIX_SPAWN_SETSID` (so it outlives Baro) swaps the
    .app with a backup, strips quarantine and reopens it. No paid signature needed.
- **The release key:** the private half lives only in this Mac's Keychain (item "Baro release
  key", account "release"; the first made 2026-12-05 with `create-key`, replaced 2026-12-06 with
  `rotate-key`). The public half is `BaroUpdatePublicKey` in `Resources/Info.plist`; without it a
  build installs nothing.
  - Never print, log or commit the private half.
  - Backup: `backup-key`, which **he runs himself**, puts it on the clipboard for his password
    manager. `restore-key` brings it to another Mac (the Mac Studio). On 2026-12-06 the paste
    landed in the chat as well, which is why the key was replaced; the new key needs its own
    backup.
  - If it were lost, friends would download the next version by hand once.
  - **Replacing it:** `rotate-key` keeps the old key as "Baro release key (previous)" (account
    "previous") and prints the new public half; put it in Info.plist with a new version.
    `release.sh test` reads the key the newest release carries (`git show
    <tag>:Resources/Info.plist`) and, when it differs, signs that one version with the previous
    key (`feed --previous-key`). After the promotion, `forget-previous-key` (ask him first). A
    copy that skips that version can't update by itself and needs one download by hand.
- **Release steps:**
  1. Add a `## <version>` section to `CHANGELOG.md` and set the version in Info.plist.
  2. Run `./build.sh` and `Scripts/test-update.sh`.
  3. Commit and push (when he asks).
  4. Run `./release.sh test <version>`.
  5. Try it on this Mac: `pkill -x Baro; open /Applications/Baro.app --args --test-update-feed
     <the test release's latest.json> --test-pretend-version 0.0.1` (the script prints it).
  6. Run `./release.sh promote <version>`.
- Test switches, launch arguments only: `--test-update-feed <url>` (its files must sit next to
  it), `--test-pretend-version <v>`, `--test-install-now`, and `--check-update` (prints what the
  feed offers).
- **Proven 2026-12-05 with v0.8.0:** the installed Baro (ad-hoc signed) updated itself from the
  GitHub test release inside /Applications in about 2 s. macOS's app protection did not
  interfere, and the result had the same code hash as GitHub's zip. Untested: whether "Open Baro
  at login" survives an update (it was off).
- **Released 2026-12-06:** `promote 0.8.0` made v0.8.0 GitHub's newest release. The feed every
  copy reads then served exactly the `latest.json` signed here, and the disk image behind the
  README's link was the one built here.
- **No paid Apple Developer ID (his choice, 2026-12-06):** a friend's first launch needs System
  Settings › Privacy & Security › Open Anyway, once. A Developer ID would remove that, but the
  certificate carries the account holder's legal or company name, which clashes with rule 4
  unless it is a company account.
- **Baro's own certificate (since 1.0.0, 2026-12-11, his OK):** builds and releases are signed with
  "Baro Code Signing", made on this Mac by `Scripts/make-signing-cert.sh`.
  - **Why:** macOS keeps a permission against the signature's requirement. That was Screen
    Recording, for the overlay's first FPS. FPS needs none since the same day, but the certificate
    stays: it keeps any future permission across updates. Ad hoc that was one exact build (`cdhash H"…"`), so every update
    lost it. Now it is `identifier "com.avaagentone.baro" and certificate leaf =
    H"ed5d4390…"`, which every later build meets (checked with `codesign --verify -R`).
  - **The certificate:** not marked as trusted, so making it and signing need no password
    (codesign signs with it anyway; checked). Its key is in the login keychain, usable only by
    codesign. Fingerprint `ED5D43901C3DE25630E57A439A2D1B3927D5D976`, in release.sh's
    `SIGNING_CERT`; release.sh refuses a build signed any other way.
  - **Friends:** Gatekeeper rejects a downloaded copy just as it rejected the ad-hoc ones
    (`spctl`: "rejected", origin=Baro Code Signing), so Open Anyway once, as before. The
    updater's own check accepts it (Scripts/test-update.sh).
  - **Another Mac (the Mac Studio):** export it from Keychain Access (login › My Certificates ›
    File › Export Items, .p12) and import it there. Don't make a new one: releases must keep the
    same fingerprint. If it were lost, a new one works, and FPS users allow Screen Recording once
    more. The other self-made certificate on this Mac, "MacCleaner Dev", belongs to MacCleaner.
- Apple Silicon only. Minimum macOS: 14 for now (`LSMinimumSystemVersion`); the friends' Macs
  are not confirmed yet (the release page and the README ask for macOS 14 or newer).
- Unknown chips: never crash and never show a wrong number; hide what can't be read.
  Sensor-table additions ship through the updater.

## Capability inventory (v0.11.0, 2026-12-08)

- Name and look: **Baro** in Applications, with its own app icon (the panels' dial on a
  grey tile, made dark grey, then lighter twice, on request). Bundle id `com.avaagentone.baro`; until 2026-12-05 it was Barometer /
  `com.avaagentone.barometer` (the owner's settings were copied over, the old app and
  its settings removed; the hub's `sync.py` maps the old folder name to Baro).
- Menu bar icon, two styles (chosen in Settings): B, CPU use, one bar per update (16 bars; 16 s at the default speed) (blue, amber from 70%, red
  from 90%); D, one bar per core grouped Super then Performance, each coloured by
  its own core's use like B (until 2026-12-05: by the CPU temperature). Plain (template) mode behind `plainIcon`. The icon is only redrawn when it
  would look different. Since 2026-12-07 every part of the icon sits in a thin frame, on request
  (`IconRenderer.drawFrame`, 22 pt tall around the 16-pt bars): first bright white, then, also on
  request, iStat Menus' look, a 1-pt see-through grey line (`Palette.iconFrame`) with 2-pt corners on
  whole pixels so it stays sharp on a 1× display; half-strength black or white in plain mode.
- Network speeds in the menu bar (0.9.0; Settings › Menu bar › Network speeds, key
  `networkInMenuBar`, off at first): upload over download in two small lines, each number in its
  arrow's colour (orange up, blue down: his pick B plus his change), fixed width
  (`Format.shortRate`, three digits at most), drawn into the CPU icon's own item, right of the bars
  (`IconRenderer.side(by:_:plain:)`). As a second item (the first 0.9.0 build) macOS put it left of
  the bars on one display and out of sight on the full built-in menu bar, and the two items shared
  one menu. In colour they sit on a dark see-through pill (`Palette.speedPill`, 52% black: 75% at
  first, made 30% more see-through on request) in brighter
  steps of the orange and blue (`speedUp` #ff8c4a, `speedDown` #4da3ff): asked for the same day, as
  on a light menu bar the numbers were barely visible. Plain mode: a template, no pill. The picture
  is redrawn when the bars or the numbers change.
- Menu (320 pt wide): the Mac's name, chip, core count and memory (read from the Mac); rows
  with the category's icon (SF Symbols `cpu`, `memorychip`, `internaldrive`; for GPU a graphics card
  with two fans that Baro draws, `DrawnIcon.graphicsCard`, picked from twelve in `Design/gpu-icon/`; blue like
  the bars (`Palette.accent`, made blue on request), white when highlighted, in a 22-pt column), live value, detail line and bar:
  - CPU: total %, temperature and speed (user and system % until the speed arrives)
  - RAM: used (app + wired + compressed) of total, memory pressure; bar colour by pressure
  - SSD: used %, free of total (decimal GB like Finder), temperature
  - GPU: utilization, temperature, memory in use
  - Battery (0.10.0, MacBooks only): the charge, then "Charging · 2:59 to full", "On battery · 4:35
    left", "Charged" or "Not charging"; its icon shows the charge (a bolt while charging) and the icon
    and bar are green on the charger, blue on battery, red from 20% down (his pick; `RowSummary`'s
    `icon`, `iconColor`, `barColor`).
  - Network (SF Symbol `network`): download speed, then upload and the connection's kind; the bar is
    the share of the link speed in use. Speeds in Kbit/s and Mbit/s since 0.11.0 (on request), or KB/s and
    MB/s (Settings, `networkInBytes`), everywhere network speeds show (`Format.networkRate`, and
    `shortRate` beside the icon, whose width follows the unit); the SSD's stay in bytes (`Format.rate`). Its longer name pushes its own detail line right
    (`MenuRowView`).
  - Devices (0.12.0, SF Symbol `computermouse`, under Battery; shown only while a device with a battery
    is connected, looked at as the menu opens): the lowest charge among the devices that aren't
    charging, with "4 devices · lowest: keyboard" (one device: its state and kind); bar green while
    charging, red from the level macOS warns at (20%), blue otherwise; the icon red when low.
  - Fans (0.11.0, SF Symbol `fan`, above Battery as he asked; hidden on a Mac without fans): the fans'
    average speed ("2,950 rpm", to the nearest 10) with "2 fans · 53% of top speed", "their lowest
    speed" (within 10% of it), or "Off · resting, the Mac is cool"; the bar is the share of top
    speed, amber from 70%, red from 90%.
- RAM side panel, 240 pt wide (made thinner on request 2026-12-05), each section on a
  raised card (`PanelDrawing.card`, 92% solid via `cardOpacity`): the used dial with the four amounts and
  pressure with its state (0.10.0), a graph of memory used (until 0.10.0 a 10-minute pressure line),
  six busiest apps with icons (helpers grouped), swap. Pressure no longer has a dial of its own.
- CPU side panel: usage dial (user/system), temperature (average and hottest of every CPU sensor: since 0.11.0
  the Performance cores' too), one card with the user/system graph and under it the temperature graph
  (0.11.0: one line per core group, Super blue, Performance green, where the sensors are tied to the
  groups, else one line; legend with each group's temperature), cores by group, each bar coloured by
  its use, with each group's use and speed, five busiest apps (share of one core), load and uptime.
- SSD side panel: used dial (used/purgeable), amounts, temperature, health and data written
  (the drive's own report), 2-minute read/write bars with current speeds, five busiest apps
  by disk (root-owned processes can't be read).
- GPU side panel: usage dial with 2-minute average, temperature, one card with the use graph and
  under it the temperature graph (0.11.0; "Now" and the graph's highest), memory in use and set aside.
- Temperature graphs (0.11.0, his pick, option 1 in `Design/temperature/`): on the same range switch
  as the use graph above them, a fixed 30–110° scale with a dashed amber line at 80° (`Heat.warm`),
  `CardPanelView.drawTemperatureGraph`; saved as `cpu-temperature` and `gpu-temperature` in
  graphs.json. The pointer's label sits above the graph (below, it hung out of the card).
- Network side panel (0.9.0; pictures `Design/network/`): download and upload now, 2-minute
  bars (download up, upload down), the connection (Wi-Fi: standard, band and channel, signal, Tx
  rate; a cable: its speed; then address and VPN), five busiest apps by network (`nettop`, about
  every 3 s). Its height follows the connection's lines, set each time the menu opens
  (`CardPanelView.fitToContent`).
- Graph ranges (0.10.0, on request; pictures `Design/battery/`): every graph but the SSD's has a
  switch, 5m · 1h · 12h · 1d (`CardPanelView.drawRangeSwitch`), one choice for all, kept in `graphRange`
  (5 minutes at first). Each graph's readings live in a `GraphSeries`: per range 60 averaged steps (5 s,
  1 min, 12 min, 24 min), up to a day, placed by time (`PanelDrawing.timeLines`, `timeMirroredBars`),
  with gaps where the Mac slept. `HistoryStore` saves them to Application Support/<bundle id>/
  graphs.json every 5 minutes and when Baro quits, so restarts and updates keep them. A click on the
  switch arrives as a mouse-down or, since a menu may not pass clicks to a view in a disabled item,
  through the panel's own look at the mouse button (`followPointer`, 30 times a second while open).
  He confirmed in the real menu that clicking the switch and hovering both work (2026-12-07).
- Battery side panel (0.10.0; pictures `Design/battery/`): charge dial in the state's colour with what
  it is doing and the time left, battery temperature, the charge over the chosen range, power (from
  the charger of its rating, what the Mac uses, into or from the battery), health (maximum capacity,
  cycles of the design's, Normal or Service recommended below 80%), and the five apps using the
  most energy (`EnergyList`, every 3 s while open). Hidden on a Mac without a battery.
- Fans side panel (0.11.0; pictures `Design/fans/`): a dial with the average speed and its share of top
  speed ("Off · Resting" while they rest), each fan against its own top speed, the average speed over
  the chosen range (one line: the fans' own lines lay on top of each other), and the CPU and GPU
  temperatures as their rows last read them (`Temperatures.current`, so no module reads another's).
  Baro only reads the fans.
- Devices side panel (0.12.0; pictures `Design/devices/`): each device with its symbol (by kind: the name
  first, then macOS's category, which called a keyboard "Mouse"), name, charge bar and state
  ("Bluetooth · Mouse", "Low: charge it soon · Keyboard", "Charging · Headphones"). Its height follows
  the number of devices, and since 2026-12-16 (on request: text was cut off) its width the longest name
  beside "100%" or state, 240 to 360 pt (`fitToContent`). A pair of earbuds apart shows as its left
  earbud, right earbud and case, in that order ("Charging · Left earbud", single-earbud symbols
  `airpodpro.left` / `.right`; `DevicePart` from macOS's `Part Identifier`), and the menu row says
  "lowest: right earbud". No graph: the approved picture had a Charge graph, built and
  then taken out on request (2026-12-11); `HistoryStore` drops the "device …" graphs that build saved.
- Every panel's graph answers the pointer (2026-12-07, on request): a thin line marks the reading
  under it and a solid label shows its value and time ("User 19% · System 6%", "9:39:30 AM"),
  above the graph (below it in the Network panel). `CardPanelView.drawHover`; each `History` point
  keeps its time. Besides tracking-area mouse moves, an open panel looks where the pointer is 30
  times a second (10 until 0.10.0) (`panelDidOpen`/`panelDidClose`), since a menu may not pass mouse moves to a
  view in a disabled item. `--render` draws each panel hovered too (`*-hover-*.png`).
- Side panels and the main menu paint their own 97% solid background
  (`PanelDrawing.panelOpacity`) because the macOS 27 light-mode menu glass shows the
  wallpaper strongly; the panels share `CardPanelView` (background, title, cards, dial,
  temperature row). In the main menu even the dividers (`MenuSeparatorView`), "Settings…"
  and Quit (`MenuActionView`) are custom views that act on mouse-up themselves, since
  view-based items get no click action (⌘, and ⌘Q still work through the items). macOS's own top/bottom
  menu spacing (filled with glass) is switched off with NSMenu's private
  `_setHasPadding:onEdge:` (checked with `responds(to:)` first), in
  `MenuController.removeEdgeSpacing`.
- Background reads with the menu closed: CPU at the refresh speed (icon), disk counters, GPU and
  network counters every 4 s (network every 2 s on links of 5 Gbit/s or more, and at the refresh
  speed while its speeds are in the menu bar), memory every 5 s and the battery's charge every 15 s
  (0.10.0, for the graphs; until then RAM pressure every 15 s), the CPU and GPU temperatures every
  4 s (0.11.0, `Temperatures.readForGraph`: every CPU sensor, six of the GPU's), the fans every 4 s
  (0.11.0). Other devices' batteries are read only while the menu is open (0.12.0). App lists only
  while a panel is open.
- Game overlay (1.0.0, 2026-12-11; pictures `Design/overlay/`, all three layouts his pick):
  - **The window:** a borderless non-activating `NSPanel` (never key or main) at `.screenSaver`
    level with `.canJoinAllSpaces`, `.fullScreenAuxiliary`, `.stationary` and `.ignoresCycle`, so it
    floats over full-screen games on every desktop. `ignoresMouseEvents` (clicks go through) and
    `hidesOnDeactivate` off. `sharingType .none`, so screenshots and recordings leave it out, unless
    "Show in screenshots and recordings" is on.
  - **Showing it:** the shortcut (Carbon `RegisterEventHotKey`, no permission; ⌃⌥⌘O at first,
    recorded in Settings), the menu line "Show/Hide game overlay" above Settings, or Settings'
    toggle (`overlayShown`, reset to off at every launch).
  - **Placing it:** on the screen in front (`NSScreen.main`) at a corner or edge, 14 pt in and clear
    of the camera notch (`safeAreaInsets`), or where it was dragged (0–1 across and up). It can be
    dragged while the Settings window is open: it then takes the mouse and shows a dashed outline.
  - **Layouts** (`OverlayView`): A a strip (short figures: "↓9.6M"), B a list, C two columns of
    tiles with each line's last 60 steps. Readings of one group that follow each other share a line
    ("CPU 34% 62° 4.2 GHz"); a reading with nothing to show (no controller) is left out.
  - **Readings** (`OverlayReadings`): CPU use, temperature and speed; GPU use and temperature;
    memory; fans; network; the controller's battery; the Mac's battery (off at first); a clock. They
    come from the modules: while it shows, the sampler reads the modules it needs at its speed (0.5,
    1 or 2 s) at `.menu` level (`Sampler.setOverlay`); hidden, it reads nothing.
  - **Look:** Small, Medium or Large (0.85, 1, 1.25); the background from none to 90% black (45% at
    first); colours: Baro's (each reading's own colour, amber from 0.7, red from 0.9; temperatures
    from 80° and 95°), all white, or all green.
  - **Frames per second:** the FPS reading (first in the list, off at first; added on request the
    same day): the window server's frames a second, `WindowServerFrames` (`CGSGetPerformanceData`
    through dlsym, iStat Menus' way; "Hardware facts" › Frame rate). No permission, 4 µs a reading,
    "–" if macOS doesn't say; `--selftest` prints it. In a game test it stayed within about half a
    frame a second of Apple's own counter.
    - **The first way, removed the same day on request:** counting the screen's new pictures through
      ScreenCaptureKit (an `SCStream` of the screen in front at 32 × 18). It needed Screen Recording
      and cost about 1.5% of one core. What it taught, in DEV-LOG:
      - Ad-hoc builds lose such permissions at every update, hence Baro's own certificate (release
        plan). With it, a permission given to build 32 still held for build 33.
      - A stale entry ignored System Settings' switch until `tccutil reset ScreenCapture
        com.avaagentone.baro`.
      - The permission log (tccd) holds only the checks, never the changes.
    And a switch for Apple's Metal
    Performance HUD (`launchctl setenv MTL_HUD_ENABLED 1`, unset when off): games opened afterwards
    show it, until logout.
  - **Test switch** `--test-overlay` (launch arguments only): shown at launch, and screenshots may take
    it. (`--test-fps-log`, which logged both FPS figures for the game test, went with the old way.)
- Updates (0.8.0, Phase 5; pictures `Design/updates/`):
  - **Checks:** a check 60 s after launch, then every 6 h (1 h after a failed one), unless the
    setting is off. A newer version adds `UpdateBannerView` under the menu's header, and the
    update window opens by itself once per version (`orderFrontRegardless`: it doesn't take
    the keyboard).
  - **The window:** ready (notes, Later / Install Now), downloading (progress, Cancel), or
    failed (Open Download Page / OK).
  - **After an install:** if Baro restarts as the older version, the window says so.
  - Downloads go to `~/Library/Caches/<bundle id>/Update/pending`, which is removed at the next
    launch after its `swap.log` goes into the system log (subsystem `com.avaagentone.baro`,
    category `update`).
- Settings window (menu › Settings…, ⌘,, or reopening the app), two parts since 1.0.0, chosen with a
  two-part switch at the top (a SwiftUI tab view's tabs came out blank in the README's picture):
  "Baro" and "Game overlay" (`OverlaySettingsView`, 660 pt tall, scrolls). Baro's part: icon style, colour or plain,
  refresh speed ("Refresh", 1/2/5 s while the menu is closed; labelled "Updates" until 0.8.0),
  network speeds in the menu bar (0.9.0; the section is called "Menu bar" since then), network speeds in
  bits or bytes (0.11.0, under "Menu and panels"),
  Software update (check automatically, Check Now / Install…, last check), appearance (auto/light/dark: `NSApp.appearance` for
  the Settings window, and `NSMenu.appearance` on the menu and every panel, because a menu
  opened from the menu bar takes the menu bar's look; `MenuController.applyAppearance`), open at login (`SMAppService.mainApp`). Keys: `iconStyle`,
  `plainIcon`, `refreshInterval`, `networkInMenuBar`, `networkInBytes`, `appearance`, `checkForUpdates`, `lastUpdateCheck`,
  the overlay's `overlayShown`, `overlayLayout`, `overlayOrder`, `overlayOff`, `overlayPosition`, `overlayX`/`overlayY`,
  `overlaySize`, `overlayBackground`, `overlayColours`, `overlayRefresh`, `overlayInRecordings`, `overlayHotKey…`,
  `updateWindowShown`, `updateAttempt` in com.avaagentone.baro.
- `--selftest`, `--check-update` and `--render <folder>` command-line checks (render includes
  the Settings window, the menu with the update line and the update window; it shows sample apps,
  not this Mac's: the pictures go into the published Design folder); `--dock` test switch. For the
  README (2026-12-06) render also fills the history graphs with made-up readings before the live
  ones (`showSampleHistory` in each module), draws the menu with the CPU row highlighted
  (`MenuRowView.showsHighlight`) and the icons without a background (`*-clear.png`). Since 0.9.0 it
  also draws the Network panel and the speeds item with made-up readings (`NetworkModule.showSample`:
  never this Mac's address or apps).
- Per-group temperatures: in the CPU temperature graph since 0.11.0 (M5 Pro: `Tp` Super, `Tm` Performance); not in the cores card or the core-bars icon.
