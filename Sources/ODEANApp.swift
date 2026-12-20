import SwiftUI

@main
struct ODEANApp: App {
    @StateObject private var engine = PatchEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(engine)
                .preferredColorScheme(.dark)
        }
    }
}
