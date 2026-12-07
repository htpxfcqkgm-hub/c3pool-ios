import Foundation

// MARK: - 通用加载器

@MainActor
final class Loader<Value>: ObservableObject {
    @Published private(set) var value: Value?
    @Published private(set) var error: String?
    @Published private(set) var isLoading = false
    @Published private(set) var updatedAt: Date?

    var hasValue: Bool { value != nil }

    func load(_ work: @escaping () async throws -> Value) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let v = try await work()
            value = v
            error = nil
            updatedAt = Date()
        } catch let err {
            if err is CancellationError { return }
            if value == nil {
                if let le = err as? LocalizedError, let d = le.errorDescription {
                    error = d
                } else {
                    error = err.localizedDescription
                }
            }
        }
    }

    func reset() {
        value = nil
        error = nil
        updatedAt = nil
    }
}
