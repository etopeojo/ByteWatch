import Foundation

struct ProcessTrafficSample {
    let processKey: String
    let displayName: String
    let bytesIn: UInt64
    let bytesOut: UInt64
}

enum NettopSampler {
    static func sample() -> [ProcessTrafficSample] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        process.arguments = ["-P", "-L", "1", "-J", "bytes_in,bytes_out"]

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return []
        }

        let data = stdout.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return [] }
        return parse(output: output)
    }

    static func parse(output: String) -> [ProcessTrafficSample] {
        var samples: [String: (name: String, inn: UInt64, out: UInt64)] = [:]

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = String(rawLine).trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix(",") || line.contains("bytes_in") {
                continue
            }

            // Example: "Google Chrome H.647,203658,26057"
            let parts = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 3,
                  let bytesIn = UInt64(parts[1]),
                  let bytesOut = UInt64(parts[2]) else {
                continue
            }

            let identity = parts[0]
            guard let dot = identity.lastIndex(of: ".") else { continue }
            let name = String(identity[..<dot])
            let pid = String(identity[identity.index(after: dot)...])
            guard !name.isEmpty, Int(pid) != nil else { continue }

            let key = normalizedKey(for: name)
            let display = friendlyName(for: name)
            let existing = samples[key] ?? (display, 0, 0)
            samples[key] = (display, existing.inn + bytesIn, existing.out + bytesOut)
        }

        return samples.map {
            ProcessTrafficSample(
                processKey: $0.key,
                displayName: $0.value.name,
                bytesIn: $0.value.inn,
                bytesOut: $0.value.out
            )
        }
    }

    private static func normalizedKey(for name: String) -> String {
        let cleaned = name
            .replacingOccurrences(of: " Helper (", with: " Helper")
            .replacingOccurrences(of: " Helper.", with: " Helper")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.lowercased()
    }

    private static func friendlyName(for name: String) -> String {
        if name.hasPrefix("Google Chrome") { return "Google Chrome" }
        if name.hasPrefix("Cursor Helper") { return "Cursor" }
        if name.hasPrefix("Microsoft Teams") || name == "MSTeams" { return "Microsoft Teams" }
        if name.hasPrefix("Grok Bot") { return "Grok Bot" }
        if name == "aria2c" || name.hasPrefix("Motrix") { return "Motrix / aria2c" }
        if name.hasPrefix("Warp") || name == "stable" { return "Warp" }
        return name
    }
}
