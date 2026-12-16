<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Baro's icon: a gauge and three small bars on a grey tile">
</p>

<h1 align="center">Baro</h1>

<p align="center">
  A small system monitor that lives in your Mac's menu bar.<br>
  CPU, memory, SSD, GPU, network, fans and batteries at a glance, with a detailed panel for each,<br>
  and an overlay of live readings for your games.
</p>

<p align="center">
  <a href="https://github.com/Ava-AgentOne/Baro/releases/latest"><strong>Download the latest version</strong></a>
  · <a href="CHANGELOG.md">What's new</a>
</p>

<p align="center">
  <a href="https://github.com/Ava-AgentOne/Baro/releases/latest"><img src="https://img.shields.io/github/v/release/Ava-AgentOne/Baro?label=version&color=2f7de1" alt="Latest version"></a>
  <img src="https://img.shields.io/badge/macOS-14_or_newer-2f7de1" alt="macOS 14 or newer">
  <img src="https://img.shields.io/badge/Apple_Silicon-M1_or_newer-2f7de1" alt="Apple Silicon, M1 or newer">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-2f7de1" alt="MIT licence"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
    <img src="docs/screenshot-light.png" width="680" alt="Baro's menu open under its graph and network speeds in the menu bar, with the CPU panel beside it and the pointer resting on its graph">
  </picture>
</p>

Baro shows how hard your Mac is working, right in the menu bar. Its icon is a small live graph
that rises and falls with the CPU, and it can show your network speed beside it. Click it to see
the CPU, memory, SSD, GPU, network, fans and, on a MacBook, the battery, each with its live number,
then rest the pointer on any of them for the details. When a wireless mouse, keyboard, headphones or
game controller is connected, a Devices row shows which one needs charging first. Playing a game?
Press ⌃⌥⌘O and a small overlay of live readings floats over it, FPS included.

## Features

- **Live in the menu bar.** A moving graph of CPU use, or one bar for each core. Blue when calm,
  amber when busy (70% and up), red near the limit (90% and up). Your upload and download speed
  can sit beside it.
- **Everything in one click.** Your Mac's model and chip, then CPU, memory, SSD, GPU, network, fans,
  battery and your devices, each with its number, a short line of details (temperature, speed, free
  space, connection, how hard the fans work, time left, which device is lowest) and a bar.
- **A panel for each.** Rest the pointer on a row and its panel opens beside the menu:
  - **CPU:** use by apps and by the system, and the temperature, each over time (on Macs with
    Super and Performance cores, a temperature line for each kind), every core by group with its
    speed, the busiest apps, load and uptime.
  - **Memory:** what the memory is used for and the memory pressure, memory used over time, the
    busiest apps and swap.
  - **SSD:** used and free space, temperature, the drive's own health report and how much has been
    written to it, reading and writing over the last 2 minutes, and the apps using the disk.
  - **GPU:** use and its 2-minute average, use and temperature over time, and memory in use.
  - **Network:** download and upload speed now and over time, your connection (on
    Wi-Fi its standard, band, signal and speed; on a cable its speed; your address on the network
    and whether a VPN is on) and the apps using the network most.
  - **Fans** (Macs with fans): their speed, or Off while they rest; each fan against its top
    speed, the speed over time, and the CPU and GPU temperatures that make them turn.
  - **Battery** (MacBooks): the charge and the time left, green on the charger, blue on battery
    and red from 20% down; the battery's temperature, the charge over time, where the power goes
    (from the charger, what the Mac uses, into or out of the battery), its health and cycles, and
    the apps using the most energy.
  - **Devices** (while one is connected): each wireless mouse, keyboard, trackpad, headphones and
    game controller macOS reports, with its charge, green while charging and red from 20% down.
- **Look back up to a day.** Every graph but the SSD's has a switch: 5 minutes, 1 hour, 12 hours
  or a day. Baro keeps a day of readings, even when it restarts or updates; a gap in a graph is a
  time your Mac was asleep.
