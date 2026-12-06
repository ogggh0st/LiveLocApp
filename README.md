# LiveLoc iOS App

A location spoofer for iOS that works without jailbreak, inspired by [liveloc.io](https://liveloc.io).

## Features

- **Teleport**: Instantly change your GPS location to anywhere in the world
- **Movement Routes**: Create multi-point routes with customizable speeds
- **Scheduled Departures**: Automatically teleport or start routes at specific times
- **Favorites & History**: Save and quickly access frequent locations
- **Subscription Tiers**: Essential (48h/month) and Unlimited plans
- **Real Return**: One-tap restoration to actual GPS location

## Architecture

```
LiveLocApp/
├── Models/           # Core data models (SpoofedLocation, MovementRoute, etc.)
├── Views/            # SwiftUI views (Main, RouteBuilder, Schedule, Settings, etc.)
├── ViewModels/       # MVVM view models
├── Services/         # Business logic (LocationSpoofer, DataPersistence, SearchService)
├── Utilities/        # Helpers and extensions
└── Resources/        # Info.plist, assets
```

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+

## Building

### Option 1: Xcode (Recommended)

1. Install [xcodegen](https://github.com/xcodegen/xcodegen):
   ```bash
   brew install xcodegen
   ```

2. Generate the Xcode project:
   ```bash
   cd LiveLocApp
   xcodegen generate
   ```

3. Open `LiveLocApp.xcodeproj` in Xcode

4. Select your development team in Signing & Capabilities

5. Build and run on device (simulator has limited location spoofing capabilities)

### Option 2: Swift Package Manager

```bash
cd LiveLocApp
swift build
```

## System-Wide GPS Spoofing

**Important**: The iOS app as built uses in-app location simulation. For true system-wide GPS spoofing (affecting all apps like Snapchat, Find My, Life360, etc.), you need:

1. **Developer Mode** enabled on iOS (Settings → Privacy & Security → Developer Mode)
2. **Special entitlements** - `com.apple.private.location.location-services.simulate`
3. **Sideloading** via the Windows/macOS helper app that:
   - Connects to iPhone via USB
   - Signs the app with your Apple Developer certificate
   - Installs it on the device

The Windows helper app is a separate project (see `WindowsHelper/` if created).

## Project Structure

### Core Models
- `SpoofedLocation` - A location with name, coordinate, address, favorite status
- `MovementRoute` - Multi-waypoint routes with speed, loop, duration calculations
- `ScheduledDeparture` - Time-based triggers for teleport or route start
- `UserSubscription` - Tier management with usage tracking

### Services
- `LocationSpoofer` - Core spoofing engine with teleport, movement, scheduling
- `DataPersistence` - UserDefaults-based storage for favorites, routes, schedules
- `SearchService` - MapKit-based search with completions and reverse geocoding

### Views
- `MainView` - Map + search + bottom sheet with quick actions
- `RouteBuilderView` - Visual route editor with waypoint management
- `ScheduleView` - Calendar-style scheduled departure management
- `SubscriptionView` - Tier comparison and purchase flow
- `SettingsView` - Permissions, data management, developer options

## Subscription Tiers

| Feature | Essential (€9.99/mo) | Unlimited (€24.99/mo) |
|---------|---------------------|----------------------|
| Simulated time | 48 hours/month | Unlimited |
| Teleport | ✓ | ✓ |
| Real return | ✓ | ✓ |
| Favorites | ✓ | ✓ |
| Movement routes | ✗ | ✓ |
| Scheduled departures | ✗ | ✓ |
| Vehicle circuits | ✗ | ✓ |
| Premium POIs | ✗ | ✓ |

## License

This project is for educational purposes. Commercial use requires proper licensing and compliance with Apple's terms of service.