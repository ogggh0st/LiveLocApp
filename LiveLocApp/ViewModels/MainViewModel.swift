import Foundation
import Combine
import MapKit
import CoreLocation

@MainActor
class MainViewModel: ObservableObject {
    @Published var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @Published var searchQuery = ""
    @Published var searchResults: [MKMapItem] = []
    @Published var isSearching = false
    @Published var selectedLocation: SpoofedLocation?
    @Published var showingLocationDetail = false
    @Published var showingRouteBuilder = false
    @Published var showingSchedule = false
    @Published var showingSubscription = false
    @Published var showingSettings = false

    private let spoofer = LocationSpoofer.shared
    private let persistence = DataPersistence.shared
    private let searchService = SearchService.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        setupBindings()
        centerOnRealLocation()
    }

    private func setupBindings() {
        searchService.$searchResults
            .receive(on: DispatchQueue.main)
            .assign(to: \.searchResults, on: self)
            .store(in: &cancellables)

        searchService.$isSearching
            .receive(on: DispatchQueue.main)
            .assign(to: \.isSearching, on: self)
            .store(in: &cancellables)

        $searchQuery
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] query in
                self?.performSearch(query)
            }
            .store(in: &cancellables)

        spoofer.$realLocation
            .compactMap { $0 }
            .first()
            .sink { [weak self] location in
                self?.centerMapOnLocation(location)
            }
            .store(in: &cancellables)
    }

    private func performSearch(_ query: String) {
        searchService.search(query: query, region: mapRegion)
    }

    func centerOnRealLocation() {
        if let real = spoofer.realLocation {
            centerMapOnLocation(real)
        }
    }

    func centerMapOnLocation(_ location: CLLocation) {
        withAnimation(.easeInOut(duration: 0.5)) {
            mapRegion = MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            )
        }
    }

    func selectSearchResult(_ item: MKMapItem) {
        guard let coordinate = item.placemark.location?.coordinate else { return }
        let location = SpoofedLocation(
            name: item.name ?? "Selected Location",
            coordinate: coordinate,
            address: item.placemark.title
        )
        selectLocation(location)
    }

    func selectLocation(_ location: SpoofedLocation) {
        selectedLocation = location
        showingLocationDetail = true
        persistence.addToHistory(location)
        centerMapOnLocation(location.clLocation)
    }

    func activateSelectedLocation() {
        guard let location = selectedLocation else { return }
        Task {
            do {
                try await spoofer.teleport(to: location)
            } catch {
                // Error handled by spoofer state
            }
        }
        showingLocationDetail = false
    }

    func startMovementForSelected() {
        guard let location = selectedLocation else { return }
        showingLocationDetail = false
        showingRouteBuilder = true
    }

    func addToFavorites() {
        guard let location = selectedLocation else { return }
        persistence.addFavorite(location)
    }

    func removeFromFavorites() {
        guard let location = selectedLocation else { return }
        persistence.removeFavorite(location)
    }

    var isFavorite: Bool {
        guard let location = selectedLocation else { return false }
        return persistence.favorites.contains { $0.id == location.id }
    }

    // MARK: - Route Builder

    var routeWaypoints: [SpoofedLocation] {
        // This would be managed by RouteBuilderViewModel
        []
    }

    // MARK: - Subscription

    var currentSubscription: UserSubscription {
        persistence.subscription
    }

    var subscriptionTier: SubscriptionTier {
        persistence.subscription.tier
    }

    var remainingHours: Double? {
        persistence.subscription.remainingHours
    }

    // MARK: - Quick Actions

    func quickTeleportToPreset(_ preset: SpoofedLocation) {
        Task {
            try? await spoofer.teleport(to: preset)
        }
    }

    func quickReturnToReal() {
        spoofer.returnToReal()
    }

    var canSpoof: Bool {
        persistence.subscription.isActive &&
        (persistence.subscription.remainingHours ?? Double.infinity) > 0
    }

    var spoofingStateDescription: String {
        spoofer.state.description
    }

    var isSpoofingActive: Bool {
        spoofer.isSpoofingActive
    }
}