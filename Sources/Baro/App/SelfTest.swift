import AppKit
import SwiftUI

/// `Baro --selftest`: prints what this Mac reports, then three readings one second apart.
/// Used to check the readers against Apple's own tools without opening the menu.
enum SelfTest {
    static func run() {
        let profile = HardwareProfile.read()
        print("Model   \(profile.productName) [\(profile.modelIdentifier)]")
        let groups = profile.coreGroups.map { "\($0.cores) \($0.name)" }.joined(separator: " + ")
        print("Chip    \(profile.chip), \(profile.logicalCPUs) cores: \(groups)")
        let layout = profile.coreGroups.indices.map { group -> String in
            let cores = profile.groupOfCore.indices.filter { profile.groupOfCore[$0] == group }
            return "\(profile.coreGroups[group].name) = cores \(cores.map(String.init).joined(separator: ","))"
        }
        print("Layout  " + layout.joined(separator: "; "))
        print("Memory  \(Format.memorySize(profile.memoryBytes)), GPU cores: \(profile.gpuCores.map(String.init) ?? "unknown")")
        print("Header  \(profile.modelName) / \(profile.summaryLine)")
        print("Updates release key \(Updater.releaseKey() == nil ? "missing (this copy installs no updates)" : "present"); " +
              "replacing itself: \(Updater.cannotReplaceReason() ?? "possible")")
        print("Login   open at login \(LoginItem.isEnabled ? "on" : "off") (for this copy of the app)")

        let started = Date()
        let temperatures = Temperatures(profile: profile)
        temperatures.discoverNow()
        let counts = ThermalPart.allCases.map { "\($0.rawValue) \(temperatures.sensorCount($0))" }.joined(separator: ", ")
        print(String(format: "Sensors %@ (found in %.2f s)", counts, Date().timeIntervalSince(started)))
        let groupNames = profile.coreGroups.map(\.name)
        func byGroup(_ values: [Double?]) -> String {
            values.indices.map { index in
                let name = index < groupNames.count ? groupNames[index] : "group \(index)"
                return "\(name) " + (values[index].map { String(format: "%.1f°", $0) } ?? "–")
            }.joined(separator: ", ")
        }
        print("        CPU graph lines: \(temperatures.cpuLines.map(String.init) ?? "not known yet")")
        for part in ThermalPart.allCases {
            let readStart = Date()
            if let reading = temperatures.read(part) {
                print(String(format: "        %@: average %.1f°, hottest %.1f° (%d sensors, read in %.1f ms)",
                             part.rawValue, reading.average, reading.hottest, reading.sensors,
                             Date().timeIntervalSince(readStart) * 1000))
                if !reading.groups.isEmpty { print("          by core group: " + byGroup(reading.groups)) }
                // The few sensors read for the graphs while the menu is closed (2026-12-08).
                if part == .cpu || part == .gpu, let light = temperatures.readForGraph(part) {
                    print(String(format: "          menu closed: average %.1f° from %d sensors", light.average, light.sensors)
                          + (light.groups.isEmpty ? "" : "; " + byGroup(light.groups)))
                }
            }
        }

        // The fans (2026-12-08): each one's speed and range, straight from the SMC.
        if let fans = FanSensor().read() {
            print("Fans    " + fans.enumerated().map { index, fan in
                String(format: "fan %d %.0f rpm (lowest %.0f, top %.0f)", index + 1, fan.rpm, fan.lowest, fan.top)
            }.joined(separator: "; "))
        } else {
            print("Fans    none found")
        }

        // Other devices' batteries (2026-12-10): kind, charge and state, not the name (a device's name
        // can hold its owner's).
        let devices = DeviceBatteries.read()
        print("Devices " + (devices.isEmpty ? "none with a battery" : devices.map { device in
            "\(device.label) \(Format.percent(device.level))" + (device.charging ? " charging" : "")
                + (device.connection.isEmpty ? "" : " (\(device.connection))")
        }.joined(separator: "; ")))

        // The overlay's FPS (2026-12-11): the window server's frames a second, hidden function and all.
        print("FPS     " + (WindowServerFrames.framesPerSecond().map { String(format: "%.1f frames a second (window server)", $0) }
                            ?? "macOS doesn't say (CGSGetPerformanceData missing or failed)"))

        if let frequency = CPUFrequency() {
            _ = frequency.sample()
            Thread.sleep(forTimeInterval: 1)
            let readStart = Date()
            let clusters = frequency.sample() ?? []
            let took = Date().timeIntervalSince(readStart) * 1000
            let text = clusters.map { "\($0.type)\($0.index) " + ($0.mhz.map { Format.gigahertz($0) } ?? "–") }
            print(String(format: "Speed   %@ (read in %.1f ms)", text.joined(separator: ", "), took))
        } else {
            print("Speed   IOReport not available")
        }

        let modules = ModuleRegistry.makeModules(profile: profile, temperatures: temperatures)
        for pass in 1...3 {
            Thread.sleep(forTimeInterval: 1)
            print("-- reading \(pass)")
            for module in modules {
                module.sample(.menu)
                let row = module.row
                let name = module.title.padding(toLength: 7, withPad: " ", startingAt: 0)
                let value = row.value.padding(toLength: 8, withPad: " ", startingAt: 0)
                print("   \(name) \(value) \(row.detail)")
            }
        }

        for module in modules {
            if let cpu = module as? CPUModule {
                let grouped = zip(cpu.groups, cpu.coresByGroup).map { group, cores in
                    "\(group.name): " + cores.map { Format.percent($0) }.joined(separator: " ")
                }
                print("Cores   " + grouped.joined(separator: " | "))
                let speeds = zip(cpu.groups, cpu.groupSpeeds).map { "\($0.name) " + ($1.map { Format.gigahertz($0) } ?? "–") }
                print("Speeds  overall " + (cpu.speed.map { Format.gigahertz($0) } ?? "–") + "; " + speeds.joined(separator: ", "))
            }
            if let memory = module as? MemoryModule, let snapshot = memory.snapshot {
                print("RAM     app \(Format.memory(snapshot.app)), wired \(Format.memory(snapshot.wired)), " +
                      "compressed \(Format.memory(snapshot.compressed)), cached files \(Format.memory(snapshot.cachedFiles)), " +
                      "free \(Format.memory(snapshot.free)), pressure \(snapshot.pressureState.rawValue), " +
                      "swap \(Format.memory(snapshot.swapUsed)) of \(Format.memory(snapshot.swapTotal))")
                let psStart = Date()
                memory.processes.refreshNow()
                let took = Date().timeIntervalSince(psStart) * 1000
                let apps = memory.busiestApps.map { "\($0.name) \(Format.memory($0.memory))" }.joined(separator: ", ")
                print(String(format: "Apps    %@ (ps + grouping %.0f ms)", apps, took))
            }
            if module is StorageModule {
                if let report = SSDHealth.read() {
                    print("Health  \(report.health)% (spare \(report.availableSpare)%, warning \(report.criticalWarning ? "yes" : "no"), " +
                          "\(Format.diskSize(Int64(report.bytesWritten))) written, \(report.powerOnHours) hours on, " +
                          "\(report.mediaErrors) media errors)")
                } else {
                    print("Health  not reported")
                }
            }
            if let battery = module as? BatteryModule, let reading = battery.reading {
                let watts = { (value: Double?) in value.map { String(format: "%.1f W", $0) } ?? "–" }
                print("Battery \(Format.percent(reading.level)), \(battery.state)\(battery.timeText.map { ", " + $0 } ?? ""); " +
                      "max capacity \(reading.maximumCapacity.map { "\($0)%" } ?? "–"), cycles \(reading.cycles.map(String.init) ?? "–") of " +
                      "\(reading.designCycles.map(String.init) ?? "–"); charger \(reading.chargerWatts.map { "\($0) W" } ?? "none"), " +
                      "in \(watts(reading.wattsIn)), Mac uses \(watts(reading.wattsUsed)), battery \(watts(reading.batteryWatts))")
                battery.energy.refreshNow()
                Thread.sleep(forTimeInterval: 1)
                let lookStart = Date()
                battery.energy.refreshNow()
                let took = Date().timeIntervalSince(lookStart) * 1000
                let apps = battery.energy.busiestApps.map { "\($0.name) \(Format.power(milliwatts: $0.energy))" }
                print(String(format: "Energy  %@ (%.0f ms)", apps.isEmpty ? "none" : apps.joined(separator: ", "), took))
            }
            if let network = module as? NetworkModule {
                if let connection = network.connection {
                    let link = connection.linkBitsPerSecond > 0
                        ? Format.linkSpeed(bitsPerSecond: Double(connection.linkBitsPerSecond)) : "unknown"
                    // The address itself isn't printed: only whether one was found.
                    print("Network \(connection.kind.rawValue) (\(connection.interface)), link \(link), " +
                          "address \(connection.address == nil ? "none" : "found"), VPN \(connection.vpn ? "on" : "off")")
                } else {
                    print("Network not connected")
                }
                let wifi = network.connection?.kind == .wifi
                network.details.refreshNow(readWiFi: wifi)
                Thread.sleep(forTimeInterval: 1)
                let lookStart = Date()
                network.details.refreshNow(readWiFi: wifi)
                let took = Date().timeIntervalSince(lookStart) * 1000
                if let details = network.details.wifi {
                    print("Wi-Fi   \(details.standard ?? "?"), \(details.band ?? "?") channel \(details.channel.map(String.init) ?? "?"), " +
                          "signal \(details.signal) dBm (\(details.quality)), noise \(details.noise) dBm, " +
                          "Tx rate \(Format.linkSpeed(bitsPerSecond: details.transmitRate * 1_000_000))")
                }
                let apps = network.details.busiestApps.map { "\($0.name) \(Format.networkRate($0.networkIn + $0.networkOut))" }
                print(String(format: "Net apps %@ (nettop + Wi-Fi + grouping %.0f ms)",
                             apps.isEmpty ? "none busy" : apps.joined(separator: ", "), took))
            }
            if let disk = (module as? StorageModule)?.snapshot {
                print("SSD     \(disk.name): used \(Format.diskSize(disk.used)), purgeable \(Format.diskSize(disk.purgeable)), " +
                      "free \(Format.diskSize(disk.free)), total \(Format.diskSize(disk.total))")
            }
        }
    }

