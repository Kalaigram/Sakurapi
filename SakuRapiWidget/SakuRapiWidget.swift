import WidgetKit
import SwiftUI
import SwiftData

@main
struct SakuRapiWidget: Widget {
    let kind: String = "SakuRapiWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            SakuRapiWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("SakuRapi")
        .description("Catat pengeluaran cepat & lihat ringkasan harian")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct Provider: AppIntentTimelineProvider {
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([Expense.self, Budget.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .identifier("group.com.sakurapi.shared")
        )
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create ModelContainer for widget: \(error)")
        }
    }

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), totalToday: 0, expenseCount: 0, recentExpenses: [])
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        let entry = await fetchEntry(configuration: configuration)
        return entry
    }

    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let entry = await fetchEntry(configuration: configuration)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }

    private func fetchEntry(configuration: ConfigurationAppIntent) async -> SimpleEntry {
        let context = ModelContext(modelContainer)
        let now = Date()
        let startOfDay = now.startOfDay
        let endOfDay = now.endOfDay

        let predicate = #Predicate<Expense> { expense in
            expense.date >= startOfDay && expense.date <= endOfDay
        }
        let descriptor = FetchDescriptor<Expense>(predicate: predicate, sortBy: [SortDescriptor(\.date, order: .reverse)])

        do {
            let expenses = try context.fetch(descriptor)
            let total = expenses.reduce(0) { $0 + $1.amount }
            return SimpleEntry(
                date: Date(),
                configuration: configuration,
                totalToday: total,
                expenseCount: expenses.count,
                recentExpenses: Array(expenses.prefix(3))
            )
        } catch {
            return SimpleEntry(date: Date(), configuration: configuration, totalToday: 0, expenseCount: 0, recentExpenses: [])
        }
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
    let totalToday: Decimal
    let expenseCount: Int
    let recentExpenses: [Expense]
}

struct SakuRapiWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: SimpleEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        case .systemLarge:
            LargeWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

struct SmallWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "banknote")
                    .font(.title2)
                    .foregroundStyle(.accent)
                Spacer()
                Text("Hari Ini")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(entry.totalToday.formattedIDR)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text("\(entry.expenseCount) transaksi")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Link(destination: URL(string: "sakurapi://add-expense")!) {
                Text("Tambah")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.accent, in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(.white)
            }
        }
        .padding()
    }
}

struct MediumWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "banknote")
                        .foregroundStyle(.accent)
                    Text("Pengeluaran Hari Ini")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(entry.totalToday.formattedIDR)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)

                Text("\(entry.expenseCount) transaksi")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Link(destination: URL(string: "sakurapi://add-expense")!) {
                    Label("Catat", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(.accent, in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.white)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Terbaru")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if entry.recentExpenses.isEmpty {
                    Text("Belum ada catatan")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ForEach(entry.recentExpenses) { expense in
                        HStack {
                            Image(systemName: expense.category.icon)
                                .font(.caption)
                                .foregroundStyle(Color(expense.category.color))
                                .frame(width: 20)
                            Text(expense.category.rawValue)
                                .font(.caption)
                                .lineLimit(1)
                            Spacer()
                            Text(expense.amount.formattedIDR)
                                .font(.caption.weight(.medium))
                        }
                        .padding(.vertical, 2)
                    }
                }

                Spacer()

                Link(destination: URL(string: "sakurapi://list")!) {
                    Text("Lihat Semua")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(.secondary.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding()
    }
}

struct LargeWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "banknote")
                            .foregroundStyle(.accent)
                        Text("Ringkasan Hari Ini")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(entry.totalToday.formattedIDR)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text("\(entry.expenseCount) transaksi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(spacing: 8) {
                    Link(destination: URL(string: "sakurapi://add-expense")!) {
                        Label("Catat Cepat", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(.accent, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(.white)
                    }

                    Link(destination: URL(string: "sakurapi://scan")!) {
                        Label("Scan Struk", systemImage: "doc.text.viewfinder")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(.secondary.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(.primary)
                    }
                }
                .frame(width: 140)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Pengeluaran Terbaru")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if entry.recentExpenses.isEmpty {
                    ContentUnavailableView {
                        Label("Belum Ada Catatan", systemImage: "list.bullet.rectangle")
                    } description: {
                        Text("Tambahkan pengeluaran pertama Anda")
                    }
                    .frame(maxWidth: .infinity, minHeight: 100)
                } else {
                    ForEach(entry.recentExpenses) { expense in
                        HStack {
                            Image(systemName: expense.category.icon)
                                .font(.subheadline)
                                .foregroundStyle(Color(expense.category.color))
                                .frame(width: 28, height: 28)
                                .background(Color(expense.category.color).opacity(0.15), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(expense.category.rawValue)
                                    .font(.subheadline.weight(.medium))
                                if let note = expense.note, !note.isEmpty {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }

                            Spacer()

                            Text(expense.amount.formattedIDR)
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            Link(destination: URL(string: "sakurapi://list")!) {
                Text("Buka Aplikasi")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.secondary.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
                    .foregroundStyle(.primary)
            }
        }
        .padding()
    }
}

#Preview("Small", as: .systemSmall) {
    SakuRapiWidget()
} timeline: {
    SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), totalToday: 150_000, expenseCount: 3, recentExpenses: [
        Expense(amount: 50_000, category: .makanan, note: "Makan siang", date: Date()),
        Expense(amount: 25_000, category: .transport, note: "Ojek", date: Date()),
        Expense(amount: 75_000, category: .belanja, note: "Minimarket", date: Date())
    ])
}

#Preview("Medium", as: .systemMedium) {
    SakuRapiWidget()
} timeline: {
    SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), totalToday: 150_000, expenseCount: 3, recentExpenses: [
        Expense(amount: 50_000, category: .makanan, note: "Makan siang", date: Date()),
        Expense(amount: 25_000, category: .transport, note: "Ojek", date: Date()),
        Expense(amount: 75_000, category: .belanja, note: "Minimarket", date: Date())
    ])
}

#Preview("Large", as: .systemLarge) {
    SakuRapiWidget()
} timeline: {
    SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), totalToday: 150_000, expenseCount: 3, recentExpenses: [
        Expense(amount: 50_000, category: .makanan, note: "Makan siang", date: Date()),
        Expense(amount: 25_000, category: .transport, note: "Ojek", date: Date()),
        Expense(amount: 75_000, category: .belanja, note: "Minimarket", date: Date())
    ])
}