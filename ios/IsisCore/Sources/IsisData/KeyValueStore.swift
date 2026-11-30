import Foundation
import IsisDomain

/// Minimal persistence seam. Production uses a backup-excluded JSON file; tests
/// and previews use `InMemoryKeyValueStore`, so repository behaviour is verified
/// without a running app.
public protocol KeyValueStore: AnyObject {
    func contains(_ key: String) -> Bool
    func getString(_ key: String, defaultValue: String?) -> String?
    func putString(_ key: String, _ value: String)
    func getStringSet(_ key: String, defaultValue: Set<String>) -> Set<String>
    func putStringSet(_ key: String, _ value: Set<String>)
    func getBoolean(_ key: String, defaultValue: Bool) -> Bool
    func putBoolean(_ key: String, _ value: Bool)
    func getInt(_ key: String, defaultValue: Int) -> Int
    func putInt(_ key: String, _ value: Int)
    func remove(_ key: String)
}

/// Mirrors SharedPreferences semantics closely enough for repository behaviour:
/// missing keys return the caller's default and string sets are copied on read
/// and write.
public final class InMemoryKeyValueStore: KeyValueStore {
    private enum Value {
        case string(String)
        case stringSet(Set<String>)
        case boolean(Bool)
        case integer(Int)
    }

    private var values: [String: Value] = [:]

    public init() {}

    public func contains(_ key: String) -> Bool { values[key] != nil }

    public func getString(_ key: String, defaultValue: String?) -> String? {
        if case .string(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putString(_ key: String, _ value: String) { values[key] = .string(value) }

    public func getStringSet(_ key: String, defaultValue: Set<String>) -> Set<String> {
        if case .stringSet(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putStringSet(_ key: String, _ value: Set<String>) {
        values[key] = .stringSet(value)
    }

    public func getBoolean(_ key: String, defaultValue: Bool) -> Bool {
        if case .boolean(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putBoolean(_ key: String, _ value: Bool) { values[key] = .boolean(value) }

    public func getInt(_ key: String, defaultValue: Int) -> Int {
        if case .integer(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putInt(_ key: String, _ value: Int) { values[key] = .integer(value) }

    public func remove(_ key: String) { values[key] = nil }
}

/// File-backed store for the app. The file lives in Application Support and is
/// marked excluded from backup, matching the Android promise that regimen data
/// never leaves the device or a platform backup.
public final class FileKeyValueStore: KeyValueStore {
    private enum StoredValue: Codable {
        case string(String)
        case stringSet([String])
        case boolean(Bool)
        case integer(Int)
    }

    private let fileURL: URL
    private let lock = NSLock()
    private var values: [String: StoredValue]

    public init(fileURL: URL) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([String: StoredValue].self, from: data) {
            values = decoded
        } else {
            values = [:]
        }
        excludeFromBackup()
    }

    /// The default on-device location: Application Support/Isis/<file>.
    public static func defaultStore(
        fileName: String = "isis_regimen_prefs_v2.json",
        fileManager: FileManager = .default
    ) -> FileKeyValueStore {
        let base = (try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? fileManager.temporaryDirectory
        let directory = base.appendingPathComponent("Isis", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return FileKeyValueStore(fileURL: directory.appendingPathComponent(fileName))
    }

    public func contains(_ key: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return values[key] != nil
    }

    public func getString(_ key: String, defaultValue: String?) -> String? {
        lock.lock(); defer { lock.unlock() }
        if case .string(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putString(_ key: String, _ value: String) {
        write { $0[key] = .string(value) }
    }

    public func getStringSet(_ key: String, defaultValue: Set<String>) -> Set<String> {
        lock.lock(); defer { lock.unlock() }
        if case .stringSet(let value)? = values[key] { return Set(value) }
        return defaultValue
    }

    public func putStringSet(_ key: String, _ value: Set<String>) {
        write { $0[key] = .stringSet(value.sorted()) }
    }

    public func getBoolean(_ key: String, defaultValue: Bool) -> Bool {
        lock.lock(); defer { lock.unlock() }
        if case .boolean(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putBoolean(_ key: String, _ value: Bool) {
        write { $0[key] = .boolean(value) }
    }

    public func getInt(_ key: String, defaultValue: Int) -> Int {
        lock.lock(); defer { lock.unlock() }
        if case .integer(let value)? = values[key] { return value }
        return defaultValue
    }

    public func putInt(_ key: String, _ value: Int) {
        write { $0[key] = .integer(value) }
    }

    public func remove(_ key: String) {
        write { $0[key] = nil }
    }

    private func write(_ mutate: (inout [String: StoredValue]) -> Void) {
        lock.lock()
        defer { lock.unlock() }
        mutate(&values)
        guard let data = try? JSONEncoder().encode(values) else { return }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: fileURL, options: .atomic)
    }

    private func excludeFromBackup() {
        #if canImport(Darwin)
        var url = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        #endif
    }
}
