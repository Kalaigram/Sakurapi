import SwiftUI
import SwiftData
import PhotosUI

struct AddEditExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let expenseToEdit: Expense?

    @State private var amount: String = ""
    @State private var selectedCategory: Category = .makanan
    @State private var note: String = ""
    @State private var date: Date = Date()
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var receiptImageData: Data?
    @State private var showingCategoryPicker = false
    @State private var showingDatePicker = false

    private var isEditing: Bool { expenseToEdit != nil }
    private var isValidAmount: Bool {
        guard let value = Decimal(string: amount), value > 0 else { return false }
        return true
    }

    init(expenseToEdit: Expense? = nil) {
        self.expenseToEdit = expenseToEdit
        if let expense = expenseToEdit {
            _amount = State(initialValue: "\(expense.amount)")
            _selectedCategory = State(initialValue: expense.category)
            _note = State(initialValue: expense.note ?? "")
            _date = State(initialValue: expense.date)
            _receiptImageData = State(initialValue: expense.receiptImageData)
        }
    }

    var body: some View {
        Form {
            Section("Jumlah") {
                HStack {
                    Text("Rp")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("0", text: $amount)
                        .font(.title2.weight(.medium))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Kategori") {
                Button {
                    showingCategoryPicker = true
                } label: {
                    HStack {
                        Image(systemName: selectedCategory.icon)
                            .foregroundStyle(Color(selectedCategory.color))
                        Text(selectedCategory.rawValue)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Section("Catatan (Opsional)") {
                TextField("Tambah catatan...", text: $note, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section("Tanggal") {
                Button {
                    showingDatePicker = true
                } label: {
                    HStack {
                        Text(date.formatted(style: .full))
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "calendar")
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Section("Foto Struk (Opsional)") {
                if let receiptImageData, let uiImage = UIImage(data: receiptImageData) {
                    HStack {
                        Spacer()
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        Spacer()
                    }
                }
                PhotosPicker(selection: $selectedPhoto, matching: .images, photoLibrary: .shared()) {
                    Label(receiptImageData == nil ? "Pilih Foto Struk" : "Ganti Foto", systemImage: "photo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            if isEditing {
                Section {
                    Button(role: .destructive) {
                        deleteExpense()
                    } label: {
                        Text("Hapus Pengeluaran")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .navigationTitle(isEditing ? "Edit Pengeluaran" : "Tambah Pengeluaran")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Batal") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(isEditing ? "Simpan" : "Tambah") {
                    saveExpense()
                }
                .disabled(!isValidAmount)
            }
        }
        .sheet(isPresented: $showingCategoryPicker) {
            CategoryPickerView(selectedCategory: $selectedCategory)
        }
        .sheet(isPresented: $showingDatePicker) {
            DatePickerSheetView(selectedDate: $date)
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    receiptImageData = data
                }
            }
        }
    }

    private func saveExpense() {
        guard let amountValue = Decimal(string: amount), amountValue > 0 else { return }

        if let expense = expenseToEdit {
            expense.amount = amountValue
            expense.category = selectedCategory
            expense.note = note.isEmpty ? nil : note
            expense.date = date
            expense.receiptImageData = receiptImageData
            expense.updatedAt = Date()
        } else {
            let newExpense = Expense(
                amount: amountValue,
                category: selectedCategory,
                note: note.isEmpty ? nil : note,
                date: date,
                receiptImageData: receiptImageData
            )
            modelContext.insert(newExpense)
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            print("Failed to save expense: \(error)")
        }
    }

    private func deleteExpense() {
        if let expense = expenseToEdit {
            modelContext.delete(expense)
            try? modelContext.save()
            dismiss()
        }
    }
}

struct CategoryPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCategory: Category

    var body: some View {
        NavigationStack {
            List {
                ForEach(Category.allCases) { category in
                    Button {
                        selectedCategory = category
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: category.icon)
                                .foregroundStyle(Color(category.color))
                                .frame(width: 28)
                            Text(category.rawValue)
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedCategory == category {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.accent)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Pilih Kategori")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct DatePickerSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date

    var body: some View {
        NavigationStack {
            DatePicker("Pilih Tanggal", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding()
                .navigationTitle("Tanggal")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Selesai") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    NavigationStack {
        AddEditExpenseView()
    }
    .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}