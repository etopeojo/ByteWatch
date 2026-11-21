import Foundation

struct AppUsageRow: Identifiable, Hashable {
    var id: String { processKey }
    let processKey: String
    let displayName: String
    let bytesIn: Int64
    let bytesOut: Int64

    var totalBytes: Int64 { bytesIn + bytesOut }
}

struct DayUsageSummary: Identifiable, Hashable {
    var id: String { dayKey }
    let dayKey: String
    let bytesIn: Int64
    let bytesOut: Int64
    let interfaceBytesIn: Int64
    let interfaceBytesOut: Int64

    var totalBytes: Int64 { bytesIn + bytesOut }
    var interfaceTotalBytes: Int64 { interfaceBytesIn + interfaceBytesOut }
}

struct LiveRates {
    var downloadPerSecond: Double = 0
    var uploadPerSecond: Double = 0
    var todayBytesIn: Int64 = 0
    var todayBytesOut: Int64 = 0
}

enum ByteFormat {
    static func string(_ bytes: Int64) -> String {
        string(Double(bytes))
    }

    static func string(_ bytes: Double) -> String {
        let absBytes = abs(bytes)
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = absBytes
        var unitIndex = 0
        while value >= 1024 && unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        let formatted: String
        if unitIndex == 0 {
            formatted = String(format: "%.0f", value)
        } else if value >= 100 {
            formatted = String(format: "%.0f", value)
        } else if value >= 10 {
            formatted = String(format: "%.1f", value)
        } else {
            formatted = String(format: "%.2f", value)
        }
        let sign = bytes < 0 ? "-" : ""
        return "\(sign)\(formatted) \(units[unitIndex])"
    }

    static func rate(_ bytesPerSecond: Double) -> String {
        "\(string(bytesPerSecond))/s"
    }
}

enum DayKey {
    static func make(from date: Date = Date(), calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func date(from dayKey: String, calendar: Calendar = .current) -> Date? {
        let parts = dayKey.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        return calendar.date(from: components)
    }
}
