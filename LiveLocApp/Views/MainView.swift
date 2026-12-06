import SwiftUI
import MapKit
import CoreLocation

struct MainView: View {
    @StateObject private var viewModel = MainViewModel()
    @StateObject private var routeBuilderVM = RouteBuilderViewModel()
    @StateObject private var scheduleVM = ScheduleViewModel()

    var body: some View {
        ZStack {
            MapView(viewModel: viewModel)
                .ignoresSafeArea()

            VStack {
                TopBarView(viewModel: viewModel)
                Spacer()
                BottomSheetView(viewModel: viewModel, routeBuilderVM: routeBuilderVM, scheduleVM: scheduleVM)
            }
        }
        .sheet(isPresented: $viewModel.showingSubscription) {
            SubscriptionView()
        }
        .sheet(isPresented: $viewModel.showingSettings) {
            SettingsView()
        }
        .environmentObject(viewModel)
        .environmentObject(routeBuilderVM)
        .environmentObject(scheduleVM)
    }
}

// MARK: - Map View

struct MapView: View {
    @ObservedObject var viewModel: MainViewModel
    @State private var mapType: MKMapType = .standard

    var body: some View {
        Map(coordinateRegion: $viewModel.mapRegion,
            showsUserLocation: true,
            userTrackingMode: .constant(.none),
            annotationItems: mapAnnotations) { annotation in
            MapAnnotation(coordinate: annotation.coordinate) {
                MapAnnotationView(annotation: annotation)
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .overlay(alignment: .topTrailing) {
            MapControlsView(mapType: $mapType)
                .padding()
        }
    }

    private var mapAnnotations: [MapAnnotationItem] {
        var items: [MapAnnotationItem] = []

        if let selected = viewModel.selectedLocation {
            items.append(MapAnnotationItem(
                id: selected.id,
                coordinate: selected.coordinate,
                title: selected.name,
                type: .selected
            ))
        }

        for favorite in DataPersistence.shared.favorites {
            items.append(MapAnnotationItem(
                id: favorite.id,
                coordinate: favorite.coordinate,
                title: favorite.name,
                type: .favorite
            ))
        }

        if let route = routeBuilderVM.previewRoute {
            for (index, wp) in route.waypoints.enumerated() {
                items.append(MapAnnotationItem(
                    id: wp.id,
                    coordinate: wp.coordinate,
                    title: "\(index + 1). \(wp.name)",
                    type: .waypoint(index: index)
                ))
            }
        }

        return items
    }
}

struct MapAnnotationItem: Identifiable {
    let id: UUID
    let coordinate: CLLocationCoordinate2D
    let title: String
    let type: AnnotationType

    enum AnnotationType {
        case selected
        case favorite
        case waypoint(index: Int)
    }
}

struct MapAnnotationView: View {
    let annotation: MapAnnotationItem

    var body: some View {
        ZStack {
            switch annotation.type {
            case .selected:
                Circle()
                    .fill(Color.blue)
                    .frame(width: 40, height: 40)
                    .shadow(radius: 4)
                Image(systemName: "location.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)

            case .favorite:
                Circle()
                    .fill(Color.yellow)
                    .frame(width: 32, height: 32)
                    .shadow(radius: 3)
                Image(systemName: "star.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.orange)

            case .waypoint(let index):
                ZStack {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 28, height: 28)
                    Text("\(index + 1)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
    }
}

struct MapControlsView: View {
    @Binding var mapType: MKMapType

    var body: some View {
        VStack(spacing: 8) {
            Menu {
                Button("Standard") { mapType = .standard }
                Button("Satellite") { mapType = .satellite }
                Button("Hybrid") { mapType = .hybrid }
            } label: {
                Image(systemName: "map")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.primary)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .shadow(radius: 2)
            }

            Button {
                // Center on real location
            } label: {
                Image(systemName: "location.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.primary)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .shadow(radius: 2)
            }
        }
    }
}

// MARK: - Top Bar

struct TopBarView: View {
    @ObservedObject var viewModel: MainViewModel
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LiveLoc")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text(viewModel.spoofingStateDescription)
                        .font(.caption)
                        .foregroundColor(viewModel.isSpoofingActive ? .green : .secondary)
                }
                Spacer()
                HStack(spacing: 12) {
                    if viewModel.isSpoofingActive {
                        Button {
                            viewModel.quickReturnToReal()
                        } label: {
                            Label("Return", systemImage: "arrow.uturn.backward")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.red, in: Capsule())
                        }
                    }
                    Button {
                        viewModel.showingSubscription = true
                    } label: {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.yellow)
                    }
                    Button {
                        viewModel.showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.primary)
                    }
                }
            }

            SearchBarView(query: $viewModel.searchQuery, isFocused: $isSearchFocused, results: viewModel.searchResults, isSearching: viewModel.isSearching) { item in
                viewModel.selectSearchResult(item)
                isSearchFocused = false
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .background(
            LinearGradient(
                colors: [Color(.systemBackground), Color(.systemBackground).opacity(0)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
        )
    }
}

struct SearchBarView: View {
    @Binding var query: String
    @FocusState.Binding var isFocused: Bool
    let results: [MKMapItem]
    let isSearching: Bool
    let onSelect: (MKMapItem) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search places, addresses...", text: $query)
                    .focused($isFocused)
                    .textInputAutocapitalization(.never)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

            if isFocused && !results.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(results, id: \.self) { item in
                            Button {
                                onSelect(item)
                            } label: {
                                HStack {
                                    Image(systemName: item.pointOfInterestCategory?.iconName ?? "mappin.circle")
                                        .foregroundColor(.blue)
                                        .frame(width: 24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name ?? "Unknown")
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundColor(.primary)
                                        if let address = item.placemark.title {
                                            Text(address)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                            }
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .frame(maxHeight: 200)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                .shadow(radius: 4)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}

// MARK: - Bottom Sheet

struct BottomSheetView: View {
    @ObservedObject var viewModel: MainViewModel
    @ObservedObject var routeBuilderVM: RouteBuilderViewModel
    @ObservedObject var scheduleVM: ScheduleViewModel
    @State private var sheetHeight: CGFloat = 120
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            DragHandle()
                .gesture(dragGesture)

            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isSpoofingActive {
                        ActiveSpoofingCard(viewModel: viewModel)
                    } else if viewModel.selectedLocation != nil && viewModel.showingLocationDetail {
                        LocationDetailCard(viewModel: viewModel)
                    } else {
                        QuickActionsCard(viewModel: viewModel)
                    }

                    if !DataPersistence.shared.favorites.isEmpty {
                        FavoritesCard(viewModel: viewModel)
                    }

                    PresetLocationsCard(viewModel: viewModel)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .frame(height: max(120, sheetHeight + dragOffset))
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(radius: 10)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = max(-300, min(0, value.translation.height))
            }
            .onEnded { value in
                withAnimation(.spring()) {
                    if value.translation.height < -100 {
                        sheetHeight = 400
                    } else if value.translation.height > 100 {
                        sheetHeight = 120
                    }
                    dragOffset = 0
                }
            }
    }
}

struct DragHandle: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2.5)
            .fill(Color.secondary.opacity(0.4))
            .frame(width: 36, height: 5)
            .padding(.vertical, 10)
    }
}

// MARK: - Cards

struct ActiveSpoofingCard: View {
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: viewModel.isSpoofingActive ? "location.fill" : "location.slash")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(viewModel.isSpoofingActive ? .green : .red)
                Text(viewModel.spoofingStateDescription)
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                if let remaining = viewModel.remainingHours {
                    Text("\(Int(remaining))h left")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: Capsule())
                }
            }

            Button {
                viewModel.quickReturnToReal()
            } label: {
                Label("Return to Real Location", systemImage: "arrow.uturn.backward.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.red, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundColor(.white)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct LocationDetailCard: View {
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        guard let location = viewModel.selectedLocation else { return AnyView(EmptyView()) }

        return AnyView(
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(location.name)
                            .font(.system(size: 18, weight: .bold))
                        if let address = location.address {
                            Text(address)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }
                    Spacer()
                    Button {
                        viewModel.toggleFavorite(location)
                    } label: {
                        Image(systemName: viewModel.isFavorite ? "star.fill" : "star")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(viewModel.isFavorite ? .yellow : .secondary)
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        viewModel.activateSelectedLocation()
                    } label: {
                        Label("Teleport", systemImage: "bolt.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.blue, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundColor(.white)
                    }

                    Button {
                        viewModel.startMovementForSelected()
                    } label: {
                        Label("Add to Route", systemImage: "point.topleft.down.curvedto.point.bottomright.forward.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        )
    }
}

struct QuickActionsCard: View {
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.system(size: 16, weight: .semibold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickActionButton(icon: "location.fill", title: "Teleport", color: .blue) {
                    // Handled by search selection
                }
                QuickActionButton(icon: "point.topleft.down.curvedto.point.bottomright.forward.fill", title: "Create Route", color: .green) {
                    viewModel.showingRouteBuilder = true
                }
                QuickActionButton(icon: "calendar.badge.clock", title: "Schedule", color: .orange) {
                    viewModel.showingSchedule = true
                }
                QuickActionButton(icon: "star.fill", title: "Favorites", color: .yellow) {
                    // Scroll to favorites
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(color)
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct FavoritesCard: View {
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Favorites")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text("\(DataPersistence.shared.favorites.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(DataPersistence.shared.favorites) { favorite in
                        FavoriteItemView(favorite: favorite) {
                            viewModel.selectLocation(favorite)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct FavoriteItemView: View {
    let favorite: SpoofedLocation
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(Color.yellow.opacity(0.2))
                        .frame(width: 50, height: 50)
                    Image(systemName: "star.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.yellow)
                }
                Text(favorite.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
            .frame(width: 80)
        }
        .buttonStyle(.plain)
    }
}

struct PresetLocationsCard: View {
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popular Destinations")
                .font(.system(size: 16, weight: .semibold))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 12) {
                ForEach(SearchService.shared.getPresetLocations()) { preset in
                    PresetLocationButton(preset: preset) {
                        viewModel.quickTeleportToPreset(preset)
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct PresetLocationButton: View {
    let preset: SpoofedLocation
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.15))
                        .frame(width: 56, height: 56)
                    Image(systemName: "airplane")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.blue)
                }
                Text(preset.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}