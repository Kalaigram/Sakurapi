import SwiftUI
import PhotosUI
import Vision

struct ReceiptScanView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var cameraImage: UIImage?
    @State private var showingCamera = false
    @State private var showingPhotoPicker = false
    @State private var scanResult: ScanResult?
    @State private var isScanning = false
    @State private var showingResult = false
    @State private var scanError: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    headerSection

                    if let result = scanResult {
                        resultPreviewSection(result: result)
                    } else {
                        scanOptionsSection
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Scan Struk")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showingCamera) {
                CameraView(image: $cameraImage)
                    .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showingPhotoPicker, selection: $selectedPhoto, matching: .images)
            .onChange(of: cameraImage) { _, newImage in
                if let image = newImage {
                    scanReceipt(image)
                }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        scanReceipt(image)
                    }
                }
            }
            .alert("Error", isPresented: .constant(scanError != nil)) {
                Button("OK") { scanError = nil }
            } message: {
                Text(scanError ?? "")
            }
        }
    }

    var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.text.viewfinder")
                .font(.system(size: 60))
                .foregroundStyle(.accent)
            Text("Scan struk belanja untuk mencatat pengeluaran otomatis")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 16)
    }

    var scanOptionsSection: some View {
        VStack(spacing: 16) {
            Button {
                showingCamera = true
            } label: {
                Label("Ambil Foto Struk", systemImage: "camera")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isScanning)

            Button {
                showingPhotoPicker = true
            } label: {
                Label("Pilih dari Galeri", systemImage: "photo.on.rectangle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.bordered)
            .disabled(isScanning)

            if isScanning {
                VStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Memindai struk...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)
            }
        }
    }

    func resultPreviewSection(result: ScanResult) -> some View {
        VStack(spacing: 16) {
            if let imageData = result.imageData, let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topTrailing) {
                        Button {
                            scanResult = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white, .gray)
                                .padding(8)
                        }
                    }
            }

            VStack(alignment: .leading, spacing: 12) {
                if let merchant = result.merchant {
                    InfoRow(label: "Merchant", value: merchant)
                }
                if let date = result.date {
                    InfoRow(label: "Tanggal", value: date.formatted(style: .medium))
                }
                if let total = result.total {
                    InfoRow(label: "Total", value: total.formattedIDR, isHighlighted: true)
                }
                if let items = result.items, !items.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Item:")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        ForEach(items.prefix(5)) { item in
                            HStack {
                                Text(item.name)
                                    .font(.caption)
                                Spacer()
                                Text(item.price.formattedIDR)
                                    .font(.caption.weight(.medium))
                            }
                        }
                        if items.count > 5 {
                            Text("... dan \(items.count - 5) item lagi")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

            HStack(spacing: 12) {
                Button("Scan Ulang") {
                    scanResult = nil
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)

                Button("Simpan") {
                    saveScannedExpense(result)
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
                .disabled(result.total == nil)
            }
        }
    }

    struct InfoRow: View {
        let label: String
        let value: String
        var isHighlighted: Bool = false

        var body: some View {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.subheadline.weight(isHighlighted ? .bold : .medium))
                    .foregroundStyle(isHighlighted ? .primary : .secondary)
            }
        }
    }

    private func scanReceipt(_ image: UIImage) {
        isScanning = true
        scanError = nil

        Task {
            do {
                let result = try await ReceiptOCRService.shared.recognizeText(from: image)
                await MainActor.run {
                    self.scanResult = result
                    self.isScanning = false
                }
            } catch {
                await MainActor.run {
                    self.scanError = error.localizedDescription
                    self.isScanning = false
                }
            }
        }
    }

    private func saveScannedExpense(_ result: ScanResult) {
        guard let total = result.total else { return }

        let expense = Expense(
            amount: total,
            category: .belanja,
            note: result.merchant,
            date: result.date ?? Date(),
            receiptImageData: result.imageData,
            scannedText: result.rawText
        )

        modelContext.insert(expense)
        do {
            try modelContext.save()
            scanResult = nil
        } catch {
            scanError = "Gagal menyimpan: \(error.localizedDescription)"
        }
    }
}

struct ScanResult {
    let imageData: Data?
    let rawText: String
    let merchant: String?
    let date: Date?
    let total: Decimal?
    let items: [ScannedItem]?
}

struct ScannedItem: Identifiable {
    let id = UUID()
    let name: String
    let price: Decimal
    let quantity: Int?
}

@MainActor
final class ReceiptOCRService {
    static let shared = ReceiptOCRService()

    private init() {}

    func recognizeText(from image: UIImage) async throws -> ScanResult {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["id-ID", "en-US"]
        request.minimumTextHeight = 0.01

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        guard let observations = request.results else {
            throw OCRError.noTextFound
        }

        let recognizedStrings = observations.compactMap { observation in
            observation.topCandidates(1).first?.string
        }

        let fullText = recognizedStrings.joined(separator: "\n")
        let parsed = parseReceiptText(fullText)

        return ScanResult(
            imageData: image.jpegData(compressionQuality: 0.8),
            rawText: fullText,
            merchant: parsed.merchant,
            date: parsed.date,
            total: parsed.total,
            items: parsed.items
        )
    }

