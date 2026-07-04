import Foundation

/// JSON 기반 세이브 시스템.
/// - 진행 세이브(`save_v1.json`): 씬 전환·퍼즐 해결·판결 시 오토세이브
/// - 메타 상태(`meta_v1.json`): 업적·경험한 엔딩 (새 게임과 무관하게 유지)
struct SaveManager {
    private static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private static var saveURL: URL { documents.appendingPathComponent("save_v1.json") }
    private static var metaURL: URL { documents.appendingPathComponent("meta_v1.json") }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    // MARK: - 진행 세이브

    static func loadSave() -> SaveState? {
        guard let data = try? Data(contentsOf: saveURL) else { return nil }
        return try? decoder.decode(SaveState.self, from: data)
    }

    @discardableResult
    static func write(_ state: SaveState) -> Bool {
        var stamped = state
        stamped.savedAt = .now
        guard let data = try? encoder.encode(stamped) else { return false }
        do {
            try data.write(to: saveURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func deleteSave() {
        try? FileManager.default.removeItem(at: saveURL)
    }

    static var hasSave: Bool {
        FileManager.default.fileExists(atPath: saveURL.path)
    }

    // MARK: - 메타 상태

    static func loadMeta() -> MetaState {
        guard let data = try? Data(contentsOf: metaURL),
              let meta = try? decoder.decode(MetaState.self, from: data)
        else { return MetaState() }
        return meta
    }

    @discardableResult
    static func write(_ meta: MetaState) -> Bool {
        guard let data = try? encoder.encode(meta) else { return false }
        do {
            try data.write(to: metaURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
