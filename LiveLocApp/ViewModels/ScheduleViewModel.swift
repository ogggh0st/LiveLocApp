import Foundation
import Combine

@MainActor
class ScheduleViewModel: ObservableObject {
    @Published var scheduledDepartures: [ScheduledDeparture] = []
    @Published var showingNewSchedule = false
    @Published var editingSchedule: ScheduledDeparture?
    @Published var newScheduleName = ""
    @Published var newScheduleTime = Date().addingTimeInterval(3600)
    @Published var newScheduleRepeatDays: Set<Int> = []
    @Published var newScheduleType: ScheduleType = .destination
    @Published var newScheduleDestination: SpoofedLocation?
    @Published var newScheduleRoute: MovementRoute?

    private let persistence = DataPersistence.shared
    private let spoofer = LocationSpoofer.shared
    private var cancellables = Set<AnyCancellable>()

    enum ScheduleType {
        case destination
        case route
    }

    init() {
        loadSchedules()
    }

    private func loadSchedules() {
        scheduledDepartures = persistence.scheduledDepartures
    }

    func addSchedule() {
        guard !newScheduleName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        guard newScheduleTime > Date() else { return }

        let departure: ScheduledDeparture
        switch newScheduleType {
        case .destination:
            guard let dest = newScheduleDestination else { return }
            departure = ScheduledDeparture(
                name: newScheduleName,
                destination: dest,
                departureTime: newScheduleTime,
                repeatDays: newScheduleRepeatDays
            )
        case .route:
            guard let route = newScheduleRoute else { return }
            departure = ScheduledDeparture(
                name: newScheduleName,
                route: route,
                departureTime: newScheduleTime,
                repeatDays: newScheduleRepeatDays
            )
        }

        persistence.addScheduled(departure)
        scheduledDepartures = persistence.scheduledDepartures
        resetNewSchedule()
        showingNewSchedule = false
    }

    func updateSchedule(_ schedule: ScheduledDeparture) {
        persistence.addScheduled(schedule) // This updates via remove+add in persistence
        scheduledDepartures = persistence.scheduledDepartures
        editingSchedule = nil
    }

    func deleteSchedule(_ schedule: ScheduledDeparture) {
        persistence.removeScheduled(schedule)
        scheduledDepartures = persistence.scheduledDepartures
    }

    func toggleSchedule(_ schedule: ScheduledDeparture) {
        persistence.toggleScheduled(schedule)
        scheduledDepartures = persistence.scheduledDepartures
    }

    func startEditing(_ schedule: ScheduledDeparture) {
        editingSchedule = schedule
        newScheduleName = schedule.name
        newScheduleTime = schedule.departureTime
        newScheduleRepeatDays = schedule.repeatDays
        newScheduleType = schedule.route != nil ? .route : .destination
        newScheduleDestination = schedule.destination
        newScheduleRoute = schedule.route
        showingNewSchedule = true
    }

    func cancelEditing() {
        editingSchedule = nil
        resetNewSchedule()
        showingNewSchedule = false
    }

    private func resetNewSchedule() {
        newScheduleName = ""
        newScheduleTime = Date().addingTimeInterval(3600)
        newScheduleRepeatDays = []
        newScheduleType = .destination
        newScheduleDestination = nil
        newScheduleRoute = nil
    }

    var upcomingSchedules: [ScheduledDeparture] {
        scheduledDepartures
            .filter { $0.isEnabled && $0.departureTime > Date() }
            .sorted { $0.departureTime < $1.departureTime }
    }

    var pastSchedules: [ScheduledDeparture] {
        scheduledDepartures
            .filter { !$0.isEnabled || $0.departureTime <= Date() }
            .sorted { $0.departureTime > $1.departureTime }
    }

    func formatRepeatDays(_ days: Set<Int>) -> String {
        let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        if days.isEmpty { return "Once" }
        if days.count == 7 { return "Daily" }
        if days == Set(2...6) { return "Weekdays" }
        if days == Set([1, 7]) { return "Weekends" }
        let sorted = days.sorted()
        return sorted.map { dayNames[$0 - 1] }.joined(separator: ", ")
    }
}