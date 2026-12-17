import SwiftUI

@main
struct MiniGPTApp: App {
    @StateObject private var settings = Settings()
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(store)
        }
    }
}
