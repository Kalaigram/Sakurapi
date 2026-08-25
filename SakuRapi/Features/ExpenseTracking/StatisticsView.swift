import SwiftUI
import SwiftData
import Charts

struct StatisticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @State private var selectedPeriod: StatisticsPeriod = .month
    @State private var selectedCategory: Category?

    enum StatisticsPeriod: String, CaseIterable, Identifiable {
        case week = "Minggu Ini"
        case month = "Bulan Ini"
        case year = "Tahun Ini"
        var id: String { rawValue }

        var dateRange: ClosedRange<Date> {
            let now = Date()
            switch self {
            case .week: return now.startOfWeek...now.endOfWeek
            case .month: return now.startOfMonth...now.endOfMonth
            case .year:
                let calendar = Calendar.current
                let start = calendar.date(from: calendar.dateComponents([.year], from: now)) ?? now
                let end = calendar.date(byAdding: .year, value: 1, to: start)?.addingTimeInterval(-1) ?? now
                return start...end
            }
        }
    }

    var filteredExpenses: [Expense] {
        expenses.filter { selectedPeriod.dateRange.contains($0.date) }
    }

    var totalAmount: Decimal {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }

    var categoryTotals: [Category: Decimal] {
        Dictionary(grouping: filteredExpenses, by: \.category)
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
            .filter { $0.value > 0 }
    }

    var sortedCategories: [(Category, Decimal)] {
        categoryTotals.sorted { $0.value > $1.value }
    }

    var dailyTotals: [(Date, Decimal)] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredExpenses) { calendar.startOfDay(for: $0.date) }
        return grouped.map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.0 < $1.0 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                periodPicker

                totalCard

                if !filteredExpenses.isEmpty {
                    chartSection

                    categoryBreakdown
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .navigationTitle("Statistik")
        .background(Color(.systemGroupedBackground))
    }

    var periodPicker: some View {
        Picker("Periode", selection: $selectedPeriod) {
            ForEach(StatisticsPeriod.allCases) { period in
                Text(period.rawValue).tag(period)
            }
        }
        .pickerStyle(.segmented)
    }

    var totalCard: some View {
        VStack(spacing: 8) {
            Text("Total Pengeluaran")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(totalAmount.formattedIDR)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text("\(filteredExpenses.count) transaksi")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    var chartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tren Harian")
                .font(.headline)

            Chart(dailyTotals, id: \.0) { item in
                BarMark(
                    x: .value("Tanggal", item.0, unit: .day),
                    y: .value("Jumlah", NSDecimalNumber(decimal: item.1).doubleValue)
                )
                .foregroundStyle(Color.accentColor.gradient)
                .cornerRadius(4)
            }
            .frame(height: 200)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: max(1, dailyTotals.count / 5))) { value in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let doubleValue = value.as(Double.self) {
                            Text(Decimal(doubleValue).formattedIDR)
                                .font(.caption2)
                        }
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    var categoryBreakdown: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Per Kategori")
                .font(.headline)

            if #available(iOS 17.0, *) {
                Chart(sortedCategories, id: \.0) { category, amount in
                    SectorMark(
                        angle: .value("Jumlah", NSDecimalNumber(decimal: amount).doubleValue),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .foregroundStyle(Color(category.color))
                    .cornerRadius(4)
                    .opacity(selectedCategory == category || selectedCategory == nil ? 1 : 0.4)
                }
                .frame(height: 200)
                .chartAngleSelection(value: $selectedCategory)
                .chartLegend(position: .bottom, alignment: .center, spacing: 16) {
                    ForEach(sortedCategories, id: \.0) { category, amount in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Color(category.color))
                                .frame(width: 10, height: 10)
                            Text(category.rawValue)
                                .font(.caption)
                            Text(amount.formattedIDR)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                ForEach(sortedCategories, id: \.0) { category, amount in
                    categoryRow(category: category, amount: amount)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    func categoryRow(category: Category, amount: Decimal) -> some View {
        let percentage = totalAmount > 0 ? (NSDecimalNumber(decimal: amount) / NSDecimalNumber(decimal: totalAmount)).doubleValue : 0

        return HStack(spacing: 12) {
            Image(systemName: category.icon)
                .font(.title3)
                .foregroundStyle(Color(category.color))
                .frame(width: 36, height: 36)
                .background(Color(category.color).opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(category.rawValue)
                    .font(.subheadline.weight(.medium))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(category.color).opacity(0.2))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(category.color))
                            .frame(width: geo.size.width * percentage)
                    }
                }
                .frame(height: 4)
            }

            Text(amount.formattedIDR)
                .font(.subheadline.weight(.semibold))
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }

    var emptyStateView: some View {
        ContentUnavailableView {
            Label("Belum Ada Data", systemImage: "chart.bar")
        } description: {
            Text("Tambahkan pengeluaran untuk melihat statistik")
        } actions: {
            Button("Tambah Pengeluaran") {
                // Navigate to expense list - handled by tab selection
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
    }
}

#Preview {
    NavigationStack {
        StatisticsView()
    }
    .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}