    /// Apple's own apps with made-up figures, shown in the `--render` pictures instead of this
    /// Mac's apps (`ProcessList.showSample`).
    private static let sampleApps: [AppUsage] = [
        // /Applications/Safari.app is a link, and a link's icon carries an arrow.
        AppUsage(name: "Safari", bundlePath: URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path,
                 memory: 3_400_000_000, cpu: 0.182,
                 diskRead: 1_900_000, diskWrite: 520_000),
        AppUsage(name: "Photos", bundlePath: "/System/Applications/Photos.app", memory: 1_500_000_000, cpu: 0.094,
                 diskRead: 8_800_000, diskWrite: 3_100_000),
        AppUsage(name: "Mail", bundlePath: "/System/Applications/Mail.app", memory: 860_000_000, cpu: 0.021,
                 diskRead: 610_000, diskWrite: 240_000),
        AppUsage(name: "Music", bundlePath: "/System/Applications/Music.app", memory: 640_000_000, cpu: 0.043,
                 diskRead: 380_000, diskWrite: 40_000),
        AppUsage(name: "Notes", bundlePath: "/System/Applications/Notes.app", memory: 350_000_000, cpu: 0.008,
                 diskRead: 0, diskWrite: 30_000),
        AppUsage(name: "Preview", bundlePath: "/System/Applications/Preview.app", memory: 290_000_000, cpu: 0.004,
                 diskRead: 0, diskWrite: 0),
        AppUsage(name: "Finder", bundlePath: "/System/Library/CoreServices/Finder.app", memory: 210_000_000, cpu: 0.013,
                 diskRead: 120_000, diskWrite: 40_000),
    ]

