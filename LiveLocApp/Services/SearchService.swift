import Foundation
import MapKit
import Combine
import CoreLocation

@MainActor
class SearchService: ObservableObject {
    static let shared = SearchService()

    @Published var searchResults: [MKMapItem] = []
    @Published var isSearching = false
    @Published var searchError: String?

    private var searchCompleter: MKLocalSearchCompleter?
    private var currentSearch: MKLocalSearch?
    private var cancellables = Set<AnyCancellable>()

    private init() {
        setupCompleter()
    }

    private func setupCompleter() {
        searchCompleter = MKLocalSearchCompleter()
        searchCompleter?.resultTypes = [.address, .pointOfInterest, .query]
        searchCompleter?.delegate = SearchCompleterDelegate(service: self)
    }

    func search(query: String, region: MKCoordinateRegion? = nil) {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        searchError = nil

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        if let region = region {
            request.region = region
        }

        currentSearch?.cancel()
        currentSearch = MKLocalSearch(request: request)

        currentSearch?.start { [weak self] response, error in
            Task { @MainActor in
                self?.isSearching = false
                if let error = error {
                    self?.searchError = error.localizedDescription
                    self?.searchResults = []
                } else {
                    self?.searchResults = response?.mapItems ?? []
                }
            }
        }
    }

    func searchCompletions(query: String) {
        searchCompleter?.queryFragment = query
    }

    func reverseGeocode(_ coordinate: CLLocationCoordinate2D) async -> String? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let geocoder = CLGeocoder()

        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            guard let placemark = placemarks.first else { return nil }

            var components: [String] = []
            if let name = placemark.name { components.append(name) }
            if let thoroughfare = placemark.thoroughfare { components.append(thoroughfare) }
            if let locality = placemark.locality { components.append(locality) }
            if let country = placemark.country { components.append(country) }

            return components.joined(separator: ", ")
        } catch {
            return nil
        }
    }

    func getPopularDestinations(near coordinate: CLLocationCoordinate2D) async -> [SpoofedLocation] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "popular places"
        request.region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 50000, longitudinalMeters: 50000)
        request.resultTypes = .pointOfInterest

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.prefix(10).compactMap { item in
                guard let coord = item.placemark.location?.coordinate else { return nil }
                return SpoofedLocation(
                    name: item.name ?? "Unknown",
                    coordinate: coord,
                    address: item.placemark.title
                )
            }
        } catch {
            return []
        }
    }

    func getPresetLocations() -> [SpoofedLocation] {
        [
            SpoofedLocation(name: "New York, NY", coordinate: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)),
            SpoofedLocation(name: "Los Angeles, CA", coordinate: CLLocationCoordinate2D(latitude: 34.0522, longitude: -118.2437)),
            SpoofedLocation(name: "London, UK", coordinate: CLLocationCoordinate2D(latitude: 51.5074, longitude: -0.1278)),
            SpoofedLocation(name: "Paris, France", coordinate: CLLocationCoordinate2D(latitude: 48.8566, longitude: 2.3522)),
            SpoofedLocation(name: "Tokyo, Japan", coordinate: CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503)),
            SpoofedLocation(name: "Sydney, Australia", coordinate: CLLocationCoordinate2D(latitude: -33.8688, longitude: 151.2093)),
            SpoofedLocation(name: "Dubai, UAE", coordinate: CLLocationCoordinate2D(latitude: 25.2048, longitude: 55.2708)),
            SpoofedLocation(name: "Singapore", coordinate: CLLocationCoordinate2D(latitude: 1.3521, longitude: 103.8198)),
            SpoofedLocation(name: "Hong Kong", coordinate: CLLocationCoordinate2D(latitude: 22.3193, longitude: 114.1694)),
            SpoofedLocation(name: "São Paulo, Brazil", coordinate: CLLocationCoordinate2D(latitude: -23.5505, longitude: -46.6333)),
        ]
    }
}

// MARK: - Search Completer Delegate

class SearchCompleterDelegate: NSObject, MKLocalSearchCompleterDelegate {
    weak var service: SearchService?

    init(service: SearchService) {
        self.service = service
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        // Results updated via completions
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor in
            service?.searchError = error.localizedDescription
        }
    }
}