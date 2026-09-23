import Foundation

/// Debounces and coalesces recent-history writes so typing `12f to c` does not
/// produce junk entries for intermediate values like `1` and `12`.
@MainActor
final class DebouncedHistoryRecorder {
    private var task: Task<Void, Never>?
    private let delayNanoseconds: UInt64

    init(delaySeconds: Double = 1.0) {
        self.delayNanoseconds = UInt64(delaySeconds * 1_000_000_000)
    }

    func schedule(
        store: RecentConversionStore,
        query: String,
        result: String,
        restoreKind: RecentConversion.RestoreKind?,
        restoreData: [String: String]?
    ) {
        task?.cancel()
        task = Task { [delayNanoseconds] in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard !Task.isCancelled else { return }
            store.recordCoalesced(
                query: query,
                result: result,
                restoreKind: restoreKind,
                restoreData: restoreData
            )
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    func flush(
        store: RecentConversionStore,
        query: String,
        result: String,
        restoreKind: RecentConversion.RestoreKind?,
        restoreData: [String: String]?
    ) {
        task?.cancel()
        task = nil
        store.recordCoalesced(
            query: query,
            result: result,
            restoreKind: restoreKind,
            restoreData: restoreData
        )
    }
}
