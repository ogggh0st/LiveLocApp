import SwiftUI
import CoreLocation

struct ScheduleView: View {
    @EnvironmentObject var viewModel: MainViewModel
    @EnvironmentObject var scheduleVM: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        if scheduleVM.upcomingSchedules.isEmpty && scheduleVM.pastSchedules.isEmpty {
                            EmptyScheduleView()
                        } else {
                            if !scheduleVM.upcomingSchedules.isEmpty {
                                ScheduleSection(title: "Upcoming", schedules: scheduleVM.upcomingSchedules, scheduleVM: scheduleVM)
                            }
                            if !scheduleVM.pastSchedules.isEmpty {
                                ScheduleSection(title: "Past / Disabled", schedules: scheduleVM.pastSchedules, scheduleVM: scheduleVM)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("Scheduled Departures")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        scheduleVM.showingNewSchedule = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $scheduleVM.showingNewSchedule) {
                NewScheduleSheet(scheduleVM: scheduleVM)
            }
        }
    }
}

struct EmptyScheduleView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 56))
                .foregroundColor(.secondary)
            Text("No Scheduled Departures")
                .font(.system(size: 20, weight: .semibold))
            Text("Create a schedule to automatically teleport or start a route at a specific time")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ScheduleSection: View {
    let title: String
    let schedules: [ScheduledDeparture]
    @ObservedObject var scheduleVM: ScheduleViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            ForEach(schedules) { schedule in
                ScheduleRow(schedule: schedule, scheduleVM: scheduleVM)
            }
        }
    }
}

struct ScheduleRow: View {
    let schedule: ScheduledDeparture
    @ObservedObject var scheduleVM: ScheduleViewModel

