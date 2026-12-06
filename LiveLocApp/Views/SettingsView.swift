import SwiftUI
import CoreLocation

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var persistence = DataPersistence.shared
    @StateObject private var spoofer = LocationSpoofer.shared
    @State private var showingExport = false
    @State private var showingImport = false
    @State private var showingClearHistory = false
    @State private var showingResetData = false
    @State private var importData: Data?
    @State private var exportData: Data?

    var body: some View {
        NavigationStack {
            List {
                // Location Settings
                Section("Location") {
                    NavigationLink {
                        LocationPermissionsView()
                    } label: {
                        SettingsRow(icon: "location.fill", title: "Location Permissions", subtitle: "Manage GPS access", color: .blue)
                    }

                    Toggle("Background Location", isOn: .constant(true))
                        .tint(.blue)

                    Toggle("High Accuracy Mode", isOn: .constant(true))
                        .tint(.blue)

                    NavigationLink {
                        MapProviderView()
                    } label: {
                        SettingsRow(icon: "map.fill", title: "Map Provider", subtitle: "Apple Maps", color: .green)
                    }
                }

                // Spoofing Settings
                Section("Spoofing") {
                    NavigationLink {
                        SpeedCalibrationView()
                    } label: {
                        SettingsRow(icon: "speedometer", title: "Speed Calibration", subtitle: "Fine-tune movement speeds", color: .orange)
                    }

                    Toggle("Smooth Transitions", isOn: .constant(true))
                        .tint(.green)

                    Toggle("Auto-Return on Call", isOn: .constant(false))
                        .tint(.red)

                    Picker("Default Movement Speed", selection: .constant(5.0)) {
                        Text("Walking (5 km/h)").tag(5.0)
                        Text("Cycling (15 km/h)").tag(15.0)
                        Text("Driving (50 km/h)").tag(50.0)
                    }
                }

                // Data Management
                Section("Data") {
                    NavigationLink {
                        FavoritesManagerView()
                    } label: {
                        SettingsRow(icon: "star.fill", title: "Manage Favorites", subtitle: "\(persistence.favorites.count) saved", color: .yellow)
                    }

                    NavigationLink {
                        RoutesManagerView()
                    } label: {
                        SettingsRow(icon: "point.topleft.down.curvedto.point.bottomright.forward.fill", title: "Manage Routes", subtitle: "\(persistence.routes.count) saved", color: .green)
                    }

                    NavigationLink {
                        HistoryView()
                    } label: {
                        SettingsRow(icon: "clock.arrow.circlepath", title: "Search History", subtitle: "\(persistence.searchHistory.count) entries", color: .purple)
                    }

                    Button(role: .destructive) {
                        showingClearHistory = true
                    } label: {
                        SettingsRow(icon: "trash", title: "Clear History", subtitle: "Remove all search history", color: .red)
                    }
                }

                // Import/Export
                Section("Backup & Restore") {
                    Button {
                        if let data = persistence.exportData() {
                            exportData = data
                            showingExport = true
                        }
                    } label: {
                        SettingsRow(icon: "square.and.arrow.up", title: "Export Data", subtitle: "Backup favorites, routes, schedules", color: .blue)
                    }

                    Button {
                        showingImport = true
                    } label: {
                        SettingsRow(icon: "square.and.arrow.down", title: "Import Data", subtitle: "Restore from backup file", color: .blue)
                    }
                }

                // Advanced
                Section("Advanced") {
                    NavigationLink {
                        DeveloperOptionsView()
                    } label: {
                        SettingsRow(icon: "hammer.fill", title: "Developer Options", subtitle: "Debug tools and logs", color: .gray)
                    }

                    Toggle("Debug Logging", isOn: .constant(false))
                        .tint(.gray)

                    Button(role: .destructive) {
                        showingResetData = true
                    } label: {
                        SettingsRow(icon: "arrow.counterclockwise", title: "Reset All Data", subtitle: "Delete all app data", color: .red)
                    }
                }

                // About
                Section("About") {
                    HStack {
                        SettingsRow(icon: "info.circle", title: "Version", subtitle: "1.0.0 (Build 1)", color: .blue)
                    }

                    Link(destination: URL(string: "https://liveloc.io")!) {
                        SettingsRow(icon: "globe", title: "Website", subtitle: "liveloc.io", color: .blue)
                    }

                    Link(destination: URL(string: "https://liveloc.io/privacy")!) {
                        SettingsRow(icon: "hand.raised.fill", title: "Privacy Policy", subtitle: "Read our privacy policy", color: .blue)
                    }

                    Link(destination: URL(string: "https://liveloc.io/terms")!) {
                        SettingsRow(icon: "doc.text.fill", title: "Terms of Service", subtitle: "Read our terms", color: .blue)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .fileExporter(isPresented: $showingExport, document: ExportDocument(data: exportData ?? Data()), contentType: .json, defaultFilename: "liveloc-backup") { _ in }
            .fileImporter(isPresented: $showingImport, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                if let url = try? result.get().first, let data = try? Data(contentsOf: url) {
                    try? persistence.importData(data)
                }
            }
            .alert("Clear History", isPresented: $showingClearHistory) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) { persistence.clearHistory() }
            } message: {
                Text("This will permanently delete all search history.")
            }
            .alert("Reset All Data", isPresented: $showingResetData) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    persistence.favorites = []
                    persistence.routes = []
                    persistence.scheduledDepartures = []
                    persistence.searchHistory = []
                    persistence.saveAll()
                }
            } message: {
                Text("This will permanently delete ALL app data including favorites, routes, schedules, and history. This cannot be undone.")
            }
        }
    }
}

