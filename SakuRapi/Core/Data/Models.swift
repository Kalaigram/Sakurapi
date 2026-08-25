import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID
    var amount: Decimal
    var categoryRawValue: String
    var note: String?
    var date: Date
    var receiptImageData: Data?
    var scannedText: String?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        amount: Decimal,
        category: Category,
        note: String? = nil,
        date: Date = Date(),
        receiptImageData: Data? = nil,
        scannedText: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.amount = amount
        self.categoryRawValue = category.rawValue
        self.note = note
        self.date = date
        self.receiptImageData = receiptImageData
        self.scannedText = scannedText
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var category: Category {
        get { Category(rawValue: categoryRawValue) ?? .lain }
        set { categoryRawValue = newValue.rawValue }
    }
}

enum Category: String, CaseIterable, Codable, Identifiable {
    case makanan = "Makanan"
    case transport = "Transport"
    case belanja = "Belanja"
    case hiburan = "Hiburan"
    case kesehatan = "Kesehatan"
    case pendidikan = "Pendidikan"
    case lain = "Lainnya"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .makanan: return "fork.knife"
        case .transport: return "bus"
        case .belanja: return "bag"
        case .hiburan: return "gamecontroller"
        case .kesehatan: return "cross.case"
        case .pendidikan: return "book"
        case .lain: return "ellipsis.circle"
        }
    }

    var color: String {
        switch self {
        case .makanan: return "ColorMakanan"
        case .transport: return "ColorTransport"
        case .belanja: return "ColorBelanja"
        case .hiburan: return "ColorHiburan"
        case .kesehatan: return "ColorKesehatan"
        case .pendidikan: return "ColorPendidikan"
        case .lain: return "ColorLain"
        }
    }
}

@Model
final class Budget {
    var id: UUID
    var categoryRawValue: String
    var amount: Decimal
    var period: BudgetPeriod
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        category: Category,
        amount: Decimal,
        period: BudgetPeriod = .monthly,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.categoryRawValue = category.rawValue
        self.amount = amount
        self.period = period
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var category: Category {
        get { Category(rawValue: categoryRawValue) ?? .lain }
        set { categoryRawValue = newValue.rawValue }
    }
}

enum BudgetPeriod: String, CaseIterable, Codable {
    case weekly = "Mingguan"
    case monthly = "Bulanan"
    case yearly = "Tahunan"
}