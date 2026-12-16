# What's new in Baro

One section per version, newest first. `release.sh` takes the "- " lines under a version's
heading as the notes that the update window and the release page show, so they are written
for the people who use Baro.

## 1.0.1

- AirPods with one earbud out of the case now show as the left earbud, the right earbud and the case, each with its own label and symbol, instead of three rows with the same name.
- The Devices panel widens to fit long device names instead of cutting them off.

## 1.0.0

- A game overlay: a small see-through panel of live readings over your games, full screen too, shown and hidden with ⌃⌥⌘O or from Baro's menu. Choose its layout (a strip, a list or small graphs), the readings and their order, where it sits, its size, background, colours and refresh in Settings › Game overlay. Clicks go straight through it, and it stays out of screenshots unless you say otherwise.
- FPS in the overlay: how many frames macOS draws on screen each second, which is a full-screen game's frame rate, with no permission needed. Or switch on Apple's own frame-rate counter in games. Both in Settings › Game overlay.
- A Devices row under Battery: the charge of your mouse, keyboard, headphones and game controller, showing the lowest one, red from 20% down. Its panel lists each device with its charge and what it is doing. The row hides when no such device is connected.

## 0.11.0

- A Fans row on Macs with fans, above Battery: their speed, or Off while they rest. Its panel shows each fan against its top speed, the speed over time, and the CPU and GPU temperatures.
- The CPU and GPU panels now show the temperature over time, under the use graph and on the same 5m to 1d switch. On Macs with Super and Performance cores (such as the M5 Pro) the CPU has a line for each.
- On those Macs the CPU temperature now counts the Performance cores too; until now it came from the Super cores alone.
- Network speeds now show in Kbit/s and Mbit/s. To go back to KB/s and MB/s: Settings › Menu and panels › Network speeds in (the speeds beside the icon follow it too).

## 0.10.0

- A Battery row on MacBooks: the charge and what it's doing, green on the charger, blue on battery and red from 20% down. Its panel shows the time left, the battery's temperature, the charge over time, where the power goes, its health and the apps using the most energy.
- Every graph but the SSD's can now look back 5 minutes, 1 hour, 12 hours or a day. Baro keeps a day of readings, even when it restarts or updates.
- The memory graph now shows memory used; pressure moved into the card above it.

## 0.9.0

- A new Network row: download and upload speed. Its panel shows the last 2 minutes, the connection (Wi-Fi standard, signal, link speed, address, VPN) and the apps using the network most.
- The network speeds can also sit in the menu bar, beside the icon: Settings › Menu bar › Network speeds.
- Rest the pointer on any graph in the side panels to see that moment's reading and its time.
- The menu bar icon sits in a thin grey frame.

## 0.8.1

- Updates are now signed with a new release key. Nothing else changes.

## 0.8.0

- First release: CPU, memory, SSD and GPU in the menu bar, each with its own side panel.
- Baro looks for new versions by itself and installs them when you say so (Settings › Software update).
