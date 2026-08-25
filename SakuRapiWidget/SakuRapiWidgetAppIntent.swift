import AppIntents
import WidgetKit

struct ConfigurationAppIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Konfigurasi"
    static var description: IntentDescription = "Pilih tampilan widget SakuRapi"

    @Parameter(title: "Tampilkan", default: .summary)
    var displayMode: DisplayMode

    enum DisplayMode: String, AppEnum {
        case summary = "Ringkasan"
        case quickAdd = "Catat Cepat"
        case recent = "Terbaru"

        static var typeDisplayRepresentation: TypeDisplayRepresentation = "Tampilan"
        static var caseDisplayRepresentations: [DisplayMode: DisplayRepresentation] = [
            .summary: "Ringkasan Total",
            .quickAdd: "Catat Cepat",
            .recent: "Transaksi Terbaru"
        ]
    }
}

struct AddExpenseAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Tambah Pengeluaran"
    static var description: IntentDescription = "Buka aplikasi untuk menambah pengeluaran"

    @Parameter(title: "Jumlah", default: 0)
    var amount: Double

    @Parameter(title: "Kategori", default: .makanan)
    var category: CategoryAppEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Tambah \(\.$amount) untuk \(\.$category)")
    }

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

struct CategoryAppEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Kategori"
    static var defaultQuery = CategoryQuery()

    let id: String
    let name: String
    let icon: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: icon))
    }

    static var allCases: [CategoryAppEntity] = Category.allCases.map { category in
        CategoryAppEntity(id: category.rawValue, name: category.rawValue, icon: category.icon)
    }
}

struct CategoryQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [CategoryAppEntity] {
        CategoryAppEntity.allCases.filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [CategoryAppEntity] {
        CategoryAppEntity.allCases
    }
}