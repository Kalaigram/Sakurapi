import Foundation
import SwiftData

@MainActor
final class DataStack {
    static let shared = DataStack()

    let modelContainer: ModelContainer
    let modelContext: ModelContext

    private init() {
        let schema = Schema([Expense.self, Budget.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .identifier("group.com.sakurapi.shared")
        )

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
            modelContext = ModelContext(modelContainer)
            modelContext.autosaveEnabled = true
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    func save() throws {
        try modelContext.save()
    }

    func delete(_ object: any PersistentModel) {
        modelContext.delete(object)
    }
}