import SwiftUI

@main
struct LiveLocApp: App {
    @StateObject private var spoofer = LocationSpoofer.shared
    @StateObject private var persistence = DataPersistence.shared
    @StateObject private var searchService = SearchService.shared

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(spoofer)
                .environmentObject(persistence)
                .environmentObject(searchService)
                .onAppear {
                    spoofer.requestPermissions()
                    spoofer.startLocationUpdates()
                }
        }
    }
}