- **Any moment in the graphs.** Rest the pointer on a graph in any panel to see the reading at
  that moment and its time.
- **A game overlay.** Press ⌃⌥⌘O, or choose Show game overlay in the menu, and a small see-through
  panel of live readings floats over your game, even in full screen: FPS, CPU and GPU use and
  temperature, memory, fans, network, your controller's battery and the time. Clicks go straight
  through it, and it stays out of your screenshots and recordings unless you say otherwise.
- **Made for Apple Silicon.** Baro asks your Mac what it has (chip, core groups and their names,
  memory, sensors) instead of assuming a model, and leaves out anything it can't read.
- **Light on your Mac.** Under one percent of one core while the menu is closed (about half a
  percent without the network speeds). App lists and full sensor sweeps run only while a panel is
  open. The game overlay adds about one and a half percent of one core while it shows, and nothing
  when it's hidden.
- **Light or dark.** Follows your Mac, or pick one. The menu bar icon comes in colour or in plain
  black and white, like Apple's own icons.
- **Keeps itself up to date.** Baro tells you when a new version is ready and installs it when you
  say so.
- **Private.** Baro sends nothing about your Mac anywhere. To look for new versions it only
  downloads a small file from this page, and you can switch that off.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/panels-dark.png">
    <img src="docs/panels-light.png" width="848" alt="The memory, SSD and GPU panels, and under them the network, fans, devices and battery panels">
  </picture>
  <br>
  <sub>The memory, SSD, GPU, network, fans, devices and battery panels. The CPU panel is in the picture at the top.</sub>
</p>

## The menu bar icon

Pick a style in Settings.

<table>
  <tr>
    <td align="center" width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/icon-graph-dark.png">
        <img src="docs/icon-graph-light.png" width="183" alt="The moving graph icon, enlarged">
      </picture>
      <br><b>Moving graph</b><br>
      Each bar is one reading of CPU use, the newest on the right.
    </td>
    <td align="center" width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/icon-cores-dark.png">
        <img src="docs/icon-cores-light.png" width="207" alt="The core bars icon, enlarged">
      </picture>
      <br><b>Core bars</b><br>
      One bar for each core, grouped by kind, each coloured by how busy that core is.
    </td>
  </tr>
</table>

Switch on **Network speeds** in Settings to see your upload (orange) over your download (blue)
beside either style:

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/icon-graph-network-dark.png">
    <img src="docs/icon-graph-network-light.png" width="399" alt="The moving graph icon with the network speeds beside it, enlarged">
  </picture>
</p>

## The game overlay

Press **⌃⌥⌘O**, or choose **Show game overlay** in Baro's menu, to show live readings over your game,
even in full screen. Press it again to hide them. Everything about it is chosen in
**Settings › Game overlay**: the layout, which readings and in what order, where it sits (or drag it
while Settings is open), its size, how dark its background is, its colours and how often it updates.

<p align="center">
  <img src="docs/overlay.png" width="600" alt="Baro's game overlay, a list of live readings, in the top-left corner of a made-up game">
</p>

It also comes as a strip across the top of the screen, or as small graphs of the last minute:

<p align="center">
  <img src="docs/overlay-layouts.png" width="852" alt="The game overlay as a strip, and as small graphs">
</p>

**FPS:** macOS doesn't let an app read another app's frame rate, so Baro shows how many frames macOS
draws on screen each second. With a full-screen game in front, that is the game's frame rate: in a
test it stayed within half a frame a second of Apple's own counter. It needs no permission. Or switch
on Apple's own frame-rate counter for games, in the same place.

## Install

Baro needs a Mac with Apple Silicon (M1 or newer) and macOS 14 or newer.

