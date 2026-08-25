import SwiftUI
import SwiftData

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @State private var showingAddExpense = false
    @State private var selectedFilter: ExpenseFilter = .all
    @State private var searchText = ""

    enum ExpenseFilter: String, CaseIterable, Identifiable {
        case all = "Semua"
        case today = "Hari Ini"
        case week = "Minggu Ini"
        case month = "Bulan Ini"
        var id: String { rawValue }
    }

    var filteredExpenses: [Expense] {
        let calendar = Calendar.current
        let now = Date()

        let filtered = expenses.filter { expense in
            switch selectedFilter {
            case .all: return true
            case .today: return calendar.isDateInToday(expense.date)
            case .week: return expense.date >= now.startOfWeek && expense.date <= now.endOfWeek
            case .month: return expense.date >= now.startOfMonth && expense.date <= now.endOfMonth
            }
        }

        if searchText.isEmpty { return filtered }
        return filtered.filter {
            $0.note?.localizedCaseInsensitiveContains(searchText) == true ||
            $0.category.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var groupedExpenses: [(Date, [Expense])] {
        let grouped = Dictionary(grouping: filteredExpenses) { Calendar.current.startOfDay(for: $0.date) }
        return grouped.sorted { $0.key > $1.key }.map { ($0.key, $0.value) }
    }

    var totalAmount: Decimal {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ZStack {
            if filteredExpenses.isEmpty {
                emptyStateView
            } else {
                List {
                    Section {
                        HStack {
                            Text("Total")
                                .font(.headline)
                            Spacer()
                            Text(totalAmount.formattedIDR)
                                .font(.headline)
                                .foregroundStyle(.primary)
                        }
                        .listRowBackground(Color.clear)
                    }

                    ForEach(groupedExpenses, id: \.0) { date, dayExpenses in
                        Section(header: Text(date.formatted(style: .medium))) {
                            ForEach(dayExpenses) { expense in
                                ExpenseRowView(expense: expense)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            deleteExpense(expense)
                                        } label: {
                                            Label("Hapus", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .searchable(text: $searchText, prompt: "Cari catatan...")
            }
        }
        .navigationTitle("Pengeluaran")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(ExpenseFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.menu)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddExpense = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                }
            }
        }
        .sheet(isPresented: $showingAddExpense) {
            NavigationStack {
                AddEditExpenseView()
            }
        }
    }

    var emptyStateView: some View {
        ContentUnavailableView {
            Label("Belum Ada Catatan", systemImage: "list.bullet.rectangle")
        } description: {
            Text("Tambahkan pengeluaran pertama Anda dengan menekan tombol +")
        } actions: {
            Button("Tambah Pengeluaran") { showingAddExpense = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private func deleteExpense(_ expense: Expense) {
        withAnimation {
            modelContext.delete(expense)
        }
    }
}

struct ExpenseRowView: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.icon)
                .font(.title3)
                .foregroundStyle(Color(expense.category.color))
                .frame(width: 36, height: 36)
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

            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.amount.formattedIDR)
                    .font(.subheadline.weight(.semibold))
                Text(expense.date.formattedRelative())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ExpenseListView()
        .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}