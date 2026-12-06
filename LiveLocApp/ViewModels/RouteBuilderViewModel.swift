import Foundation
import Combine
import MapKit
import CoreLocation

@MainActor
class RouteBuilderViewModel: ObservableObject {
    @Published var waypoints: [SpoofedLocation] = []
    @Published var routeName = ""
    @Published var speed: Double = 5.0 // km/h
    @Published var isLoop = false
    @Published var showingSpeedPicker = false
    @Published var showingNameEntry = false
    @Published var isBuilding = false
    @Published var previewRoute: MovementRoute?

    private let persistence = DataPersistence.shared
    private let spoofer = LocationSpoofer.shared
    private var cancellables = Set<AnyCancellable>()

    init(initialWaypoints: [SpoofedLocation] = []) {
        self.waypoints = initialWaypoints
        updatePreview()
    }

    func addWaypoint(_ location: SpoofedLocation) {
        waypoints.append(location)
        updatePreview()
    }

    func insertWaypoint(_ location: SpoofedLocation, at index: Int) {
        waypoints.insert(location, at: index)
        updatePreview()
    }

    func removeWaypoint(at index: Int) {
        guard index < waypoints.count else { return }
        waypoints.remove(at: index)
        updatePreview()
    }

    func moveWaypoint(from: Int, to: Int) {
        guard from != to, from < waypoints.count, to < waypoints.count else { return }
        let item = waypoints.remove(at: from)
        waypoints.insert(item, at: to)
        updatePreview()
    }

    func clearWaypoints() {
        waypoints.removeAll()
        updatePreview()
    }

    func reverseWaypoints() {
        waypoints.reverse()
        updatePreview()
    }

    private func updatePreview() {
        guard waypoints.count >= 2 else {
            previewRoute = nil
            return
        }
        previewRoute = MovementRoute(
            name: routeName.isEmpty ? "Preview Route" : routeName,
            waypoints: waypoints,
            speed: speed,
            loop: isLoop
        )
    }

    var totalDistance: Double {
        previewRoute?.totalDistance ?? 0
    }

    var estimatedDuration: TimeInterval {
        previewRoute?.estimatedDuration ?? 0
    }

    var formattedDuration: String {
        let duration = estimatedDuration
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    var canSave: Bool {
        waypoints.count >= 2 && !routeName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var canStart: Bool {
        waypoints.count >= 2 && !spoofer.isSpoofingActive
    }

    func saveRoute() {
        guard canSave else { return }
        let route = MovementRoute(
            name: routeName,
            waypoints: waypoints,
            speed: speed,
            loop: isLoop
        )
        persistence.addRoute(route)
        reset()
    }

    func startMovement() {
        guard canStart, let route = previewRoute else { return }
        isBuilding = true
        Task {
            do {
                try await spoofer.startMovement(route: route)
            } catch {
                // Error handled by spoofer state
            }
            isBuilding = false
        }
    }

    func reset() {
        waypoints = []
        routeName = ""
        speed = 5.0
        isLoop = false
        updatePreview()
    }

    // MARK: - Preset Routes

    func loadPresetRoute(_ preset: PresetRoute) {
        waypoints = preset.waypoints
        routeName = preset.name
        speed = preset.speed
        isLoop = preset.isLoop
        updatePreview()
    }

    struct PresetRoute {
        let name: String
        let waypoints: [SpoofedLocation]
        let speed: Double
        let isLoop: Bool

        static let samples: [PresetRoute] = [
            PresetRoute(
                name: "City Circle",
                waypoints: [
                    SpoofedLocation(name: "Start", coordinate: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)),
                    SpoofedLocation(name: "North", coordinate: CLLocationCoordinate2D(latitude: 40.7580, longitude: -73.9855)),
                    SpoofedLocation(name: "East", coordinate: CLLocationCoordinate2D(latitude: 40.7505, longitude: -73.9934)),
                    SpoofedLocation(name: "South", coordinate: CLLocationCoordinate2D(latitude: 40.7000, longitude: -74.0100)),
                    SpoofedLocation(name: "West", coordinate: CLLocationCoordinate2D(latitude: 40.7200, longitude: -74.0200)),
                ],
                speed: 30.0,
                isLoop: true
            ),
            PresetRoute(
                name: "Coastal Drive",
                waypoints: [
                    SpoofedLocation(name: "Beach 1", coordinate: CLLocationCoordinate2D(latitude: 34.0194, longitude: -118.4912)),
                    SpoofedLocation(name: "Pier", coordinate: CLLocationCoordinate2D(latitude: 34.0142, longitude: -118.4950)),
                    SpoofedLocation(name: "Beach 2", coordinate: CLLocationCoordinate2D(latitude: 34.0080, longitude: -118.4980)),
                ],
                speed: 15.0,
                isLoop: false
            ),
            PresetRoute(
                name: "Yacht Circuit",
                waypoints: [
                    SpoofedLocation(name: "Marina", coordinate: CLLocationCoordinate2D(latitude: 25.2048, longitude: 55.2708)),
                    SpoofedLocation(name: "Island 1", coordinate: CLLocationCoordinate2D(latitude: 25.2100, longitude: 55.2800)),
                    SpoofedLocation(name: "Island 2", coordinate: CLLocationCoordinate2D(latitude: 25.2150, longitude: 55.2750)),
                    SpoofedLocation(name: "Return", coordinate: CLLocationCoordinate2D(latitude: 25.2048, longitude: 55.2708)),
                ],
                speed: 10.0,
                isLoop: true
            )
        ]
    }
}