1. Download `Baro-<version>.dmg` from the
   [latest release](https://github.com/Ava-AgentOne/Baro/releases/latest).
2. Open it and drag **Baro** onto **Applications**.
3. Open Baro from Applications. The first time, macOS says it can't check Baro, because Baro isn't
   signed through Apple's paid developer program. Click **Done**, open **System Settings ›
   Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.

Baro has no window: look for its graph near the clock. To start it with your Mac, switch on
**Open Baro at login** in Settings.

## Settings

Choose **Settings…** at the bottom of Baro's menu, or open Baro again from Applications.

- **Style:** moving graph or core bars.
- **Colour:** in colour, or plain like Apple's icons.
- **Refresh:** how often the icon updates (every 1, 2 or 5 seconds). The open menu updates every
  second.
- **Network speeds:** your upload and download speed beside the icon.
- **Network speeds in:** Kbit/s and Mbit/s, or KB/s and MB/s, everywhere Baro shows them.
- **Appearance:** automatic, light or dark, for the menu and the panels.
- **Open Baro at login.**
- **Software update:** check for new versions automatically, or check now.
- **Game overlay** (its own tab): show it, its shortcut, layout, position, size, background, colours,
  refresh, whether screenshots and recordings show it, the readings and their order, and FPS.

<details>
  <summary>See the Settings window</summary>
  <p align="center">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
      <img src="docs/settings-light.png" width="380" alt="Baro's Settings window">
    </picture>
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/settings-overlay-dark.png">
      <img src="docs/settings-overlay-light.png" width="380" alt="The Game overlay tab of Baro's Settings window">
    </picture>
  </p>
</details>

## Updates

About a minute after it starts, and every few hours after that, Baro checks this page for a new
version. When there is one, a blue line appears at the top of its menu, and a window shows what's
new: once for each version, without taking the keyboard from what you're doing. **Install Now**
downloads it, and Baro closes and opens again as the new version within a few seconds.

Baro installs updates only from this page, and only ones signed with Baro's own release key. Keep
Baro in Applications so it can replace itself.

## Questions

#### Why is the memory bar blue when the memory is nearly full?

The colour follows memory pressure, not how full the memory is. macOS fills spare memory on
purpose and frees it when apps need it.

#### Baro's icon doesn't appear in the menu bar

On macOS 26 and newer, check System Settings › Menu Bar and make sure Baro is allowed. On a
crowded menu bar, macOS also hides icons that don't fit, for example behind the camera notch.

#### Where does the FPS come from?

From macOS's window server, the part of macOS that draws everything on screen: it counts the frames it
draws each second. With a full-screen game in front, those are the game's frames. Anything else that
moves on screen counts too, so with the game in the background the figure can be higher than the
game's own. Reading it costs next to nothing, and it needs no permission.

#### Which devices show their battery?

The ones macOS itself reports, as in its Bluetooth menu: wireless mice, keyboards and trackpads,
AirPods and other headphones, and game controllers. The Devices row appears only while one of them
is connected. AirPods show as one row while both earbuds are together; with one out of the case,
you see the left earbud, the right earbud and the case, each with its own charge.

#### Why do the fans show Off?

Many Macs stop their fans completely when they are cool, for example a MacBook Pro in light use.
Baro shows Off until they start turning again.

#### Why doesn't Baro show my Wi-Fi network's name?

macOS shows it only to apps that are allowed to see your location, and Baro doesn't ask for
that. The Network panel shows the Wi-Fi's standard, band, signal and speed instead.

#### Which Macs does it work on?

Macs with Apple Silicon (M1 or newer) and macOS 14 or newer. So far it has been tested on a
MacBook Pro with M5 Pro. Baro reads what each Mac has, so a reading it can't find is left out
rather than guessed.

#### How do I remove it?

Choose **Quit Baro** in its menu, then move Baro from Applications to the Bin.

## Building it yourself

```bash
./build.sh            # builds build/Baro.app (Command Line Tools, no Xcode needed)
./build.sh --install  # also puts it in Applications and opens it
```

`Scripts/test-update.sh` tests the updater without the internet, `./release.sh` publishes a
version, and `Scripts/readme-pictures.swift` draws the pictures on this page. The first lines of
each say how to use it.

## Licence

Baro is free to use, copy, change and share under the MIT licence: see [LICENSE](LICENSE).
