import Foundation
import Combine

@MainActor
class DataPersistence: ObservableObject {
    static let shared = DataPersistence()

    @Published var favorites: [SpoofedLocation] = []
    @Published var routes: [MovementRoute] = []
    @Published var scheduledDepartures: [ScheduledDeparture] = []
    @Published var subscription: UserSubscription = UserSubscription(
        tier: .essential,
        expiryDate: Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date(),
        usedHoursThisMonth: 0,
        autoRenew: true
    )
    @Published var searchHistory: [SpoofedLocation] = []

    private let favoritesKey = "liveloc.favorites"
    private let routesKey = "liveloc.routes"
    private let scheduledKey = "liveloc.scheduled"
    private let subscriptionKey = "liveloc.subscription"
    private let historyKey = "liveloc.history"
    private let maxHistoryItems = 50

    private init() {
        loadAll()
    }

    // MARK: - Favorites

    func addFavorite(_ location: SpoofedLocation) {
        var loc = location
        loc.isFavorite = true
        if !favorites.contains(where: { $0.id == loc.id }) {
            favorites.insert(loc, at: 0)
            saveFavorites()
        }
    }

    func removeFavorite(_ location: SpoofedLocation) {
        favorites.removeAll { $0.id == location.id }
        saveFavorites()
    }

    func toggleFavorite(_ location: SpoofedLocation) {
        if favorites.contains(where: { $0.id == location.id }) {
            removeFavorite(location)
        } else {
            addFavorite(location)
        }
    }

    func updateFavorite(_ location: SpoofedLocation) {
        if let index = favorites.firstIndex(where: { $0.id == location.id }) {
            favorites[index] = location
            saveFavorites()
        }
    }

    // MARK: - Routes

    func addRoute(_ route: MovementRoute) {
        routes.insert(route, at: 0)
        saveRoutes()
    }

    func removeRoute(_ route: MovementRoute) {
        routes.removeAll { $0.id == route.id }
        saveRoutes()
    }

    func updateRoute(_ route: MovementRoute) {
        if let index = routes.firstIndex(where: { $0.id == route.id }) {
            routes[index] = route
            saveRoutes()
        }
    }

    // MARK: - Scheduled Departures

    func addScheduled(_ departure: ScheduledDeparture) {
        scheduledDepartures.insert(departure, at: 0)
        saveScheduled()
    }

    func removeScheduled(_ departure: ScheduledDeparture) {
        scheduledDepartures.removeAll { $0.id == departure.id }
        saveScheduled()
    }

    func toggleScheduled(_ departure: ScheduledDeparture) {
        if let index = scheduledDepartures.firstIndex(where: { $0.id == departure.id }) {
            scheduledDepartures[index].isEnabled.toggle()
            saveScheduled()
        }
    }

    // MARK: - Search History

    func addToHistory(_ location: SpoofedLocation) {
        searchHistory.removeAll { $0.id == location.id }
        searchHistory.insert(location, at: 0)
        if searchHistory.count > maxHistoryItems {
            searchHistory = Array(searchHistory.prefix(maxHistoryItems))
        }
        saveHistory()
    }

    func clearHistory() {
        searchHistory.removeAll()
        saveHistory()
    }

    // MARK: - Subscription

    func updateSubscription(_ subscription: UserSubscription) {
        self.subscription = subscription
        saveSubscription()
    }

    func addUsedHours(_ hours: Double) {
        subscription.usedHoursThisMonth += hours
        saveSubscription()
    }

    func resetMonthlyUsage() {
        subscription.usedHoursThisMonth = 0
        saveSubscription()
    }

    // MARK: - Persistence

    private func loadAll() {
        loadFavorites()
        loadRoutes()
        loadScheduled()
        loadSubscription()
        loadHistory()
    }

    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey),
              let decoded = try? JSONDecoder().decode([SpoofedLocation].self, from: data) else { return }
        favorites = decoded
    }

    private func saveFavorites() {
        guard let encoded = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(encoded, forKey: favoritesKey)
    }

    private func loadRoutes() {
        guard let data = UserDefaults.standard.data(forKey: routesKey),
              let decoded = try? JSONDecoder().decode([MovementRoute].self, from: data) else { return }
        routes = decoded
    }

    private func saveRoutes() {
        guard let encoded = try? JSONEncoder().encode(routes) else { return }
        UserDefaults.standard.set(encoded, forKey: routesKey)
    }

    private func loadScheduled() {
        guard let data = UserDefaults.standard.data(forKey: scheduledKey),
              let decoded = try? JSONDecoder().decode([ScheduledDeparture].self, from: data) else { return }
        scheduledDepartures = decoded
    }

    private func saveScheduled() {
        guard let encoded = try? JSONEncoder().encode(scheduledDepartures) else { return }
        UserDefaults.standard.set(encoded, forKey: scheduledKey)
    }

    private func loadSubscription() {
        guard let data = UserDefaults.standard.data(forKey: subscriptionKey),
              let decoded = try? JSONDecoder().decode(UserSubscription.self, from: data) else { return }
        subscription = decoded
    }

    private func saveSubscription() {
        guard let encoded = try? JSONEncoder().encode(subscription) else { return }
        UserDefaults.standard.set(encoded, forKey: subscriptionKey)
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([SpoofedLocation].self, from: data) else { return }
        searchHistory = decoded
    }

    private func saveHistory() {
        guard let encoded = try? JSONEncoder().encode(searchHistory) else { return }
        UserDefaults.standard.set(encoded, forKey: historyKey)
    }

    // MARK: - Export/Import

    func exportData() -> Data? {
        let export = ExportData(
            favorites: favorites,
            routes: routes,
            scheduled: scheduledDepartures,
            subscription: subscription,
            history: searchHistory,
            exportDate: Date()
        )
        return try? JSONEncoder().encode(export)
    }

    func importData(_ data: Data) throws {
        let imported = try JSONDecoder().decode(ExportData.self, from: data)
        favorites = imported.favorites
        routes = imported.routes
        scheduledDepartures = imported.scheduled
        subscription = imported.subscription
        searchHistory = imported.history
        saveAll()
    }

    private func saveAll() {
        saveFavorites()
        saveRoutes()
        saveScheduled()
        saveSubscription()
        saveHistory()
    }
}

struct ExportData: Codable {
    let favorites: [SpoofedLocation]
    let routes: [MovementRoute]
    let scheduled: [ScheduledDeparture]
    let subscription: UserSubscription
    let history: [SpoofedLocation]
    let exportDate: Date
}