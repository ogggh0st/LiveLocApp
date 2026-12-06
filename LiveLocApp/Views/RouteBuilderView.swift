import SwiftUI
import MapKit
import CoreLocation

struct RouteBuilderView: View {
    @EnvironmentObject var viewModel: MainViewModel
    @EnvironmentObject var routeBuilderVM: RouteBuilderViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                RouteMapView(routeBuilderVM: routeBuilderVM)
                    .ignoresSafeArea()

                VStack {
                    Spacer()
                    RouteBuilderBottomSheet(routeBuilderVM: routeBuilderVM)
                }
            }
            .navigationTitle("Route Builder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Clear All", role: .destructive) { routeBuilderVM.clearWaypoints() }
                        Button("Reverse Route") { routeBuilderVM.reverseWaypoints() }
                        Divider()
                        ForEach(RouteBuilderViewModel.PresetRoute.samples) { preset in
                            Button(preset.name) { routeBuilderVM.loadPresetRoute(preset) }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
}

// MARK: - Route Map

struct RouteMapView: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060),
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )

    var body: some View {
        Map(coordinateRegion: $mapRegion,
            annotationItems: annotations) { annotation in
            MapAnnotation(coordinate: annotation.coordinate) {
                RouteAnnotationView(annotation: annotation)
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .overlay(alignment: .topTrailing) {
            if let route = routeBuilderVM.previewRoute {
                RouteInfoOverlay(route: route)
                    .padding()
            }
        }
        .onChange(of: routeBuilderVM.waypoints) { _, newWaypoints in
            if let first = newWaypoints.first {
                withAnimation(.easeInOut(duration: 0.5)) {
                    mapRegion = MKCoordinateRegion(
                        center: first.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                    )
                }
            }
        }
    }

    private var annotations: [RouteAnnotationItem] {
        var items: [RouteAnnotationItem] = []
        for (index, wp) in routeBuilderVM.waypoints.enumerated() {
            items.append(RouteAnnotationItem(
                id: wp.id,
                coordinate: wp.coordinate,
                title: "\(index + 1). \(wp.name)",
                index: index
            ))
        }
        return items
    }
}

struct RouteAnnotationItem: Identifiable {
    let id: UUID
    let coordinate: CLLocationCoordinate2D
    let title: String
    let index: Int
}

struct RouteAnnotationView: View {
    let annotation: RouteAnnotationItem

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.green)
                .frame(width: 36, height: 36)
                .shadow(radius: 3)
            Text("\(annotation.index + 1)")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
    }
}

struct RouteInfoOverlay: View {
    let route: MovementRoute

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "point.topleft.down.curvedto.point.bottomright.forward.fill")
                    .foregroundColor(.green)
                Text("\(route.waypoints.count) waypoints")
                    .font(.system(size: 14, weight: .medium))
                Spacer()
                Text(String(format: "%.1f km", route.totalDistance))
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundColor(.green)
            }

            HStack {
                Image(systemName: "speedometer")
                    .foregroundColor(.blue)
                Text("\(Int(route.speed)) km/h")
                    .font(.system(size: 14, weight: .medium))
                Spacer()
                Text(route.formattedDuration)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundColor(.blue)
            }

            if route.loop {
                Label("Loop", systemImage: "repeat")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.2), in: Capsule())
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 4)
    }
}

// MARK: - Bottom Sheet

