import SwiftUI

@main
struct MeeFitApp: App {
    @State private var store = MeeFitStore()

    var body: some Scene {
        WindowGroup {
            HomeView(store: store)
                .preferredColorScheme(.light)
        }
    }
}
