import SwiftUI

@main
struct SwipeCleanApp: App {
    @StateObject private var library = PhotoLibraryManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
        }
    }
}