    /// The same, for the Battery panel: milliwatts.
    private static let sampleEnergyApps: [AppUsage] = [
        ("Safari", URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path, 640.0),
        ("Photos", "/System/Applications/Photos.app", 310), ("Music", "/System/Applications/Music.app", 120),
        ("Mail", "/System/Applications/Mail.app", 40), ("Messages", "/System/Applications/Messages.app", 12),
    ].map { name, path, milliwatts in
        AppUsage(name: name, bundlePath: path, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0, energy: milliwatts)
    }

    /// The same, for the Network panel: received and sent, bytes per second.
    private static let sampleNetworkApps: [AppUsage] = [
        ("Safari", URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path, 790_000.0, 30_000.0),
        ("Music", "/System/Applications/Music.app", 305_000, 5_000),
        ("Photos", "/System/Applications/Photos.app", 16_000, 80_000),
        ("Mail", "/System/Applications/Mail.app", 11_000, 3_000),
        ("Messages", "/System/Applications/Messages.app", 4_000, 2_000),
    ].map { name, path, received, sent in
        AppUsage(name: name, bundlePath: path, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0,
                 networkIn: received, networkOut: sent)
    }

    /// `Baro --check-update`: reads the release feed once (or `--test-update-feed <url>`) and
    /// prints what it found.
    static func checkUpdate() -> Never {
        _ = NSApplication.shared
        Task { @MainActor in
            let updater = Updater()
            let found = await updater.check()
            if case .failed(let message) = updater.checkState {
                print("Check failed: \(message)")
            } else if found, let release = updater.release {
                print("Newer version \(release.version) (this copy is \(updater.currentVersion))")
                print("Notes   " + release.notes.joined(separator: " | "))
                print("File    \(release.mac.url)")
                print("        \(release.mac.size ?? 0) bytes, SHA-256 \(release.mac.sha256)")
            } else {
                print("No newer version (this copy is \(updater.currentVersion))")
            }
            print("Release key in this copy: \(Updater.releaseKey() == nil ? "missing" : "present")")
            exit(0)
        }
        RunLoop.main.run()
        exit(0)
    }

