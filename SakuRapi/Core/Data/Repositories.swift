import Foundation
import SwiftData

protocol ExpenseRepositoryProtocol {
    func fetchAll() async throws -> [Expense]
    func fetch(predicate: Predicate<Expense>?, sortBy: [SortDescriptor<Expense>]) async throws -> [Expense]
    func fetchByDateRange(_ startDate: Date, _ endDate: Date) async throws -> [Expense]
    func fetchByCategory(_ category: Category, dateRange: ClosedRange<Date>?) async throws -> [Expense]
    func add(_ expense: Expense) async throws
    func update(_ expense: Expense) async throws
    func delete(_ expense: Expense) async throws
    func totalAmount(in dateRange: ClosedRange<Date>) async throws -> Decimal
    func totalByCategory(in dateRange: ClosedRange<Date>) async throws -> [Category: Decimal]
}

protocol BudgetRepositoryProtocol {
    func fetchAll() async throws -> [Budget]
    func fetch(for category: Category) async throws -> Budget?
    func add(_ budget: Budget) async throws
    func update(_ budget: Budget) async throws
    func delete(_ budget: Budget) async throws
}

@MainActor
final class ExpenseRepository: ExpenseRepositoryProtocol {
    private let context: ModelContext

    init(context: ModelContext = DataStack.shared.modelContext) {
        self.context = context
    }

    func fetchAll() async throws -> [Expense] {
        let descriptor = FetchDescriptor<Expense>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        return try context.fetch(descriptor)
    }

    func fetch(predicate: Predicate<Expense>?, sortBy: [SortDescriptor<Expense>]) async throws -> [Expense] {
        let descriptor = FetchDescriptor<Expense>(predicate: predicate, sortBy: sortBy)
        return try context.fetch(descriptor)
    }

    func fetchByDateRange(_ startDate: Date, _ endDate: Date) async throws -> [Expense] {
        let predicate = #Predicate<Expense> { expense in
            expense.date >= startDate && expense.date <= endDate
        }
        let descriptor = FetchDescriptor<Expense>(predicate: predicate, sortBy: [SortDescriptor(\.date, order: .reverse)])
        return try context.fetch(descriptor)
    }

    func fetchByCategory(_ category: Category, dateRange: ClosedRange<Date>?) async throws -> [Expense] {
        let startDate = dateRange?.lowerBound ?? Date.distantPast
        let endDate = dateRange?.upperBound ?? Date.distantFuture

        let predicate = #Predicate<Expense> { expense in
            expense.categoryRawValue == category.rawValue &&
            expense.date >= startDate && expense.date <= endDate
        }
        let descriptor = FetchDescriptor<Expense>(predicate: predicate, sortBy: [SortDescriptor(\.date, order: .reverse)])
        return try context.fetch(descriptor)
    }

    func add(_ expense: Expense) async throws {
        context.insert(expense)
        try context.save()
    }

    func update(_ expense: Expense) async throws {
        expense.updatedAt = Date()
        try context.save()
    }

    func delete(_ expense: Expense) async throws {
        context.delete(expense)
        try context.save()
    }

    func totalAmount(in dateRange: ClosedRange<Date>) async throws -> Decimal {
        let expenses = try await fetchByDateRange(dateRange.lowerBound, dateRange.upperBound)
        return expenses.reduce(0) { $0 + $1.amount }
    }

    func totalByCategory(in dateRange: ClosedRange<Date>) async throws -> [Category: Decimal] {
        let expenses = try await fetchByDateRange(dateRange.lowerBound, dateRange.upperBound)
        return Dictionary(grouping: expenses, by: \.category)
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
    }
}

@MainActor
final class BudgetRepository: BudgetRepositoryProtocol {
    private let context: ModelContext

    init(context: ModelContext = DataStack.shared.modelContext) {
        self.context = context
    }

    func fetchAll() async throws -> [Budget] {
        let descriptor = FetchDescriptor<Budget>(sortBy: [SortDescriptor(\.categoryRawValue)])
        return try context.fetch(descriptor)
    }

    func fetch(for category: Category) async throws -> Budget? {
        let predicate = #Predicate<Budget> { budget in
            budget.categoryRawValue == category.rawValue
        }
        let descriptor = FetchDescriptor<Budget>(predicate: predicate)
        return try context.fetch(descriptor).first
    }

    func add(_ budget: Budget) async throws {
        context.insert(budget)
        try context.save()
    }

    func update(_ budget: Budget) async throws {
        budget.updatedAt = Date()
        try context.save()
    }

    func delete(_ budget: Budget) async throws {
        context.delete(budget)
        try context.save()
    }
}