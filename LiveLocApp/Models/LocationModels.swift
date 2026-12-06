import Foundation
import CoreLocation
import MapKit

struct SpoofedLocation: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var coordinate: CLLocationCoordinate2D
    var address: String?
    var isFavorite: Bool
    var createdAt: Date
    var lastUsed: Date?

    init(name: String, coordinate: CLLocationCoordinate2D, address: String? = nil, isFavorite: Bool = false) {
        self.id = UUID()
        self.name = name
        self.coordinate = coordinate
        self.address = address
        self.isFavorite = isFavorite
        self.createdAt = Date()
        self.lastUsed = nil
    }

    var clLocation: CLLocation {
        CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var mapItem: MKMapItem {
        let placemark = MKPlacemark(coordinate: coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = name
        return item
    }
}

struct MovementRoute: Identifiable, Codable {
    let id: UUID
    var name: String
    var waypoints: [SpoofedLocation]
    var speed: Double // km/h
    var loop: Bool
    var createdAt: Date

    init(name: String, waypoints: [SpoofedLocation], speed: Double = 5.0, loop: Bool = false) {
        self.id = UUID()
        self.name = name
        self.waypoints = waypoints
        self.speed = speed
        self.loop = loop
        self.createdAt = Date()
    }

    var totalDistance: Double {
        guard waypoints.count > 1 else { return 0 }
        var distance: Double = 0
        for i in 1..<waypoints.count {
            distance += waypoints[i-1].clLocation.distance(from: waypoints[i].clLocation)
        }
        if loop, let first = waypoints.first, let last = waypoints.last {
            distance += last.clLocation.distance(from: first.clLocation)
        }
        return distance / 1000 // km
    }

    var estimatedDuration: TimeInterval {
        guard speed > 0 else { return 0 }
        return (totalDistance / speed) * 3600 // seconds
    }
}

struct ScheduledDeparture: Identifiable, Codable {
    let id: UUID
    var name: String
    var route: MovementRoute?
    var destination: SpoofedLocation?
    var departureTime: Date
    var isEnabled: Bool
    var repeatDays: Set<Int> // 1-7 for Sunday-Saturday

    init(name: String, destination: SpoofedLocation, departureTime: Date, repeatDays: Set<Int> = []) {
        self.id = UUID()
        self.name = name
        self.route = nil
        self.destination = destination
        self.departureTime = departureTime
        self.isEnabled = true
        self.repeatDays = repeatDays
    }

    init(name: String, route: MovementRoute, departureTime: Date, repeatDays: Set<Int> = []) {
        self.id = UUID()
        self.name = name
        self.route = route
        self.destination = nil
        self.departureTime = departureTime
        self.isEnabled = true
        self.repeatDays = repeatDays
    }
}

enum SpoofingState: Equatable {
    case idle
    case teleporting(to: SpoofedLocation)
    case moving(along: MovementRoute, progress: Double, currentIndex: Int)
    case scheduled(waitingFor: ScheduledDeparture)
    case error(String)

    var isActive: Bool {
        switch self {
        case .idle, .error: return false
        default: return true
        }
    }

    var description: String {
        switch self {
        case .idle: return "Idle"
        case .teleporting(let loc): return "Teleporting to \(loc.name)"
        case .moving(let route, let progress, _): return "Moving along \(route.name) - \(Int(progress * 100))%"
        case .scheduled(let dep): return "Waiting for \(dep.name) at \(dep.departureTime.formatted(date: .omitted, time: .shortened))"
        case .error(let msg): return "Error: \(msg)"
        }
    }
}

enum SubscriptionTier: String, CaseIterable, Codable {
    case essential = "Essential"
    case unlimited = "Unlimited"

    var monthlyPrice: String {
        switch self {
        case .essential: return "€9.99"
        case .unlimited: return "€24.99"
        }
    }

    var monthlyHours: Int? {
        switch self {
        case .essential: return 48
        case .unlimited: return nil
        }
    }

    var features: [String] {
        switch self {
        case .essential:
            return ["48h/month simulated time", "Teleport anywhere", "Real return (1 tap)", "Basic favorites"]
        case .unlimited:
            return ["Unlimited simulated time", "Movement routes & simulation", "Scheduled departures", "Car/Yacht circuits", "Premium POIs", "All Essential features"]
        }
    }
}

struct UserSubscription: Codable {
    var tier: SubscriptionTier
    var expiryDate: Date
    var usedHoursThisMonth: Double
    var autoRenew: Bool

    var isActive: Bool {
        Date() < expiryDate
    }

    var remainingHours: Double? {
        guard let monthly = tier.monthlyHours else { return nil }
        return max(0, monthly - usedHoursThisMonth)
    }
}