import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Budget.categoryRawValue) private var budgets: [Budget]
    @State private var showingAddBudget = false
    @State private var showingExportSheet = false
    @State private var exportData: Data?
    @State private var showingDeleteAlert = false
    @AppStorage("currencyCode") private var currencyCode = "IDR"
    @AppStorage("defaultCategory") private var defaultCategoryRaw = Category.makanan.rawValue
    @AppStorage("weekStartsOnMonday") private var weekStartsOnMonday = true

    var defaultCategory: Category {
        get { Category(rawValue: defaultCategoryRaw) ?? .makanan }
        set { defaultCategoryRaw = newValue.rawValue }
    }

    var body: some View {
        List {
            Section("Umum") {
                Picker("Mata Uang", selection: $currencyCode) {
                    Text("IDR (Rp)").tag("IDR")
                    Text("USD ($)").tag("USD")
                }

                Picker("Kategori Default", selection: $defaultCategoryRaw) {
                    ForEach(Category.allCases) { category in
                        Label(category.rawValue, systemImage: category.icon).tag(category.rawValue)
                    }
                }

                Toggle("Minggu Dimulai Senin", isOn: $weekStartsOnMonday)
            }

            Section("Anggaran per Kategori") {
                if budgets.isEmpty {
                    ContentUnavailableView {
                        Label("Belum Ada Anggaran", systemImage: "target")
                    } description: {
                        Text("Setel batas pengeluaran per kategori untuk mendapatkan notifikasi")
                    } actions: {
                        Button("Tambah Anggaran") { showingAddBudget = true }
                            .buttonStyle(.borderedProminent)
                    }
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(budgets) { budget in
                        BudgetRowView(budget: budget)
                    }
                    .onDelete(perform: deleteBudgets)
                }

                Button {
                    showingAddBudget = true
                } label: {
                    Label("Tambah Anggaran", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Section("Data") {
                Button {
                    exportData()
                } label: {
                    Label("Ekspor Data (CSV)", systemImage: "square.and.arrow.up")
                }

                Button(role: .destructive) {
                    showingDeleteAlert = true
                } label: {
                    Label("Hapus Semua Data", systemImage: "trash")
                }
            }

            Section("Tentang") {
                HStack {
                    Text("Versi")
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(.secondary)
                }

                Link("Kebijakan Privasi", destination: URL(string: "https://sakurapi.app/privacy")!)
                Link("Syarat Penggunaan", destination: URL(string: "https://sakurapi.app/terms")!)

                NavigationLink("Bantuan & Dukungan") {
                    HelpView()
                }
            }
        }
        .navigationTitle("Pengaturan")
        .sheet(isPresented: $showingAddBudget) {
            NavigationStack {
                AddEditBudgetView()
            }
        }
        .sheet(isPresented: $showingExportSheet) {
            if let data = exportData {
                ShareSheet(activityItems: [data])
            }
        }
        .alert("Hapus Semua Data?", isPresented: $showingDeleteAlert) {
            Button("Batal", role: .cancel) { }
            Button("Hapus", role: .destructive) { deleteAllData() }
        } message: {
            Text("Tindakan ini tidak dapat dibatalkan. Semua pengeluaran dan anggaran akan dihapus permanen.")
        }
    }

    private func exportData() {
        @Query(sort: \Expense.date, order: .reverse) var expenses: [Expense]

        var csv = "Tanggal,Kategori,Jumlah,Catatan\n"
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "id_ID")

        for expense in expenses {
            let dateStr = formatter.string(from: expense.date)
            let note = expense.note?.replacingOccurrences(of: ",", with: ";") ?? ""
            csv += "\(dateStr),\(expense.category.rawValue),\(expense.amount),\"\(note)\"\n"
        }

        exportData = csv.data(using: .utf8)
        showingExportSheet = true
    }

    private func deleteBudgets(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(budgets[index])
        }
        try? modelContext.save()
    }

    private func deleteAllData() {
        @Query var expenses: [Expense]
        @Query var budgets: [Budget]

        for expense in expenses {
            modelContext.delete(expense)
        }
        for budget in budgets {
            modelContext.delete(budget)
        }
        try? modelContext.save()
    }
}

struct BudgetRowView: View {
    @Environment(\.modelContext) private var modelContext
    let budget: Budget

