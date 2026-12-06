import Foundation
import CoreLocation
import Combine
import MapKit

@MainActor
class LocationSpoofer: ObservableObject {
    static let shared = LocationSpoofer()

    @Published private(set) var state: SpoofingState = .idle
    @Published private(set) var currentSpoofedLocation: CLLocation?
    @Published private(set) var realLocation: CLLocation?
    @Published private(set) var isSpoofingActive = false
    @Published private(set) var simulationSpeed: Double = 1.0

    private let locationManager = CLLocationManager()
    private var movementTimer: Timer?
    private var routeProgress: (route: MovementRoute, currentIndex: Int, startTime: Date)?
    private var scheduledTimer: Timer?
    private var updateContinuation: AsyncStream<CLLocation>.Continuation?

    private init() {
        setupLocationManager()
    }

    private func setupLocationManager() {
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 10
        locationManager.delegate = LocationManagerDelegate(spoofer: self)
    }

    func requestPermissions() {
        locationManager.requestWhenInUseAuthorization()
        locationManager.requestAlwaysAuthorization()
    }

    func startLocationUpdates() {
        locationManager.startUpdatingLocation()
    }

    func stopLocationUpdates() {
        locationManager.stopUpdatingLocation()
    }

    func didUpdateRealLocation(_ location: CLLocation) {
        realLocation = location
    }

    // MARK: - Teleport

    func teleport(to location: SpoofedLocation) async throws {
        guard !isSpoofingActive else {
            throw SpoofingError.alreadyActive
        }

        state = .teleporting(to: location)
        isSpoofingActive = true
        currentSpoofedLocation = location.clLocation

        try await simulateLocationUpdate(location.clLocation)
        state = .idle
    }

    func stopTeleport() {
        guard isSpoofingActive else { return }
        isSpoofingActive = false
        currentSpoofedLocation = nil
        state = .idle
        movementTimer?.invalidate()
        movementTimer = nil
        routeProgress = nil
    }

    func returnToReal() {
        stopTeleport()
        if let real = realLocation {
            currentSpoofedLocation = real
        }
    }

    // MARK: - Movement Simulation

    func startMovement(route: MovementRoute, speedMultiplier: Double = 1.0) async throws {
        guard !isSpoofingActive else {
            throw SpoofingError.alreadyActive
        }
        guard route.waypoints.count >= 2 else {
            throw SpoofingError.insufficientWaypoints
        }

        simulationSpeed = speedMultiplier
        isSpoofingActive = true
        routeProgress = (route, 0, Date())
        state = .moving(along: route, progress: 0, currentIndex: 0)

        await simulateMovementAlongRoute(route)
    }

    private func simulateMovementAlongRoute(_ route: MovementRoute) async {
        let waypoints = route.waypoints
        guard waypoints.count >= 2 else { return }

        var currentIndex = 0
        let effectiveSpeed = route.speed * simulationSpeed * 1000 / 3600 // m/s

        while isSpoofingActive && currentIndex < waypoints.count - 1 {
            let from = waypoints[currentIndex].clLocation
            let to = waypoints[currentIndex + 1].clLocation
            let distance = from.distance(from: to)
            let duration = distance / effectiveSpeed

            let startTime = Date()
            let endTime = startTime.addingTimeInterval(duration)

            while isSpoofingActive && Date() < endTime {
                let elapsed = Date().timeIntervalSince(startTime)
                let progress = min(elapsed / duration, 1.0)

                let interpolated = interpolateLocation(from: from, to: to, progress: progress)
                currentSpoofedLocation = interpolated
                try? await simulateLocationUpdate(interpolated)

                let overallProgress = (Double(currentIndex) + progress) / Double(waypoints.count - 1)
                state = .moving(along: route, progress: overallProgress, currentIndex: currentIndex)

                try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            }

            guard isSpoofingActive else { break }
            currentIndex += 1
            routeProgress = (route, currentIndex, Date())
        }

        if isSpoofingActive && route.loop {
            await simulateMovementAlongRoute(route)
        } else {
            stopTeleport()
        }
    }