struct RouteBuilderBottomSheet: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel

    var body: some View {
        VStack(spacing: 0) {
            DragHandle()

            ScrollView {
                VStack(spacing: 16) {
                    RouteNameSection(routeBuilderVM: routeBuilderVM)
                    WaypointsList(routeBuilderVM: routeBuilderVM)
                    RouteSettingsSection(routeBuilderVM: routeBuilderVM)
                    ActionButtons(routeBuilderVM: routeBuilderVM)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(radius: 10)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }
}

struct RouteNameSection: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Route Name")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.secondary)

            TextField("My Route", text: $routeBuilderVM.routeName)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 16, weight: .medium))
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct WaypointsList: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Waypoints (\(routeBuilderVM.waypoints.count))")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                if routeBuilderVM.waypoints.count >= 2 {
                    Label("Ready", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }

            if routeBuilderVM.waypoints.isEmpty {
                EmptyWaypointsView()
            } else {
                ForEach(Array(routeBuilderVM.waypoints.enumerated()), id: \.element.id) { index, waypoint in
                    WaypointRow(
                        index: index,
                        waypoint: waypoint,
                        isFirst: index == 0,
                        isLast: index == routeBuilderVM.waypoints.count - 1,
                        onDelete: { routeBuilderVM.removeWaypoint(at: index) },
                        onMoveUp: { if index > 0 { routeBuilderVM.moveWaypoint(from: index, to: index - 1) } },
                        onMoveDown: { if index < routeBuilderVM.waypoints.count - 1 { routeBuilderVM.moveWaypoint(from: index, to: index + 1) } }
                    )
                }
            }

            Button {
                // Add waypoint - would open search
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Waypoint")
                }
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                .foregroundColor(.blue)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct EmptyWaypointsView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "point.topleft.down.curvedto.point.bottomright.forward")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("No waypoints yet")
                .font(.system(size: 15, weight: .medium))
            Text("Tap 'Add Waypoint' to start building your route")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

struct WaypointRow: View {
    let index: Int
    let waypoint: SpoofedLocation
    let isFirst: Bool
    let isLast: Bool
    let onDelete: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(indexColor)
                    .frame(width: 32, height: 32)
                Text("\(index + 1)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(waypoint.name)
                    .font(.system(size: 15, weight: .medium))
                if let address = waypoint.address {
                    Text(address)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                if !isFirst {
                    Button(action: onMoveUp) {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                if !isLast {
                    Button(action: onMoveDown) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }

    private var indexColor: Color {
        if isFirst { return .green }
        if isLast { return .red }
        return .blue
    }
}

struct RouteSettingsSection: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Settings")
                .font(.system(size: 16, weight: .semibold))

            VStack(spacing: 16) {
                HStack {
                    Label("Speed", systemImage: "speedometer")
                        .font(.system(size: 15, weight: .medium))
                    Spacer()
                    Button {
                        routeBuilderVM.showingSpeedPicker = true
                    } label: {
                        Text("\(Int(routeBuilderVM.speed)) km/h")
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1), in: Capsule())
                    }
                }

                Toggle(isOn: $routeBuilderVM.isLoop) {
                    Label("Loop Route", systemImage: "repeat")
                        .font(.system(size: 15, weight: .medium))
                }
                .tint(.green)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ActionButtons: View {
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel

    var body: some View {
        VStack(spacing: 12) {
            if routeBuilderVM.canStart {
                Button {
                    routeBuilderVM.startMovement()
                } label: {
                    Label(routeBuilderVM.isBuilding ? "Starting..." : "Start Movement", systemImage: "play.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(routeBuilderVM.isBuilding ? Color.gray : Color.green, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundColor(.white)
                }
                .disabled(routeBuilderVM.isBuilding)
            }

            if routeBuilderVM.canSave {
                Button {
                    routeBuilderVM.showingNameEntry = true
                } label: {
                    Label("Save Route", systemImage: "square.and.arrow.down.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundColor(.white)
                }
            }
        }
        .alert("Save Route", isPresented: $routeBuilderVM.showingNameEntry) {
            TextField("Route Name", text: $routeBuilderVM.routeName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { routeBuilderVM.saveRoute() }
        }
    }
}

// MARK: - Speed Picker Sheet

struct SpeedPickerView: View {
    @Binding var speed: Double
    @Environment(\.dismiss) private var dismiss

    let speeds = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 30, 40, 50, 60, 80, 100, 120, 150]

    var body: some View {
        NavigationStack {
            List {
                ForEach(speeds, id: \.self) { s in
                    Button {
                        speed = Double(s)
                        dismiss()
                    } label: {
                        HStack {
                            Text("\(s) km/h")
                                .font(.system(size: 16, weight: .medium))
                            Spacer()
                            if Int(speed) == s {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Movement Speed")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}