    /// `Baro --render <folder>`: draws the RAM panel (light and dark) and both icon
    /// styles into PNG files, so the drawing can be checked without opening the menu.
    @MainActor
    static func render(to folder: String) {
        _ = NSApplication.shared
        let profile = HardwareProfile.read()
        let memory = MemoryModule(profile: profile)
        // Made-up histories end at 9:41, the time on the README's made-up menu bar, so a reading
        // shown under the pointer fits the clock.
        let sampleEnd = Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()) ?? Date()
        // The history graphs start with made-up readings (like the sample apps), and the live
        // readings follow, the way a panel looks after a while.
        GraphClock.fixed = sampleEnd
        memory.showSampleGraph(sampleGraph([(0.64, 0.008, [(0.45, 0.03, 0.12), (0.8, 0.02, 0.06)])]))
        memory.sample(.menu)
        memory.processes.showSample(sampleApps)

        renderPanel(RAMPanelView(module: memory), name: "ram-panel", folder: folder)

        // The CPU, SSD and GPU panels, after a few seconds of readings.
        let temperatures = Temperatures(profile: profile)
        temperatures.discoverNow()
        let cpu = CPUModule(profile: profile, temperatures: temperatures)
        let disk = StorageModule(temperatures: temperatures)
        let gpu = GPUModule(profile: profile, temperatures: temperatures)
        cpu.showSampleGraph(sampleGraph([(0.07, 0.01, [(0.15, 0.26, 0.05), (0.5, 0.18, 0.035), (0.78, 0.42, 0.04)]),
                                         (0.03, 0.005, [(0.15, 0.07, 0.05), (0.5, 0.05, 0.035), (0.78, 0.11, 0.04)])]))
        disk.showSampleHistory(
            read: samplePattern(29, base: 400_000, wobble: 150_000,
                                bursts: [(0.2, 160_000_000, 0.04), (0.55, 42_000_000, 0.05), (0.8, 95_000_000, 0.03)]),
            write: samplePattern(29, base: 250_000, wobble: 100_000,
                                 bursts: [(0.22, 38_000_000, 0.05), (0.6, 120_000_000, 0.04), (0.85, 20_000_000, 0.03)]),
            endingAt: sampleEnd)
        gpu.showSampleHistory(samplePattern(29, base: 0.04, wobble: 0.01, bursts: [(0.3, 0.38, 0.08), (0.7, 0.22, 0.06)]),
                              endingAt: sampleEnd)
        gpu.graph = sampleGraph([(0.04, 0.01, [(0.3, 0.38, 0.08), (0.7, 0.22, 0.06)])])
        // Made-up temperatures (2026-12-08) that warm with the made-up use above: one line per core
        // group where this Mac's sensors are tied to its groups, else one.
        let heatLines: [(base: Double, wobble: Double, bursts: [(at: Double, height: Double, width: Double)])] = [
            (50, 0.8, [(0.15, 9, 0.05), (0.5, 7, 0.035), (0.78, 21, 0.04)]),
            (46, 0.6, [(0.15, 4, 0.05), (0.5, 3, 0.035), (0.78, 11, 0.045)]),
            (43, 0.5, [(0.15, 2, 0.05), (0.5, 2, 0.035), (0.78, 6, 0.045)]),
        ]
        cpu.showSampleHeat(sampleGraph(Array(heatLines.prefix(temperatures.cpuLines ?? 1))))
        gpu.heatGraph = sampleGraph([(41, 0.7, [(0.3, 15, 0.09), (0.7, 9, 0.07)])])
        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.5)
            cpu.sample(.menu)   // speed: first call starts the window, a later one fills it
            disk.sample(.menu)
            gpu.sample(.menu)
        }
        // Made-up temperatures now, to fit the made-up graphs (2026-12-08): the live ones, from a Mac
        // warmed by the rendering, gave the GPU "Now 69°" beside "Highest 56°".
        var cpuHeat = TemperatureReading(average: 48, hottest: 53, sensors: 63)
        if let lines = temperatures.cpuLines, lines > 1 { cpuHeat.groups = Array([50.6, 46.2, 43.0].prefix(lines)) }
        let gpuHeat = TemperatureReading(average: 42, hottest: 43, sensors: 42)
        cpu.showSampleTemperature(cpuHeat)
        gpu.showSampleTemperature(gpuHeat)
        cpu.processes.showSample(sampleApps)
        disk.processes.showSample(sampleApps)
        disk.sample(.panel)   // reads the SSD health report
        renderPanel(CPUPanelView(module: cpu), name: "cpu-panel", folder: folder)
        renderPanel(SSDPanelView(module: disk), name: "ssd-panel", folder: folder)
        renderPanel(GPUPanelView(module: gpu), name: "gpu-panel", folder: folder)

        // The Network panel (2026-12-07) with made-up readings: the pictures are published, so
        // they never show this Mac's address or apps.
        let network = NetworkModule()
        network.showSample(
            graph: sampleGraph([(150_000, 60_000, [(0.35, 4_300_000, 0.04), (0.85, 1_100_000, 0.08)]),
                                (45_000, 20_000, [(0.62, 800_000, 0.03)])]),
            down: 1_200_000, up: 85_000,
            connection: NetworkConnection(interface: "en0", kind: .wifi, address: "192.168.1.20",
                                          linkBitsPerSecond: 1_201_000_000, vpn: true),
            wifi: WiFiDetails(standard: "Wi-Fi 6 (802.11ax)", band: "5 GHz", channel: 36, signal: -52, noise: -92,
                              transmitRate: 1201),
            apps: sampleNetworkApps)
        renderPanel(NetworkPanelView(module: network), name: "network-panel", folder: folder)

        // The Battery panel (2026-12-07), made up too.
        let battery = BatteryModule(temperatures: temperatures)
        battery.showSample(BatteryReading(level: 0.68, charging: true, onPower: true, full: false, minutesToFull: 179,
                                          minutesToEmpty: nil, cycles: 47, designCycles: 1000, maximumCapacity: 100,
                                          chargerWatts: 20, wattsIn: 18.2, wattsUsed: 5.9, batteryWatts: 12.3),
                           temperature: TemperatureReading(average: 31, hottest: 32, sensors: 3),
                           graph: sampleGraph([(0.62, 0.02, [(0.3, 0.25, 0.12), (0.9, 0.08, 0.05)])], asleep: 0.55...0.7),
                           apps: sampleEnergyApps)
        renderPanel(BatteryPanelView(module: battery), name: "battery-panel", folder: folder)

        // The Fans panel (2026-12-08), made up too: two fans like this MacBook's, at work.
        let fans = FansModule(temperatures: temperatures)
        fans.showSample([FanReading(rpm: 2840, lowest: 1350, top: 5349), FanReading(rpm: 3050, lowest: 1350, top: 5777)],
                        graph: sampleGraph([(1450, 60, [(0.45, 2600, 0.08), (0.97, 1500, 0.05)])]),
                        temperatures: (cpuHeat, gpuHeat))
        renderPanel(FansPanelView(module: fans), name: "fans-panel", folder: folder)

        // The Devices panel (2026-12-10), made up: a mouse, a keyboard and a charging game controller.
        let devicesModule = DevicesModule()
        func device(_ id: String, _ name: String, _ kind: DeviceKind, _ level: Double, charging: Bool = false) -> DeviceBattery {
            DeviceBattery(id: id, name: name, kind: kind, symbol: kind.symbol(for: name), level: level, charging: charging,
                          warnLevel: 0.2, connection: "Bluetooth")
        }
        devicesModule.showSample([device("mouse", "Magic Mouse", .mouse, 0.64), device("keyboard", "Magic Keyboard", .keyboard, 0.18),
                                  device("controller", "Wireless Controller", .controller, 0.40, charging: true)])
        renderPanel(DevicesPanelView(module: devicesModule), name: "devices-panel", folder: folder)

        // The same panel with a pair of earbuds apart (2026-12-16): left, right and the case, under one
        // long made-up name, so the panel widens.
        let pairModule = DevicesModule()
        func part(_ id: String, _ kind: DeviceKind, _ side: DevicePart?, _ level: Double, charging: Bool) -> DeviceBattery {
            let name = kind == .earbudsCase ? "Travel Kit AirPods Pro Case" : "Travel Kit AirPods Pro"
            return DeviceBattery(id: id, name: name, kind: kind, symbol: kind.symbol(for: name, part: side), level: level,
                                 charging: charging, warnLevel: kind == .earbudsCase ? 0.25 : 0.2, connection: "Bluetooth",
                                 part: side)
        }
        pairModule.showSample([part("left", .headphones, .left, 0.80, charging: true),
                               part("right", .headphones, .right, 0.63, charging: false),
                               part("case", .earbudsCase, nil, 0.27, charging: true)])
        renderPanel(DevicesPanelView(module: pairModule), name: "devices-panel-pair", folder: folder)

        // Each panel again with the pointer resting on its graph (2026-12-07): the reading under it,
        // and its time.
        let hovered: [(CardPanelView, String)] = [
            (RAMPanelView(module: memory), "ram-panel"), (CPUPanelView(module: cpu), "cpu-panel"),
            (SSDPanelView(module: disk), "ssd-panel"), (GPUPanelView(module: gpu), "gpu-panel"),
            (NetworkPanelView(module: network), "network-panel"), (FansPanelView(module: fans), "fans-panel"),
            (BatteryPanelView(module: battery), "battery-panel"),
        ]
        for (panel, name) in hovered {
            panel.renderHover = 0.7
            renderPanel(panel, name: "\(name)-hover", folder: folder)
        }
        // The temperature graphs (2026-12-08), the pointer resting on them.
        for (panel, name) in [(CPUPanelView(module: cpu), "cpu-panel"), (GPUPanelView(module: gpu), "gpu-panel")] as [(CardPanelView, String)] {
            panel.renderHover = 0.78
            panel.renderHoverChart = 1
            renderPanel(panel, name: "\(name)-hover-heat", folder: folder)
        }

        // The main menu: its pieces stacked the way the menu shows them.
        var pieces: [NSView] = [MenuHeaderView(title: profile.modelName, subtitle: profile.summaryLine), MenuSeparatorView()]
        for module in [cpu, memory, disk, gpu, network, fans, battery, devicesModule] as [TelemetryModule] {
            pieces.append(MenuRowView(title: module.title, icon: module.rowIcon, summary: module.row))
        }
        pieces += [MenuSeparatorView(),
                   MenuActionView(title: "Show game overlay", shortcut: "⌃⌥⌘O", roundBottom: false) {},
                   MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) {},
                   MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {}]
        renderPanel(stacked(pieces), name: "menu", folder: folder)

        // The same menu while a new version waits (Phase 5): the line under the header.
        renderPanel(stacked([pieces[0], UpdateBannerView(version: "0.8.1") {}] + pieces.dropFirst()),
                    name: "menu-update", folder: folder)

        // The menu with the pointer on the CPU row, for the README's picture.
        (pieces[2] as? MenuRowView)?.showsHighlight = true
        renderPanel(stacked(pieces), name: "menu-cpu", folder: folder)

        // The update window at each stage, with a made-up newer version.
        let updater = Updater(arguments: [])
        let sample = UpdateFeed(version: "0.8.1", date: nil, minimumSystemVersion: "14.0",
                                notes: ["Baro looks for new versions by itself and installs them when you say so.",
                                        "Settings has a new Software update section."],
                                mac: UpdateFile(url: "", sha256: "", size: 1_400_000, signature: ""))
        let stages: [(String, Updater.InstallState)] = [
            ("ready", .idle),
            ("downloading", .downloading(received: 900_000, total: 1_400_000)),
            ("problem", .failed("Baro can only replace itself when it's in your Applications folder. Drag Baro into Applications, open it from there, then choose Install again.")),
        ]
        for (stage, state) in stages {
            updater.showSample(sample, install: state)
            for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
                let hosting = NSHostingView(rootView: UpdateView(updater: updater) {})
                let window = NSWindow(contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
                                      styleMask: [.titled], backing: .buffered, defer: false)
                window.appearance = NSAppearance(named: appearance)
                window.contentView = hosting
                hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
                hosting.layoutSubtreeIfNeeded()
                save(hosting, background: NSColor.windowBackgroundColor, to: "\(folder)/update-\(stage)-\(mode).png")
            }
        }

        // The game overlay (2026-12-11): each layout with made-up readings over a made-up dusk sky.
        let overlayLines = [
            OverlayLine(label: "FPS", colour: NSColor(hex: 0xffd60a), parts: [.init(text: "118", alert: 0)],
                        short: [.init(text: "118", alert: 0)], graphValue: 118, graphFixed: false),
            OverlayLine(label: "CPU", colour: Palette.speedDown, parts: [.init(text: "34%", alert: 0.34), .init(text: "62°", alert: 0), .init(text: "4.2 GHz", alert: 0)],
                        short: [.init(text: "34%", alert: 0.34), .init(text: "62°", alert: 0)], graphValue: 0.34, graphFixed: true),
            OverlayLine(label: "GPU", colour: NSColor(hex: 0x3ddc97), parts: [.init(text: "88%", alert: 0.88), .init(text: "71°", alert: 0)],
                        short: [.init(text: "88%", alert: 0.88), .init(text: "71°", alert: 0)], graphValue: 0.88, graphFixed: true),
            OverlayLine(label: "RAM", colour: NSColor(hex: 0xb48cff), parts: [.init(text: "18.2 GB", alert: 0.2)],
                        short: [.init(text: "18.2 GB", alert: 0.2)], graphValue: 0.38, graphFixed: true),
            OverlayLine(label: "FANS", colour: Palette.speedUp, parts: [.init(text: "2,950 rpm", alert: 0.53)],
                        short: [.init(text: "2,950", alert: 0.53)], graphValue: 0.53, graphFixed: true),
            OverlayLine(label: "NET", colour: Palette.speedDown, parts: [.init(text: "↓ 9.6 Mbit/s", alert: 0), .init(text: "↑ 680 Kbit/s", alert: 0)],
                        short: [.init(text: "↓9.6M", alert: 0), .init(text: "↑680K", alert: 0)], graphValue: 1_200_000, graphFixed: false),
            OverlayLine(label: "PAD", colour: NSColor(hex: 0x30d158), parts: [.init(text: "64%", alert: 0)],
                        short: [.init(text: "64%", alert: 0)], graphValue: 0.64, graphFixed: true),
            OverlayLine(label: "TIME", colour: NSColor.white.withAlphaComponent(0.6), parts: [.init(text: "9:41 PM", alert: 0)],
                        short: [.init(text: "9:41 PM", alert: 0)], graphValue: nil, graphFixed: true),
        ]
        let overlayGraphs: [String: [Double]] = Dictionary(uniqueKeysWithValues: overlayLines.map { line in
            (line.label, (0..<60).map { step -> Double in
                let base = line.graphFixed ? (line.graphValue ?? 0.5) : 1_000_000
                return max(0, base * (1 + 0.12 * sin(Double(step) * 0.45 + Double(line.label.count)) + 0.06 * sin(Double(step) * 1.3)))
            })
        })
        for layout in OverlayLayout.allCases {
            let view = OverlayView()
            view.lines = layout == .graphs ? Array(overlayLines.prefix(6)) : overlayLines
            view.graphs = overlayGraphs
            view.layout = layout
            let size = view.fittingSize()
            view.frame = NSRect(x: 24, y: 24, width: size.width, height: size.height)
            let scene = FlippedView(frame: NSRect(x: 0, y: 0, width: size.width + 48, height: size.height + 48))
            scene.addSubview(view)
            save(scene, to: "\(folder)/overlay-\(layout.rawValue).png") { rect in
                NSGradient(colors: [NSColor(hex: 0x1b1440), NSColor(hex: 0x6b2f6e), NSColor(hex: 0xe08a5a)])?.draw(in: rect, angle: -90)
            }
            // The same on nothing, for the README's made-up game (Scripts/readme-pictures.swift).
            view.removeFromSuperview()
            view.frame = NSRect(origin: .zero, size: size)
            save(view, to: "\(folder)/overlay-\(layout.rawValue)-clear.png") { _ in }
        }
        for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            let hosting = NSHostingView(rootView: SettingsView(coreGroupSizes: profile.coreGroups.map(\.cores), chip: profile.chip,
                                                               updater: Updater(arguments: []), openUpdate: {}, tab: 1))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
                                  styleMask: [.titled], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: appearance)
            window.contentView = hosting
            hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
            hosting.layoutSubtreeIfNeeded()
            save(hosting, background: NSColor.windowBackgroundColor, to: "\(folder)/settings-overlay-\(mode).png")
        }

        // The Settings window, in an off-screen window so SwiftUI lays it out.
        for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            let hosting = NSHostingView(rootView: SettingsView(coreGroupSizes: profile.coreGroups.map(\.cores), chip: profile.chip,
                                                               updater: Updater(arguments: []), openUpdate: {}))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
                                  styleMask: [.titled], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: appearance)
            window.contentView = hosting
            hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
            hosting.layoutSubtreeIfNeeded()
            save(hosting, background: NSColor.windowBackgroundColor, to: "\(folder)/settings-\(mode).png")
        }

        let graph = [0.05, 0.08, 0.06, 0.1, 0.12, 0.2, 0.35, 0.5, 0.72, 0.95, 0.6, 0.3, 0.15, 0.1, 0.08, 0.06]
        let groups = [[0.12, 0.3, 0.05, 0.6, 0.9, 0.2], [0.02, 0.05, 0.1, 0.03, 0.74, 0.2, 0.05, 0.08, 0.02, 0.6, 0.1, 0.03]]
        let busy = [[0.95, 0.88, 0.97, 0.91, 0.76, 0.93], [0.82, 0.9, 0.64, 0.95, 0.71, 0.86, 0.92, 0.58, 0.88, 0.97, 0.69, 0.8]]
        let icons: [(String, NSImage)] = [
            ("icon-graph", IconRenderer.movingGraph(graph, plain: false)),
            ("icon-cores", IconRenderer.coreBars(groups, plain: false)),
            ("icon-cores-busy", IconRenderer.coreBars(busy, plain: false)),
            ("icon-network", IconRenderer.networkSpeeds(up: 85_000, down: 1_200_000, plain: false)),
            ("icon-network-plain", IconRenderer.networkSpeeds(up: 85_000, down: 1_200_000, plain: true)),
            ("icon-graph-network", IconRenderer.side(by: IconRenderer.movingGraph(graph, plain: false),
                                                      IconRenderer.networkSpeeds(up: 85_000, down: 1_200_000, plain: false),
                                                      plain: false)),
        ]
        for (name, image) in icons {
            for (suffix, appearance, background) in [("light", NSAppearance.Name.aqua, 0xe9ebef as UInt32),
                                                     ("dark", NSAppearance.Name.darkAqua, 0x1e1f22 as UInt32)] {
                let view = NSImageView(frame: NSRect(origin: .zero, size: NSSize(width: image.size.width + 8, height: 24)))
                view.image = image
                view.imageScaling = .scaleNone
                view.appearance = NSAppearance(named: appearance)
                save(view, background: NSColor(hex: background), to: "\(folder)/\(name)-\(suffix).png", scale: 6)
                // Without the menu bar behind it, to place on a picture (Scripts/readme-pictures.swift).
                save(view, to: "\(folder)/\(name)-\(suffix)-clear.png", scale: 4) { _ in }
            }
        }
        print("Rendered into \(folder)")
    }

    /// Menu pieces stacked the way the menu shows them.
    private static func stacked(_ pieces: [NSView]) -> NSView {
        let menu = FlippedView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width,
                                             height: pieces.reduce(0) { $0 + $1.frame.height }))
        var top: CGFloat = 0
        for piece in pieces {
            piece.frame.origin = NSPoint(x: 0, y: top)
            menu.addSubview(piece)
            top += piece.frame.height
        }
        return menu
    }

    /// A made-up graph for the `--render` pictures, for every range, ending at `GraphClock.now()`:
    /// each channel a wandering base with a few bursts (as `samplePattern`); `asleep` leaves part
    /// of it empty.
    private static func sampleGraph(_ channels: [(base: Double, wobble: Double, bursts: [(at: Double, height: Double, width: Double)])],
                                    asleep: ClosedRange<Double>? = nil) -> GraphSeries {
        GraphSeries.sample(channels: channels.count, end: GraphClock.now()) { fraction, channel in
            if let asleep, asleep.contains(fraction) { return nil }
            let shape = channels[channel], i = fraction * 59
            var value = shape.base + shape.wobble * (sin(i * 1.3) + 0.6 * sin(i * 0.37 + 1))
            for burst in shape.bursts {
                let distance = (fraction - burst.at) / burst.width
                value += burst.height * exp(-distance * distance)
            }
            return max(0, value)
        }
    }

    /// Made-up readings for the history graphs in the `--render` pictures (a fresh process has
    /// only a few seconds of its own): a gently wandering base with a few bursts.
    private static func samplePattern(_ count: Int, base: Double, wobble: Double,
                                      bursts: [(at: Double, height: Double, width: Double)]) -> [Double] {
        (0..<count).map { index in
            let x = Double(index) / Double(max(count - 1, 1))
            var value = base + wobble * (sin(Double(index) * 1.3) + 0.6 * sin(Double(index) * 0.37 + 1))
            for burst in bursts {
                let distance = (x - burst.at) / burst.width
                value += burst.height * exp(-distance * distance)
            }
            return max(0, value)
        }
    }

    /// A panel in light and dark, on a plain menu colour and over a colourful wallpaper seen
    /// through frosted glass (to judge how see-through the cards are).
    private static func renderPanel(_ panel: NSView, name: String, folder: String) {
        for (mode, appearance, menuColour) in [("light", NSAppearance.Name.aqua, 0xf4f4f6 as UInt32),
                                               ("dark", NSAppearance.Name.darkAqua, 0x232326 as UInt32)] {
            panel.appearance = NSAppearance(named: appearance)
            save(panel, background: NSColor(hex: menuColour), to: "\(folder)/\(name)-\(mode).png")
            save(panel, to: "\(folder)/\(name)-\(mode)-over-wallpaper.png") { rect in
                NSGradient(colors: [NSColor(hex: 0x2a6fd9), NSColor(hex: 0xa24bd6), NSColor(hex: 0xf08a3c)])?
                    .draw(in: rect, angle: -60)
                NSColor(hex: menuColour, alpha: 0.72).setFill()
                rect.fill()
            }
        }
    }

    private static func save(_ view: NSView, background: NSColor, to path: String, scale: CGFloat = 2) {
        save(view, to: path, scale: scale) { rect in
            background.setFill()
            rect.fill()
        }
    }

    private static func save(_ view: NSView, to path: String, scale: CGFloat = 2, background: (NSRect) -> Void) {
        let size = view.bounds.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            background(NSRect(origin: .zero, size: size))
        }
        NSGraphicsContext.restoreGraphicsState()
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}

/// A plain container whose y axis runs downward, for stacking menu pieces in `--render`.
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
