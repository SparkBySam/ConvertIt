import Foundation

struct RecentConversion: Codable, Identifiable, Equatable {
    enum RestoreKind: String, Codable {
        case quick
        case unit
        case percentage
        case tip
        case timeZone
        case currency
    }

    let id: UUID
    let query: String
    let result: String
    let recordedAt: Date
    let restoreKind: RestoreKind?
    let restoreData: [String: String]?

    init(
        id: UUID = UUID(),
        query: String,
        result: String,
        recordedAt: Date = Date(),
        restoreKind: RestoreKind? = nil,
        restoreData: [String: String]? = nil
    ) {
        self.id = id
        self.query = query
        self.result = result
        self.recordedAt = recordedAt
        self.restoreKind = restoreKind
        self.restoreData = restoreData
    }
}

@Observable
final class RecentConversionStore {
    static let limit = 10

    private enum Keys {
        static let history = "recentConversions"
    }

    private(set) var items: [RecentConversion] = []
    /// Bumped when the user has done enough conversions to be asked for a rating.
    private(set) var reviewRequestToken = 0

    init() {
        load()
    }

    func record(
        query: String,
        result: String,
        restoreKind: RecentConversion.RestoreKind? = nil,
        restoreData: [String: String]? = nil
    ) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedResult = result.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty, !trimmedResult.isEmpty, trimmedResult != "—" else { return }

        if let first = items.first,
           first.query == trimmedQuery,
           first.result == trimmedResult,
           first.restoreKind == restoreKind,
           first.restoreData == restoreData {
            return
        }

        items.removeAll { $0.query == trimmedQuery && $0.result == trimmedResult }
        items.insert(
            RecentConversion(
                query: trimmedQuery,
                result: trimmedResult,
                restoreKind: restoreKind,
                restoreData: restoreData
            ),
            at: 0
        )

        if items.count > Self.limit {
            items = Array(items.prefix(Self.limit))
        }

        save()

        if ReviewPrompt.registerConversion() {
            reviewRequestToken += 1
        }
    }

    /// Like `record`, but replaces the newest item when it looks like the same
    /// in-progress conversion being refined (e.g. typing `1` → `12` → `12f to c`).
    func recordCoalesced(
        query: String,
        result: String,
        restoreKind: RecentConversion.RestoreKind? = nil,
        restoreData: [String: String]? = nil,
        coalesceWindow: TimeInterval = 5
    ) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedResult = result.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty, !trimmedResult.isEmpty, trimmedResult != "—" else { return }

        if let first = items.first,
           first.restoreKind == restoreKind,
           Date().timeIntervalSince(first.recordedAt) <= coalesceWindow,
           shouldCoalesce(previous: first, newQuery: trimmedQuery, newData: restoreData) {
            items[0] = RecentConversion(
                id: first.id,
                query: trimmedQuery,
                result: trimmedResult,
                recordedAt: Date(),
                restoreKind: restoreKind,
                restoreData: restoreData
            )
            // Drop any older duplicates of the new query/result pair.
            if items.count > 1 {
                items = [items[0]] + items.dropFirst().filter {
                    !($0.query == trimmedQuery && $0.result == trimmedResult)
                }
            }
            if items.count > Self.limit {
                items = Array(items.prefix(Self.limit))
            }
            save()
            return
        }

        record(
            query: trimmedQuery,
            result: trimmedResult,
            restoreKind: restoreKind,
            restoreData: restoreData
        )
    }

    private func shouldCoalesce(
        previous: RecentConversion,
        newQuery: String,
        newData: [String: String]?
    ) -> Bool {
        let prev = previous.query.lowercased()
        let next = newQuery.lowercased()
        if next.hasPrefix(prev) || prev.hasPrefix(next) {
            return true
        }
        // Guided value edits share the same unit pair / category shape.
        if let prevData = previous.restoreData, let newData {
            let keys = ["category", "from", "to", "mode", "fromTZ", "toTZ"]
            let sameShape = keys.allSatisfy { key in
                prevData[key] == newData[key] || (prevData[key] == nil && newData[key] == nil)
            }
            if sameShape { return true }
        }
        return false
    }

    func clear() {
        items = []
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Keys.history),
              let decoded = try? JSONDecoder().decode([RecentConversion].self, from: data) else {
            return
        }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: Keys.history)
    }
}