    @State private var showingEdit = false
    @State private var spentAmount: Decimal = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: budget.category.icon)
                    .foregroundStyle(Color(budget.category.color))
                Text(budget.category.rawValue)
                    .font(.headline)
                Spacer()
                Text(budget.amount.formattedIDR)
                    .font(.subheadline.weight(.semibold))
            }

            ProgressView(value: budget.amount > 0 ? NSDecimalNumber(decimal: spentAmount / budget.amount).doubleValue : 0)
                .tint(progressColor)

            HStack {
                Text("Terpakai: \(spentAmount.formattedIDR)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Sisa: \(max(0, budget.amount - spentAmount).formattedIDR)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(progressColor)
            }
        }
        .padding(.vertical, 4)
        .onTapGesture { showingEdit = true }
        .sheet(isPresented: $showingEdit) {
            NavigationStack {
                AddEditBudgetView(budgetToEdit: budget)
            }
        }
        .task {
            await calculateSpent()
        }
    }

    var progressColor: Color {
        let ratio = budget.amount > 0 ? (NSDecimalNumber(decimal: spentAmount / budget.amount).doubleValue) : 0
        if ratio >= 1 { return .red }
        if ratio >= 0.8 { return .orange }
        return .green
    }

    private func calculateSpent() async {
        let now = Date()
        let calendar = Calendar.current
        let startDate: Date
        let endDate: Date

        switch budget.period {
        case .weekly:
            startDate = now.startOfWeek
            endDate = now.endOfWeek
        case .monthly:
            startDate = now.startOfMonth
            endDate = now.endOfMonth
        case .yearly:
            startDate = calendar.date(from: calendar.dateComponents([.year], from: now)) ?? now
            endDate = calendar.date(byAdding: .year, value: 1, to: startDate)?.addingTimeInterval(-1) ?? now
        }

        let predicate = #Predicate<Expense> { expense in
            expense.categoryRawValue == budget.category.rawValue &&
            expense.date >= startDate && expense.date <= endDate
        }
        let descriptor = FetchDescriptor<Expense>(predicate: predicate)

        do {
            let expenses = try modelContext.fetch(descriptor)
            spentAmount = expenses.reduce(0) { $0 + $1.amount }
        } catch {
            spentAmount = 0
        }
    }
}

struct AddEditBudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let budgetToEdit: Budget?

    @State private var selectedCategory: Category = .makanan
    @State private var amount: String = ""
    @State private var selectedPeriod: BudgetPeriod = .monthly

    private var isEditing: Bool { budgetToEdit != nil }
    private var isValid: Bool { Decimal(string: amount) != nil }

    init(budgetToEdit: Budget? = nil) {
        self.budgetToEdit = budgetToEdit
        if let budget = budgetToEdit {
            _selectedCategory = State(initialValue: budget.category)
            _amount = State(initialValue: "\(budget.amount)")
            _selectedPeriod = State(initialValue: budget.period)
        }
    }

    var body: some View {
        Form {
            Section("Kategori") {
                Picker("Kategori", selection: $selectedCategory) {
                    ForEach(Category.allCases) { category in
                        Label(category.rawValue, systemImage: category.icon).tag(category)
                    }
                }
                .pickerStyle(.navigationLink)
            }

            Section("Jumlah Anggaran") {
                HStack {
                    Text("Rp")
                    TextField("0", text: $amount)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Periode") {
                Picker("Periode", selection: $selectedPeriod) {
                    ForEach(BudgetPeriod.allCases) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.segmented)
            }

            if isEditing {
                Section {
                    Button(role: .destructive) {
                        deleteBudget()
                    } label: {
                        Text("Hapus Anggaran")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .navigationTitle(isEditing ? "Edit Anggaran" : "Tambah Anggaran")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Batal") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(isEditing ? "Simpan" : "Tambah") {
                    saveBudget()
                }
                .disabled(!isValid)
            }
        }
    }

    private func saveBudget() {
        guard let amountValue = Decimal(string: amount), amountValue > 0 else { return }

        if let budget = budgetToEdit {
            budget.category = selectedCategory
            budget.amount = amountValue
            budget.period = selectedPeriod
            budget.updatedAt = Date()
        } else {
            let newBudget = Budget(
                category: selectedCategory,
                amount: amountValue,
                period: selectedPeriod
            )
            modelContext.insert(newBudget)
        }

        try? modelContext.save()
        dismiss()
    }

    private func deleteBudget() {
        if let budget = budgetToEdit {
            modelContext.delete(budget)
            try? modelContext.save()
            dismiss()
        }
    }
}

struct HelpView: View {
    var body: some View {
        List {
            Section("Cara Penggunaan") {
                HelpRow(icon: "plus.circle", title: "Tambah Pengeluaran", description: "Tekan tombol + di tab Pengeluaran untuk mencatat pengeluaran baru")
                HelpRow(icon: "doc.text.viewfinder", title: "Scan Struk", description: "Gunakan kamera atau pilih foto dari galeri untuk memindai struk belanja otomatis")
                HelpRow(icon: "chart.pie", title: "Lihat Statistik", description: "Tab Statistik menampilkan tren harian dan rincian per kategori")
                HelpRow(icon: "target", title: "Set Anggaran", description: "Di Pengaturan, tetapkan batas pengeluaran per kategori per minggu/bulan/tahun")
            }

            Section("Widget") {
                HelpRow(icon: "square.grid.2x2", title: "Widget Interaktif", description: "Tambahkan widget SakuRapi ke Home Screen untuk mencatat pengeluaran cepat tanpa buka aplikasi")
                HelpRow(icon: "arrow.down.square", title: "Cara Pasang Widget", description: "Tekan lama Home Screen → + → Cari SakuRapi → Pilih ukuran → Tambah Widget")
            }

            Section("Tips") {
                HelpRow(icon: "lightbulb", title: "Catatan Otomatis", description: "Hasil scan struk otomatis mengisi merchant sebagai catatan")
                HelpRow(icon: "lightbulb", title: "Kategori Cerdas", description: "Aplikasi belajar dari kebiasaan Anda untuk menyarankan kategori")
            }
        }
        .navigationTitle("Bantuan")
    }
}

struct HelpRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.accent)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}