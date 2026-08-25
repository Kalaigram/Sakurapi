import XCTest
import SwiftData
@testable import SakuRapi

final class ExpenseRepositoryTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    var repository: ExpenseRepository!

    override func setUp() async throws {
        try await super.setUp()

        let schema = Schema([Expense.self, Budget.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = ModelContext(modelContainer)
        repository = ExpenseRepository(context: modelContext)
    }

    override func tearDown() async throws {
        modelContainer = nil
        modelContext = nil
        repository = nil
        try await super.tearDown()
    }

    func testAddExpense() async throws {
        let expense = Expense(amount: 50000, category: .makanan, note: "Makan siang", date: Date())

        try await repository.add(expense)

        let expenses = try await repository.fetchAll()
        XCTAssertEqual(expenses.count, 1)
        XCTAssertEqual(expenses.first?.amount, 50000)
        XCTAssertEqual(expenses.first?.category, .makanan)
    }

    func testFetchByDateRange() async throws {
        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!

        let expenseToday = Expense(amount: 50000, category: .makanan, date: today)
        let expenseYesterday = Expense(amount: 30000, category: .transport, date: yesterday)
        let expenseTomorrow = Expense(amount: 20000, category: .belanja, date: tomorrow)

        try await repository.add(expenseToday)
        try await repository.add(expenseYesterday)
        try await repository.add(expenseTomorrow)

        let todayExpenses = try await repository.fetchByDateRange(today.startOfDay, today.endOfDay)
        XCTAssertEqual(todayExpenses.count, 1)
        XCTAssertEqual(todayExpenses.first?.amount, 50000)
    }

    func testFetchByCategory() async throws {
        let expense1 = Expense(amount: 50000, category: .makanan, date: Date())
        let expense2 = Expense(amount: 30000, category: .transport, date: Date())
        let expense3 = Expense(amount: 20000, category: .makanan, date: Date())

        try await repository.add(expense1)
        try await repository.add(expense2)
        try await repository.add(expense3)

        let makananExpenses = try await repository.fetchByCategory(.makanan, dateRange: nil)
        XCTAssertEqual(makananExpenses.count, 2)
        XCTAssertTrue(makananExpenses.allSatisfy { $0.category == .makanan })
    }

    func testTotalAmount() async throws {
        let expense1 = Expense(amount: 50000, category: .makanan, date: Date())
        let expense2 = Expense(amount: 30000, category: .transport, date: Date())

        try await repository.add(expense1)
        try await repository.add(expense2)

        let now = Date()
        let total = try await repository.totalAmount(in: now.startOfDay...now.endOfDay)
        XCTAssertEqual(total, 80000)
    }

    func testTotalByCategory() async throws {
        let expense1 = Expense(amount: 50000, category: .makanan, date: Date())
        let expense2 = Expense(amount: 30000, category: .transport, date: Date())
        let expense3 = Expense(amount: 20000, category: .makanan, date: Date())

        try await repository.add(expense1)
        try await repository.add(expense2)
        try await repository.add(expense3)

        let now = Date()
        let totals = try await repository.totalByCategory(in: now.startOfDay...now.endOfDay)
        XCTAssertEqual(totals[.makanan], 70000)
        XCTAssertEqual(totals[.transport], 30000)
    }

    func testUpdateExpense() async throws {
        let expense = Expense(amount: 50000, category: .makanan, date: Date())
        try await repository.add(expense)

        expense.amount = 75000
        expense.category = .belanja
        try await repository.update(expense)

        let expenses = try await repository.fetchAll()
        XCTAssertEqual(expenses.first?.amount, 75000)
        XCTAssertEqual(expenses.first?.category, .belanja)
    }

    func testDeleteExpense() async throws {
        let expense = Expense(amount: 50000, category: .makanan, date: Date())
        try await repository.add(expense)

        try await repository.delete(expense)

        let expenses = try await repository.fetchAll()
        XCTAssertTrue(expenses.isEmpty)
    }
}

final class BudgetRepositoryTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    var repository: BudgetRepository!

    override func setUp() async throws {
        try await super.setUp()

        let schema = Schema([Expense.self, Budget.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = ModelContext(modelContainer)
        repository = BudgetRepository(context: modelContext)
    }

    override func tearDown() async throws {
        modelContainer = nil
        modelContext = nil
        repository = nil
        try await super.tearDown()
    }

    func testAddBudget() async throws {
        let budget = Budget(category: .makanan, amount: 500000, period: .monthly)

        try await repository.add(budget)

        let budgets = try await repository.fetchAll()
        XCTAssertEqual(budgets.count, 1)
        XCTAssertEqual(budgets.first?.category, .makanan)
        XCTAssertEqual(budgets.first?.amount, 500000)
    }

    func testFetchForCategory() async throws {
        let budget = Budget(category: .makanan, amount: 500000, period: .monthly)
        try await repository.add(budget)

        let fetched = try await repository.fetch(for: .makanan)
        XCTAssertNotNil(fetched)
        XCTAssertEqual(fetched?.amount, 500000)

        let notFound = try await repository.fetch(for: .transport)
        XCTAssertNil(notFound)
    }

    func testUpdateBudget() async throws {
        let budget = Budget(category: .makanan, amount: 500000, period: .monthly)
        try await repository.add(budget)

        budget.amount = 750000
        budget.period = .weekly
        try await repository.update(budget)

        let fetched = try await repository.fetch(for: .makanan)
        XCTAssertEqual(fetched?.amount, 750000)
        XCTAssertEqual(fetched?.period, .weekly)
    }

    func testDeleteBudget() async throws {
        let budget = Budget(category: .makanan, amount: 500000, period: .monthly)
        try await repository.add(budget)

        try await repository.delete(budget)

        let budgets = try await repository.fetchAll()
        XCTAssertTrue(budgets.isEmpty)
    }
}

final class CategoryTests: XCTestCase {
    func testCategoryProperties() {
        XCTAssertEqual(Category.makanan.icon, "fork.knife")
        XCTAssertEqual(Category.transport.icon, "bus")
        XCTAssertEqual(Category.belanja.icon, "bag")
        XCTAssertEqual(Category.hiburan.icon, "gamecontroller")
        XCTAssertEqual(Category.kesehatan.icon, "cross.case")
        XCTAssertEqual(Category.pendidikan.icon, "book")
        XCTAssertEqual(Category.lain.icon, "ellipsis.circle")
    }

    func testCategoryAllCases() {
        XCTAssertEqual(Category.allCases.count, 7)
    }
}

final class DateExtensionsTests: XCTestCase {
    func testStartOfDay() {
        let date = Date()
        let startOfDay = date.startOfDay
        let calendar = Calendar.current
        XCTAssertTrue(calendar.isDate(date, inSameDayAs: startOfDay))
        XCTAssertEqual(calendar.component(.hour, from: startOfDay), 0)
        XCTAssertEqual(calendar.component(.minute, from: startOfDay), 0)
    }

    func testEndOfDay() {
        let date = Date()
        let endOfDay = date.endOfDay
        let calendar = Calendar.current
        XCTAssertTrue(calendar.isDate(date, inSameDayAs: endOfDay))
        XCTAssertEqual(calendar.component(.hour, from: endOfDay), 23)
        XCTAssertEqual(calendar.component(.minute, from: endOfDay), 59)
    }

    func testStartOfWeek() {
        let date = Date()
        let startOfWeek = date.startOfWeek
        let calendar = Calendar.current
        let components = calendar.dateComponents([.weekday], from: startOfWeek)
        XCTAssertEqual(components.weekday, calendar.firstWeekday)
    }

    func testStartOfMonth() {
        let date = Date()
        let startOfMonth = date.startOfMonth
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: startOfMonth)
        XCTAssertEqual(components.day, 1)
    }
}

final class DecimalExtensionsTests: XCTestCase {
    func testFormattedIDR() {
        let amount: Decimal = 50000
        let formatted = amount.formattedIDR
        XCTAssertTrue(formatted.contains("Rp"))
        XCTAssertTrue(formatted.contains("50.000") || formatted.contains("50,000"))
    }

    func testFormattedIDRWithDecimal() {
        let amount: Decimal = 50000.50
        let formatted = amount.formattedIDRWithDecimal
        XCTAssertTrue(formatted.contains("Rp"))
    }

    func testZeroAmount() {
        let amount: Decimal = 0
        let formatted = amount.formattedIDR
        XCTAssertTrue(formatted.contains("Rp"))
    }
}