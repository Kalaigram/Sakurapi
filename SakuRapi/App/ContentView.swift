import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                ExpenseListView()
            }
            .tabItem {
                Label("Pengeluaran", systemImage: "list.bullet.rectangle")
            }
            .tag(0)

            NavigationStack {
                StatisticsView()
            }
            .tabItem {
                Label("Statistik", systemImage: "chart.pie")
            }
            .tag(1)

            NavigationStack {
                ReceiptScanView()
            }
            .tabItem {
                Label("Scan Struk", systemImage: "doc.text.viewfinder")
            }
            .tag(2)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Pengaturan", systemImage: "gear")
            }
            .tag(3)
        }
        .tint(.primary)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Expense.self, Budget.self], inMemory: true)
}