// MARK: - Settings Components

struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(color)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Sub Views

struct LocationPermissionsView: View {
    var body: some View {
        List {
            Section("Required Permissions") {
                PermissionRow(
                    icon: "location.fill",
                    title: "Precise Location",
                    description: "Required for GPS spoofing to work",
                    status: .granted
                )
                PermissionRow(
                    icon: "location.circle.fill",
                    title: "Background Location",
                    description: "Allows spoofing while app is backgrounded",
                    status: .granted
                )
            }

            Section("How It Works") {
                Text("LiveLoc uses Apple's developer mode to install a location simulation profile. This requires:")
                VStack(alignment: .leading, spacing: 8) {
                    StepRow(number: 1, text: "Enable Developer Mode in Settings > Privacy & Security")
                    StepRow(number: 2, text: "Install LiveLoc via the desktop helper (Windows/macOS)")
                    StepRow(number: 3, text: "Trust the developer certificate in Settings > General > VPN & Device Management")
                    StepRow(number: 4, text: "Grant location permissions when prompted")
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("Location Permissions")
    }
}

struct PermissionRow: View {
    let icon: String
    let title: String
    let description: String
    let status: PermissionStatus

    enum PermissionStatus { case granted, denied, notDetermined }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.blue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Label(statusText, systemImage: statusIcon)
                .font(.caption)
                .foregroundColor(statusColor)
        }
    }

    var statusText: String {
        switch status {
        case .granted: return "Granted"
        case .denied: return "Denied"
        case .notDetermined: return "Not Asked"
        }
    }

    var statusIcon: String {
        switch status {
        case .granted: return "checkmark.circle.fill"
        case .denied: return "xmark.circle.fill"
        case .notDetermined: return "questionmark.circle.fill"
        }
    }

    var statusColor: Color {
        switch status {
        case .granted: return .green
        case .denied: return .red
        case .notDetermined: return .orange
        }
    }
}

struct StepRow: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 24, height: 24)
                Text("\(number)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            }
            .padding(.top, 2)

            Text(text)
                .font(.system(size: 15))
        }
    }
}

struct MapProviderView: View {
    @State private var selectedProvider = 0
    let providers = ["Apple Maps", "Mapbox", "OpenStreetMap"]