    private func parseReceiptText(_ text: String) -> (merchant: String?, date: Date?, total: Decimal?, items: [ScannedItem]?) {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var merchant: String?
        var date: Date?
        var total: Decimal?
        var items: [ScannedItem] = []

        let totalKeywords = ["total", "grand total", "jumlah", "bayar", "amount"]
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "id_ID")
        dateFormatter.dateFormat = "dd/MM/yyyy"
        let dateFormatter2 = DateFormatter()
        dateFormatter2.locale = Locale(identifier: "id_ID")
        dateFormatter2.dateFormat = "dd-MM-yyyy"

        for (index, line) in lines.enumerated() {
            let lowerLine = line.lowercased()

            // Detect merchant (usually first meaningful line)
            if merchant == nil && index < 3 && line.count > 2 && !lowerLine.contains("total") && !lowerLine.contains("tanggal") {
                merchant = line
            }

            // Detect date
            if date == nil {
                if let parsedDate = dateFormatter.date(from: line) ?? dateFormatter2.date(from: line) {
                    date = parsedDate
                } else if let range = line.range(of: #"\d{2}/\d{2}/\d{4}"#, options: .regularExpression) {
                    let dateStr = String(line[range])
                    date = dateFormatter.date(from: dateStr)
                } else if let range = line.range(of: #"\d{2}-\d{2}-\d{4}"#, options: .regularExpression) {
                    let dateStr = String(line[range])
                    date = dateFormatter2.date(from: dateStr)
                }
            }

            // Detect total
            if total == nil {
                for keyword in totalKeywords {
                    if lowerLine.contains(keyword) {
                        let numbers = extractNumbers(from: line)
                        if let lastNumber = numbers.last {
                            total = lastNumber
                            break
                        }
                    }
                }
            }

            // Detect items (lines with price at end)
            if let item = parseItemLine(line) {
                items.append(item)
            }
        }

        // Fallback: if no total found, use largest number
        if total == nil {
            let allNumbers = lines.flatMap { extractNumbers(from: $0) }
            total = allNumbers.max()
        }

        return (merchant, date, total, items.isEmpty ? nil : items)
    }

    private func extractNumbers(from string: String) -> [Decimal] {
        let pattern = #"[\d.,]+"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: string.utf16.count)
        let matches = regex?.matches(in: string, options: [], range: range) ?? []

        return matches.compactMap { match in
            guard let range = Range(match.range(at: 0), in: string) else { return nil }
            let numberStr = String(string[range])
                .replacingOccurrences(of: ".", with: "")
                .replacingOccurrences(of: ",", with: ".")
            return Decimal(string: numberStr)
        }
    }

    private func parseItemLine(_ line: String) -> ScannedItem? {
        // Pattern: "Item Name    12,500" or "2x Item Name    25,000"
        let patterns = [
            #"^(.+?)\s+(\d+[.,]\d{3})(?:\s*$)"#,  // Name + price
            #"^(\d+)x?\s+(.+?)\s+(\d+[.,]\d{3})(?:\s*$)"#  // Qty x Name + price
        ]

        for pattern in patterns {
            let regex = try? NSRegularExpression(pattern: pattern)
            let range = NSRange(location: 0, length: line.utf16.count)
            if let match = regex?.firstMatch(in: line, options: [], range: range) {
                if match.numberOfRanges == 3 {
                    // Name + price
                    if let nameRange = Range(match.range(at: 1), in: line),
                       let priceRange = Range(match.range(at: 2), in: line) {
                        let name = String(line[nameRange]).trimmingCharacters(in: .whitespaces)
                        let priceStr = String(line[priceRange])
                            .replacingOccurrences(of: ".", with: "")
                            .replacingOccurrences(of: ",", with: ".")
                        if let price = Decimal(string: priceStr), !name.isEmpty, price > 0 {
                            return ScannedItem(name: name, price: price, quantity: 1)
                        }
                    }
                } else if match.numberOfRanges == 4 {
                    // Qty x Name + price
                    if let qtyRange = Range(match.range(at: 1), in: line),
                       let nameRange = Range(match.range(at: 2), in: line),
                       let priceRange = Range(match.range(at: 3), in: line) {
                        let qty = Int(String(line[qtyRange])) ?? 1
                        let name = String(line[nameRange]).trimmingCharacters(in: .whitespaces)
                        let priceStr = String(line[priceRange])
                            .replacingOccurrences(of: ".", with: "")
                            .replacingOccurrences(of: ",", with: ".")
                        if let price = Decimal(string: priceStr), !name.isEmpty, price > 0 {
                            return ScannedItem(name: name, price: price, quantity: qty)
                        }
                    }
                }
            }
        }
        return nil
    }
}

enum OCRError: LocalizedError {
    case invalidImage
    case noTextFound
    case parsingFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "Gambar tidak valid"
        case .noTextFound: return "Tidak ada teks terdeteksi"
        case .parsingFailed: return "Gagal memproses teks"
        }
    }
}

struct CameraView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView

        init(_ parent: CameraView) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.image = image
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    ReceiptScanView()
        .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}