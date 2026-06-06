import SwiftUI

@main
struct SunflowerCompanionApp: App {
    @StateObject private var store = SobrietyStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Color(red: 0.98, green: 0.78, blue: 0.30))
        }
    }
}