    var body: some View {
        List {
            Section("Map Provider") {
                ForEach(0..<providers.count, id: \.self) { index in
                    Button {
                        selectedProvider = index
                    } label: {
                        HStack {
                            Text(providers[index])
                            Spacer()
                            if selectedProvider == index {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }

            Section("Map Style") {
                ForEach(["Standard", "Satellite", "Hybrid"], id: \.self) { style in
                    Text(style)
                }
            }
        }
        .navigationTitle("Map Provider")
    }
}

struct SpeedCalibrationView: View {
    @State private var calibrationOffset = 0.0

    var body: some View {
        Form {
            Section("Speed Calibration") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Offset: \(calibrationOffset > 0 ? "+" : "")\(String(format: "%.1f", calibrationOffset))%")
                        .font(.system(size: 16, weight: .medium))

                    Slider(value: $calibrationOffset, in: -20...20, step: 0.5)
                        .tint(.orange)

                    Text("Adjust if simulated movement appears faster or slower than expected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            }

            Section("Presets") {
                ForEach([-10.0, -5.0, 0.0, 5.0, 10.0], id: \.self) { value in
                    Button {
                        calibrationOffset = value
                    } label: {
                        HStack {
                            Text("\(value > 0 ? "+" : "")\(Int(value))%")
                            Spacer()
                            if calibrationOffset == value {
                                Image(systemName: "checkmark").foregroundColor(.blue)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
        }
        .navigationTitle("Speed Calibration")
    }
}

struct FavoritesManagerView: View {
    @StateObject private var persistence = DataPersistence.shared
    @State private var showingDeleteAll = false

    var body: some View {
        List {
            if persistence.favorites.isEmpty {
                ContentUnavailableView("No Favorites", systemImage: "star", description: Text("Add locations to favorites from the main screen"))
            } else {
                ForEach(persistence.favorites) { favorite in
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                        VStack(alignment: .leading) {
                            Text(favorite.name)
                            if let addr = favorite.address {
                                Text(addr).font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        persistence.removeFavorite(persistence.favorites[index])
                    }
                }

                Section {
                    Button(role: .destructive) { showingDeleteAll = true } label: {
                        Text("Delete All Favorites")
                    }
                }
            }
        }
        .navigationTitle("Manage Favorites")
        .alert("Delete All Favorites", isPresented: $showingDeleteAll) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                persistence.favorites = []
                persistence.saveFavorites()
            }
        }
    }
}

struct RoutesManagerView: View {
    @StateObject private var persistence = DataPersistence.shared

    var body: some View {
        List {
            if persistence.routes.isEmpty {
                ContentUnavailableView("No Routes", systemImage: "point.topleft.down.curvedto.point.bottomright.forward", description: Text("Create routes from the Route Builder"))
            } else {
                ForEach(persistence.routes) { route in
                    NavigationLink {
                        RouteDetailView(route: route)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(route.name)
                                .font(.system(size: 16, weight: .medium))
                            Text("\(route.waypoints.count) waypoints · \(String(format: "%.1f km", route.totalDistance))")
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        persistence.removeRoute(persistence.routes[index])
                    }
                }
            }
        }
        .navigationTitle("Manage Routes")
    }
}

struct RouteDetailView: View {
    let route: MovementRoute

    var body: some View {
        List {
            Section("Info") {
                LabeledContent("Name", value: route.name)
                LabeledContent("Waypoints", value: "\(route.waypoints.count)")
                LabeledContent("Distance", value: String(format: "%.1f km", route.totalDistance))
                LabeledContent("Speed", value: "\(Int(route.speed)) km/h")
                LabeledContent("Duration", value: route.formattedDuration)
                LabeledContent("Loop", value: route.loop ? "Yes" : "No")
            }

            Section("Waypoints") {
                ForEach(Array(route.waypoints.enumerated()), id: \.element.id) { index, wp in
                    HStack {
                        Text("\(index + 1).")
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary)
                        VStack(alignment: .leading) {
                            Text(wp.name)
                            if let addr = wp.address {
                                Text(addr).font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(route.name)
    }
}

struct HistoryView: View {
    @StateObject private var persistence = DataPersistence.shared
    @State private var showingClear = false

    var body: some View {
        List {
            if persistence.searchHistory.isEmpty {
                ContentUnavailableView("No History", systemImage: "clock", description: Text("Your search history will appear here"))
            } else {
                ForEach(persistence.searchHistory) { item in
                    Button {
                        // Would select on map
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundColor(.purple)
                            VStack(alignment: .leading) {
                                Text(item.name)
                                if let addr = item.address {
                                    Text(addr).font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        persistence.searchHistory.remove(at: index)
                    }
                    persistence.saveHistory()
                }

                Section {
                    Button(role: .destructive) { showingClear = true } label: {
                        Text("Clear All History")
                    }
                }
            }
        }
        .navigationTitle("Search History")
        .alert("Clear History", isPresented: $showingClear) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) { persistence.clearHistory() }
        }
    }
}

struct DeveloperOptionsView: View {
    @StateObject private var spoofer = LocationSpoofer.shared
    @State private var showingLogs = false

    var body: some View {
        List {
            Section("Debug Info") {
                LabeledContent("Spoofing State", value: spoofer.state.description)
                LabeledContent("Is Active", value: spoofer.isSpoofingActive ? "Yes" : "No")
                if let loc = spoofer.currentSpoofedLocation {
                    LabeledContent("Spoofed Location", value: "\(loc.coordinate.latitude), \(loc.coordinate.longitude)")
                }
                if let loc = spoofer.realLocation {
                    LabeledContent("Real Location", value: "\(loc.coordinate.latitude), \(loc.coordinate.longitude)")
                }
            }

            Section("Actions") {
                Button("Print State to Console") {
                    print("Spoofer State: \(spoofer.state)")
                }
                Button("Simulate Location Update") {
                    // Test hook
                }
                Button("View Logs") { showingLogs = true }
            }

            Section("System-Wide Spoofing") {
                Text("Requires special entitlements (com.apple.private.location.location-services.simulate)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("Available on simulator: \(SystemLocationSpoofer().isSystemWideSpoofingAvailable() ? "Yes" : "No")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Developer Options")
        .sheet(isPresented: $showingLogs) {
            NavigationStack {
                Text("Debug logs would appear here")
                    .navigationTitle("Logs")
            }
        }
    }
}

// MARK: - Export Document

import UniformTypeIdentifiers

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}