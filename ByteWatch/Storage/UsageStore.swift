import Foundation
import SQLite3

final class UsageStore {
    static let shared = UsageStore()

    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "solutions.kaleotech.bytewatch.store")

    private init() {
        openDatabase()
        migrate()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private var databaseURL: URL {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("ByteWatch", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("usage.sqlite")
    }

    private func openDatabase() {
        let path = databaseURL.path
        if sqlite3_open(path, &db) != SQLITE_OK {
            assertionFailure("Unable to open ByteWatch database at \(path)")
        }
        execute("PRAGMA journal_mode=WAL;")
        execute("PRAGMA foreign_keys=ON;")
    }

    private func migrate() {
        execute("""
        CREATE TABLE IF NOT EXISTS app_day_usage (
            day_key TEXT NOT NULL,
            process_key TEXT NOT NULL,
            display_name TEXT NOT NULL,
            bytes_in INTEGER NOT NULL DEFAULT 0,
            bytes_out INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL,
            PRIMARY KEY (day_key, process_key)
        );
        """)
        execute("""
        CREATE TABLE IF NOT EXISTS interface_day_usage (
            day_key TEXT NOT NULL PRIMARY KEY,
            bytes_in INTEGER NOT NULL DEFAULT 0,
            bytes_out INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL
        );
        """)
        execute("""
        CREATE INDEX IF NOT EXISTS idx_app_day_usage_day
        ON app_day_usage(day_key);
        """)
    }

    func addAppDelta(
        dayKey: String,
        processKey: String,
        displayName: String,
        bytesIn: Int64,
        bytesOut: Int64
    ) {
        guard bytesIn > 0 || bytesOut > 0 else { return }
        queue.sync {
            let sql = """
            INSERT INTO app_day_usage (day_key, process_key, display_name, bytes_in, bytes_out, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(day_key, process_key) DO UPDATE SET
                display_name = excluded.display_name,
                bytes_in = bytes_in + excluded.bytes_in,
                bytes_out = bytes_out + excluded.bytes_out,
                updated_at = excluded.updated_at;
            """
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
            bindText(statement, 1, dayKey)
            bindText(statement, 2, processKey)
            bindText(statement, 3, displayName)
            sqlite3_bind_int64(statement, 4, bytesIn)
            sqlite3_bind_int64(statement, 5, bytesOut)
            sqlite3_bind_double(statement, 6, Date().timeIntervalSince1970)
            sqlite3_step(statement)
        }
    }

    func addInterfaceDelta(dayKey: String, bytesIn: Int64, bytesOut: Int64) {
        guard bytesIn > 0 || bytesOut > 0 else { return }
        queue.sync {
            let sql = """
            INSERT INTO interface_day_usage (day_key, bytes_in, bytes_out, updated_at)
            VALUES (?, ?, ?, ?)
            ON CONFLICT(day_key) DO UPDATE SET
                bytes_in = bytes_in + excluded.bytes_in,
                bytes_out = bytes_out + excluded.bytes_out,
                updated_at = excluded.updated_at;
            """
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
            bindText(statement, 1, dayKey)
            sqlite3_bind_int64(statement, 2, bytesIn)
            sqlite3_bind_int64(statement, 3, bytesOut)
            sqlite3_bind_double(statement, 4, Date().timeIntervalSince1970)
            sqlite3_step(statement)
        }
    }

    func appUsage(for dayKey: String) -> [AppUsageRow] {
        queue.sync {
            let sql = """
            SELECT display_name,
                   SUM(bytes_in) AS bytes_in,
                   SUM(bytes_out) AS bytes_out
            FROM app_day_usage
            WHERE day_key = ?
            GROUP BY display_name
            ORDER BY (SUM(bytes_in) + SUM(bytes_out)) DESC;
            """
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
            bindText(statement, 1, dayKey)

            var rows: [AppUsageRow] = []
            while sqlite3_step(statement) == SQLITE_ROW {
                let displayName = stringColumn(statement, 0)
                let bytesIn = sqlite3_column_int64(statement, 1)
                let bytesOut = sqlite3_column_int64(statement, 2)
                rows.append(
                    AppUsageRow(
                        processKey: displayName.lowercased(),
                        displayName: displayName,
                        bytesIn: bytesIn,
                        bytesOut: bytesOut
                    )
                )
            }
            return rows
        }
    }

    func daySummary(for dayKey: String) -> DayUsageSummary {
        queue.sync {
            let appSQL = """
            SELECT COALESCE(SUM(bytes_in), 0), COALESCE(SUM(bytes_out), 0)
            FROM app_day_usage WHERE day_key = ?;
            """
            var appIn: Int64 = 0
            var appOut: Int64 = 0
            var statement: OpaquePointer?
            if sqlite3_prepare_v2(db, appSQL, -1, &statement, nil) == SQLITE_OK {
                bindText(statement, 1, dayKey)
                if sqlite3_step(statement) == SQLITE_ROW {
                    appIn = sqlite3_column_int64(statement, 0)
                    appOut = sqlite3_column_int64(statement, 1)
                }
            }
            sqlite3_finalize(statement)

            let ifaceSQL = """
            SELECT COALESCE(bytes_in, 0), COALESCE(bytes_out, 0)
            FROM interface_day_usage WHERE day_key = ?;
            """
            var ifaceIn: Int64 = 0
            var ifaceOut: Int64 = 0
            var ifaceStatement: OpaquePointer?
            if sqlite3_prepare_v2(db, ifaceSQL, -1, &ifaceStatement, nil) == SQLITE_OK {
                bindText(ifaceStatement, 1, dayKey)
                if sqlite3_step(ifaceStatement) == SQLITE_ROW {
                    ifaceIn = sqlite3_column_int64(ifaceStatement, 0)
                    ifaceOut = sqlite3_column_int64(ifaceStatement, 1)
                }
            }
            sqlite3_finalize(ifaceStatement)

            return DayUsageSummary(
                dayKey: dayKey,
                bytesIn: appIn,
                bytesOut: appOut,
                interfaceBytesIn: ifaceIn,
                interfaceBytesOut: ifaceOut
            )
        }
    }

    func recentDaySummaries(limit: Int = 30) -> [DayUsageSummary] {
        queue.sync {
            let sql = """
            SELECT day_key FROM (
                SELECT day_key FROM app_day_usage
                UNION
                SELECT day_key FROM interface_day_usage
            )
            ORDER BY day_key DESC
            LIMIT ?;
            """
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
            sqlite3_bind_int(statement, 1, Int32(limit))

            var keys: [String] = []
            while sqlite3_step(statement) == SQLITE_ROW {
                keys.append(stringColumn(statement, 0))
            }
            return keys.map { daySummaryUnlocked(for: $0) }
        }
    }

    func exportCSV(for dayKey: String) -> String {
        let rows = appUsage(for: dayKey)
        var lines = ["day,process_key,display_name,bytes_in,bytes_out,total_bytes"]
        for row in rows {
            let escapedName = row.displayName.replacingOccurrences(of: "\"", with: "\"\"")
            lines.append(
                "\(dayKey),\"\(row.processKey)\",\"\(escapedName)\",\(row.bytesIn),\(row.bytesOut),\(row.totalBytes)"
            )
        }
        let summary = daySummary(for: dayKey)
        lines.append(
            "\(dayKey),\"__interface__\",\"All Interfaces\",\(summary.interfaceBytesIn),\(summary.interfaceBytesOut),\(summary.interfaceTotalBytes)"
        )
        return lines.joined(separator: "\n") + "\n"
    }

    private func daySummaryUnlocked(for dayKey: String) -> DayUsageSummary {
        // Caller must already be on queue.
        let appSQL = """
        SELECT COALESCE(SUM(bytes_in), 0), COALESCE(SUM(bytes_out), 0)
        FROM app_day_usage WHERE day_key = ?;
        """
        var appIn: Int64 = 0
        var appOut: Int64 = 0
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, appSQL, -1, &statement, nil) == SQLITE_OK {
            bindText(statement, 1, dayKey)
            if sqlite3_step(statement) == SQLITE_ROW {
                appIn = sqlite3_column_int64(statement, 0)
                appOut = sqlite3_column_int64(statement, 1)
            }
        }
        sqlite3_finalize(statement)

        let ifaceSQL = """
        SELECT COALESCE(bytes_in, 0), COALESCE(bytes_out, 0)
        FROM interface_day_usage WHERE day_key = ?;
        """
        var ifaceIn: Int64 = 0
        var ifaceOut: Int64 = 0
        var ifaceStatement: OpaquePointer?
        if sqlite3_prepare_v2(db, ifaceSQL, -1, &ifaceStatement, nil) == SQLITE_OK {
            bindText(ifaceStatement, 1, dayKey)
            if sqlite3_step(ifaceStatement) == SQLITE_ROW {
                ifaceIn = sqlite3_column_int64(ifaceStatement, 0)
                ifaceOut = sqlite3_column_int64(ifaceStatement, 1)
            }
        }
        sqlite3_finalize(ifaceStatement)

        return DayUsageSummary(
            dayKey: dayKey,
            bytesIn: appIn,
            bytesOut: appOut,
            interfaceBytesIn: ifaceIn,
            interfaceBytesOut: ifaceOut
        )
    }

    private func execute(_ sql: String) {
        var errorMessage: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errorMessage) != SQLITE_OK {
            if let errorMessage {
                let message = String(cString: errorMessage)
                sqlite3_free(errorMessage)
                assertionFailure("SQLite error: \(message)")
            }
        }
    }

    private func bindText(_ statement: OpaquePointer?, _ index: Int32, _ value: String) {
        sqlite3_bind_text(statement, index, value, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    }

    private func stringColumn(_ statement: OpaquePointer?, _ index: Int32) -> String {
        guard let cString = sqlite3_column_text(statement, index) else { return "" }
        return String(cString: cString)
    }
}
