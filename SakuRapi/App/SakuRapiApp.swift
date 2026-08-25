import SwiftUI
import SwiftData

@main
struct SakuRapiApp: App {
    let dataStack = DataStack.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(dataStack.modelContainer)
        }
    }
}