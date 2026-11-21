import Darwin
import Foundation

struct InterfaceSnapshot {
    let name: String
    let bytesIn: UInt64
    let bytesOut: UInt64
}

enum InterfaceCounter {
    /// Primary data interfaces: Wi‑Fi (en0) and common Ethernet/Thunderbolt adapters.
    private static let trackedPrefixes = ["en"]

    static func snapshot() -> [InterfaceSnapshot] {
        var addressList: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addressList) == 0, let first = addressList else {
            return []
        }
        defer { freeifaddrs(addressList) }

        var totals: [String: (in: UInt64, out: UInt64)] = [:]
        var pointer: UnsafeMutablePointer<ifaddrs>? = first

        while let current = pointer {
            defer { pointer = current.pointee.ifa_next }

            let name = String(cString: current.pointee.ifa_name)
            guard trackedPrefixes.contains(where: { name.hasPrefix($0) }) else { continue }
            guard let addr = current.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK) else {
                continue
            }

            let data = unsafeBitCast(current.pointee.ifa_data, to: UnsafeMutablePointer<if_data>?.self)
            guard let data else { continue }

            let existing = totals[name] ?? (0, 0)
            totals[name] = (
                existing.in + UInt64(data.pointee.ifi_ibytes),
                existing.out + UInt64(data.pointee.ifi_obytes)
            )
        }

        return totals
            .map { InterfaceSnapshot(name: $0.key, bytesIn: $0.value.in, bytesOut: $0.value.out) }
            .sorted { $0.name < $1.name }
    }

    static func combinedTotals(_ snapshots: [InterfaceSnapshot]) -> (bytesIn: UInt64, bytesOut: UInt64) {
        snapshots.reduce(into: (UInt64(0), UInt64(0))) { partial, item in
            partial.0 += item.bytesIn
            partial.1 += item.bytesOut
        }
    }
}