    private func interpolateLocation(from: CLLocation, to: CLLocation, progress: Double) -> CLLocation {
        let lat = from.coordinate.latitude + (to.coordinate.latitude - from.coordinate.latitude) * progress
        let lon = from.coordinate.longitude + (to.coordinate.longitude - from.coordinate.longitude) * progress
        let alt = from.altitude + (to.altitude - from.altitude) * progress
        return CLLocation(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                          altitude: alt,
                          horizontalAccuracy: from.horizontalAccuracy,
                          verticalAccuracy: from.verticalAccuracy,
                          timestamp: Date())
    }

    // MARK: - Scheduled Departures

    func scheduleDeparture(_ departure: ScheduledDeparture) {
        scheduledTimer?.invalidate()

        let interval = departure.departureTime.timeIntervalSinceNow
        guard interval > 0 else { return }

        state = .scheduled(waitingFor: departure)

        scheduledTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                await self?.executeScheduledDeparture(departure)
            }
        }
    }

    private func executeScheduledDeparture(_ departure: ScheduledDeparture) async {
        guard isSpoofingActive == false else { return }

        if let route = departure.route {
            try? await startMovement(route: route)
        } else if let dest = departure.destination {
            try? await teleport(to: dest)
        }
    }

    func cancelScheduled() {
        scheduledTimer?.invalidate()
        scheduledTimer = nil
        if case .scheduled = state {
            state = .idle
        }
    }

    // MARK: - Location Simulation (Core)

    private func simulateLocationUpdate(_ location: CLLocation) async throws {
        updateContinuation?.yield(location)
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms between updates
    }

    var locationStream: AsyncStream<CLLocation> {
        AsyncStream { continuation in
            self.updateContinuation = continuation
        }
    }

    // MARK: - Speed Control

    func setSpeedMultiplier(_ multiplier: Double) {
        simulationSpeed = max(0.1, min(10.0, multiplier))
        if var progress = routeProgress {
            // Recalculate remaining movement with new speed
        }
    }

    // MARK: - Error Handling

    enum SpoofingError: LocalizedError {
        case alreadyActive
        case insufficientWaypoints
        case permissionDenied
        case simulationFailed(String)

        var errorDescription: String? {
            switch self {
            case .alreadyActive: return "Spoofing already active"
            case .insufficientWaypoints: return "Route needs at least 2 waypoints"
            case .permissionDenied: return "Location permission denied"
            case .simulationFailed(let msg): return "Simulation failed: \(msg)"
            }
        }
    }
}

// MARK: - Location Manager Delegate

class LocationManagerDelegate: NSObject, CLLocationManagerDelegate {
    weak var spoofer: LocationSpoofer?

    init(spoofer: LocationSpoofer) {
        self.spoofer = spoofer
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            spoofer?.didUpdateRealLocation(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location manager error: \(error)")
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            Task { @MainActor in
                spoofer?.state = .error("Location permission denied")
            }
        default:
            break
        }
    }
}

// MARK: - System-Wide Spoofing Extension Point

protocol SystemLocationProvider {
    func setSpoofedLocation(_ location: CLLocation?) async throws
    func isSystemWideSpoofingAvailable() -> Bool
}

/// Placeholder for system-wide location spoofing implementation
/// Requires special entitlements (com.apple.private.location.location-services.simulate)
/// or a VPN/Network Extension approach
class SystemLocationSpoofer: SystemLocationProvider {
    func setSpoofedLocation(_ location: CLLocation?) async throws {
        // Implementation would use private APIs or entitlements
        // This is where the actual system-wide spoofing happens
        // For MVP, this is a stub
        throw SpoofingError.simulationFailed("System-wide spoofing requires special entitlements")
    }

    func isSystemWideSpoofingAvailable() -> Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        // Check for required entitlements
        return false
        #endif
    }
}