import SwiftUI
import SwiftData

@main
struct FMSApp: App {
    var body: some Scene {
        WindowGroup {
            RequestListView()
#if os(macOS)
                .frame(width: 390, height: 740)
#endif
        }
        .modelContainer(for: SavedRepairRequest.self)
#if os(macOS)
        .windowResizability(.contentSize)
#endif
    }
}