    var body: some View {
        HStack(spacing: 16) {
            // Status indicator
            ZStack {
                Circle()
                    .fill(schedule.isEnabled ? Color.green : Color.gray)
                    .frame(width: 12, height: 12)
                if schedule.isEnabled && schedule.departureTime > Date() {
                    Circle()
                        .stroke(Color.green, lineWidth: 2)
                        .frame(width: 20, height: 20)
                }
            }

            // Schedule info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(schedule.name)
                        .font(.system(size: 16, weight: .semibold))
                    if schedule.repeatDays.isEmpty == false {
                        Text("· Repeating")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: schedule.route != nil ? "point.topleft.down.curvedto.point.bottomright.forward.fill" : "location.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text(schedule.route?.name ?? schedule.destination?.name ?? "Unknown")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Text(scheduleVM.formatRepeatDays(schedule.repeatDays))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Time
            VStack(alignment: .trailing, spacing: 2) {
                Text(schedule.departureTime, style: .time)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(schedule.isEnabled ? .primary : .secondary)
                Text(schedule.departureTime, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Actions
            HStack(spacing: 8) {
                Button {
                    scheduleVM.toggleSchedule(schedule)
                } label: {
                    Image(systemName: schedule.isEnabled ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(schedule.isEnabled ? .orange : .green)
                }

                Button {
                    scheduleVM.startEditing(schedule)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 18))
                        .foregroundColor(.blue)
                }

                Button(role: .destructive) {
                    scheduleVM.deleteSchedule(schedule)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 18))
                        .foregroundColor(.red)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - New Schedule Sheet

struct NewScheduleSheet: View {
    @ObservedObject var scheduleVM: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    TextField("Schedule Name", text: $scheduleVM.newScheduleName)
                    DatePicker("Departure Time", selection: $scheduleVM.newScheduleTime, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Repeat") {
                    ForEach(1...7, id: \.self) { day in
                        let dayName = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][day - 1]
                        Toggle(dayName, isOn: Binding(
                            get: { scheduleVM.newScheduleRepeatDays.contains(day) },
                            set: { if $0 { scheduleVM.newScheduleRepeatDays.insert(day) } else { scheduleVM.newScheduleRepeatDays.remove(day) } }
                        ))
                    }
                }

                Section("Action Type") {
                    Picker("Type", selection: $scheduleVM.newScheduleType) {
                        Text("Teleport to Location").tag(ScheduleViewModel.ScheduleType.destination)
                        Text("Start Route").tag(ScheduleViewModel.ScheduleType.route)
                    }
                    .pickerStyle(.segmented)
                }

                if scheduleVM.newScheduleType == .destination {
                    Section("Destination") {
                        NavigationLink {
                            DestinationPickerView(selectedLocation: $scheduleVM.newScheduleDestination)
                        } label: {
                            HStack {
                                Text("Select Destination")
                                Spacer()
                                if let dest = scheduleVM.newScheduleDestination {
                                    Text(dest.name)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Required")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                } else {
                    Section("Route") {
                        NavigationLink {
                            RoutePickerView(selectedRoute: $scheduleVM.newScheduleRoute)
                        } label: {
                            HStack {
                                Text("Select Route")
                                Spacer()
                                if let route = scheduleVM.newScheduleRoute {
                                    Text(route.name)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Required")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        scheduleVM.addSchedule()
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
        .presentationDetents([.large])
    }

    private var canSave: Bool {
        !scheduleVM.newScheduleName.trimmingCharacters(in: .whitespaces).isEmpty &&
        scheduleVM.newScheduleTime > Date() &&
        (scheduleVM.newScheduleType == .destination ? scheduleVM.newScheduleDestination != nil : scheduleVM.newScheduleRoute != nil)
    }
}

struct DestinationPickerView: View {
    @Binding var selectedLocation: SpoofedLocation?
    @Environment(\.dismiss) private var dismiss
    @State private var searchQuery = ""
    @StateObject private var searchService = SearchService.shared

    var body: some View {
        List {
            Section("Search") {
                TextField("Search places...", text: $searchQuery)
                    .onChange(of: searchQuery) { _, new in
                        searchService.searchCompletions(query: new)
                    }

                if !searchService.searchResults.isEmpty {
                    ForEach(searchService.searchResults, id: \.self) { item in
                        Button {
                            if let coord = item.placemark.location?.coordinate {
                                selectedLocation = SpoofedLocation(
                                    name: item.name ?? "Selected",
                                    coordinate: coord,
                                    address: item.placemark.title
                                )
                                dismiss()
                            }
                        } label: {
                            HStack {
                                Image(systemName: item.pointOfInterestCategory?.iconName ?? "mappin.circle")
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading) {
                                    Text(item.name ?? "Unknown")
                                    if let addr = item.placemark.title {
                                        Text(addr).font(.caption).foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Section("Presets") {
                ForEach(SearchService.shared.getPresetLocations()) { preset in
                    Button {
                        selectedLocation = preset
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "airplane")
                                .foregroundColor(.blue)
                            Text(preset.name)
                        }
                    }
                }
            }

            Section("Favorites") {
                ForEach(DataPersistence.shared.favorites) { fav in
                    Button {
                        selectedLocation = fav
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                            Text(fav.name)
                        }
                    }
                }
            }
        }
        .navigationTitle("Select Destination")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RoutePickerView: View {
    @Binding var selectedRoute: MovementRoute?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section("Saved Routes") {
                if DataPersistence.shared.routes.isEmpty {
                    Text("No saved routes").foregroundColor(.secondary)
                } else {
                    ForEach(DataPersistence.shared.routes) { route in
                        Button {
                            selectedRoute = route
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "point.topleft.down.curvedto.point.bottomright.forward.fill")
                                    .foregroundColor(.green)
                                VStack(alignment: .leading) {
                                    Text(route.name)
                                    Text("\(route.waypoints.count) waypoints · \(String(format: "%.1f km", route.totalDistance))")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            Section("Preset Routes") {
                ForEach(RouteBuilderViewModel.PresetRoute.samples) { preset in
                    Button {
                        selectedRoute = MovementRoute(
                            name: preset.name,
                            waypoints: preset.waypoints,
                            speed: preset.speed,
                            loop: preset.isLoop
                        )
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "star.circle.fill")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading) {
                                Text(preset.name)
                                Text("\(preset.waypoints.count) waypoints · \(Int(preset.speed)) km/h")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Select Route")
        .navigationBarTitleDisplayMode(.inline)
    }
}