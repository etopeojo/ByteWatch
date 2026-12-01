import Combine
import Foundation

@MainActor
final class TrafficMonitor: ObservableObject {
    @Published private(set) var rates = LiveRates()
    @Published private(set) var todayApps: [AppUsageRow] = []
    @Published private(set) var todaySummary = DayUsageSummary(
        dayKey: DayKey.make(),
        bytesIn: 0,
        bytesOut: 0,
        interfaceBytesIn: 0,
        interfaceBytesOut: 0
    )
    @Published private(set) var history: [DayUsageSummary] = []
    @Published private(set) var selectedHistoryDay: String = DayKey.make()
    @Published private(set) var selectedHistoryApps: [AppUsageRow] = []
    @Published private(set) var isSampling = false
    @Published var showOnboarding = false

    private let store = UsageStore.shared
    private var timer: Timer?
    private var previousProcesses: [String: (inn: UInt64, out: UInt64)] = [:]
    private var previousInterfaceIn: UInt64?
    private var previousInterfaceOut: UInt64?
    private var lastSampleAt: Date?
    private var panelVisible = false

    private let backgroundSampleInterval: TimeInterval = 3
    private let panelSampleInterval: TimeInterval = 1

    private var sampleInterval: TimeInterval {
        panelVisible ? panelSampleInterval : backgroundSampleInterval
    }

    init() {
        refreshFromStore()
        maybePresentOnboarding()
    }

    func start() {
        guard timer == nil else { return }
        isSampling = true
        scheduleTimer()
        tick()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isSampling = false
    }

    func setPanelVisible(_ visible: Bool) {
        guard panelVisible != visible else { return }
        panelVisible = visible
        guard isSampling else { return }
        scheduleTimer()
        if visible {
            tick()
        }
    }

    private func scheduleTimer() {
        timer?.invalidate()
        let interval = sampleInterval
        let newTimer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        newTimer.tolerance = min(0.2, interval * 0.2)
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    func refreshFromStore() {
        let today = DayKey.make()
        todayApps = store.appUsage(for: today)
        todaySummary = store.daySummary(for: today)
        rates.todayBytesIn = todaySummary.interfaceBytesIn > 0
            ? todaySummary.interfaceBytesIn
            : todaySummary.bytesIn
        rates.todayBytesOut = todaySummary.interfaceBytesOut > 0
            ? todaySummary.interfaceBytesOut
            : todaySummary.bytesOut
        history = store.recentDaySummaries(limit: 60)
        if history.isEmpty {
            selectedHistoryDay = today
        } else if !history.contains(where: { $0.dayKey == selectedHistoryDay }) {
            selectedHistoryDay = history[0].dayKey
        }
        selectedHistoryApps = store.appUsage(for: selectedHistoryDay)
    }

    func selectHistoryDay(_ dayKey: String) {
        selectedHistoryDay = dayKey
        selectedHistoryApps = store.appUsage(for: dayKey)
    }

    func exportSelectedDayCSV() -> String {
        store.exportCSV(for: selectedHistoryDay)
    }

    func exportTodayCSV() -> String {
        store.exportCSV(for: DayKey.make())
    }

    func completeOnboarding(enableLaunchAtLogin: Bool) {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set(enableLaunchAtLogin, forKey: "wantsLaunchAtLogin")
        if enableLaunchAtLogin {
            _ = LaunchAtLoginManager.setEnabled(true)
        }
        showOnboarding = false
    }

    private func maybePresentOnboarding() {
        let completed = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        showOnboarding = !completed
        if completed {
            let wants = UserDefaults.standard.object(forKey: "wantsLaunchAtLogin") as? Bool ?? true
            if wants && !LaunchAtLoginManager.isEnabled {
                _ = LaunchAtLoginManager.setEnabled(true)
            }
        }
    }

    private func tick() {
        let dayKey = DayKey.make()
        let now = Date()
        let elapsed = lastSampleAt.map { now.timeIntervalSince($0) } ?? sampleInterval
        lastSampleAt = now

        sampleInterfaces(dayKey: dayKey, elapsed: max(elapsed, 0.5))
        sampleProcesses(dayKey: dayKey)
        refreshFromStore()
    }

    private func sampleInterfaces(dayKey: String, elapsed: TimeInterval) {
        let snapshots = InterfaceCounter.snapshot()
        let totals = InterfaceCounter.combinedTotals(snapshots)

        if let previousIn = previousInterfaceIn, let previousOut = previousInterfaceOut {
            let deltaIn = saturatingDelta(current: totals.bytesIn, previous: previousIn)
            let deltaOut = saturatingDelta(current: totals.bytesOut, previous: previousOut)
            store.addInterfaceDelta(dayKey: dayKey, bytesIn: Int64(deltaIn), bytesOut: Int64(deltaOut))
            rates.downloadPerSecond = Double(deltaIn) / elapsed
            rates.uploadPerSecond = Double(deltaOut) / elapsed
        }

        previousInterfaceIn = totals.bytesIn
        previousInterfaceOut = totals.bytesOut
    }

    private func sampleProcesses(dayKey: String) {
        let samples = NettopSampler.sample()
        var next: [String: (inn: UInt64, out: UInt64)] = [:]

        for sample in samples {
            next[sample.processKey] = (sample.bytesIn, sample.bytesOut)
            guard let previous = previousProcesses[sample.processKey] else { continue }

            let deltaIn = saturatingDelta(current: sample.bytesIn, previous: previous.inn)
            let deltaOut = saturatingDelta(current: sample.bytesOut, previous: previous.out)
            store.addAppDelta(
                dayKey: dayKey,
                processKey: sample.processKey,
                displayName: sample.displayName,
                bytesIn: Int64(deltaIn),
                bytesOut: Int64(deltaOut)
            )
        }

        previousProcesses = next
    }

    private func saturatingDelta(current: UInt64, previous: UInt64) -> UInt64 {
        current >= previous ? current - previous : 0
    }
}
