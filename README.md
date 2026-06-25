# Waze Weather Trip

An iOS app that previews the weather you'll encounter at each point along a driving trip,
based on when you're predicted to actually be there — then hands off to Waze for the real
turn-by-turn navigation.

## Why this architecture

**Waze has no public API.** There is no documented, supported way for a third-party app to
read a live route, ETA, or trip progress out of Waze. The only public, documented integration
point is Waze's [deep link scheme](https://developers.google.com/waze/deeplinks)
(`https://waze.com/ul?ll=<lat>,<lon>&navigate=yes`), which *launches* Waze to navigate
somewhere — it doesn't expose anything back. Waze also always begins navigation from the
device's actual current location; there's no way to hand it a custom origin.

So this app:
1. Computes its own route (via MapKit/`MKDirections`) between an origin and destination —
   independently of Waze.
2. Samples that route into time-spaced waypoints and looks up the weather forecast for each
   one at the time you're expected to arrive there.
3. Shows you that weather preview on a map and timeline.
4. Lets you tap **Start Navigation in Waze**, which deep-links into the real Waze app to
   actually drive the trip.

The weather preview and the live Waze navigation are two independent systems connected only
by the destination coordinate — there's no live sync between them while driving (Waze doesn't
allow it).

## Weather provider

Apple WeatherKit needs a paid Apple Developer Program membership and the WeatherKit capability
enabled for your bundle ID, which isn't set up yet. So weather lookups default to
[Open-Meteo](https://open-meteo.com/), a free, no-API-key forecast service, via
`OpenMeteoWeatherProvider`. Everything is built behind a `WeatherProvider` protocol
(`ios/WazeWeatherTripCore/Sources/WazeWeatherTripCore/WeatherProvider.swift`), so switching to
real Apple Weather later is a one-line change — see "Switching to Apple WeatherKit" below.

## Project layout

```
ios/
  WazeWeatherTripCore/        Pure Swift package (Foundation only, no Apple-only frameworks).
                               Models, route sampling, the weather-provider abstraction, the
                               Open-Meteo adapter, and the Waze deep-link builder. Has a full
                               unit test suite and can be checked with `swift test` alone,
                               without opening Xcode.
  WazeWeatherTripApp/         SwiftUI/MapKit/CoreLocation/WeatherKit app source. Not a
                               buildable project by itself — see setup below to drop it into
                               a real Xcode project.
```

### `WazeWeatherTripCore` contents
- `Coordinate`, `RoutePoint`, `Waypoint`, `Trip`, `WeatherSnapshot`, `TripWeatherCondition` — models.
- `RouteSampler` — turns a raw route (start/end + intermediate points with distance/time offsets)
  into evenly time-spaced waypoints, interpolating position between known points.
- `WeatherProvider` — protocol any weather backend implements.
- `OpenMeteoWeatherProvider` — default implementation, no API key required.
- `TripWeatherPlanner` — orchestrates sampling + concurrent weather lookups into a `Trip`.
- `WazeDeepLink` — builds the `https://waze.com/ul?...` navigation URL.

### `WazeWeatherTripApp` contents
- `WazeWeatherTripApp.swift` — `@main` app entry point.
- `ViewModels/TripPlannerViewModel.swift` — wires location, MapKit routing, and weather planning
  together; exposes `planTrip()` and `startInWaze()`.
- `Views/` — `TripPlannerView` (form), `TripMapView` (route + weather pins), `WeatherTimelineView`
  / `WaypointRow` (the per-waypoint forecast list).
- `Services/LocationManager.swift` — async/await wrapper around `CLLocationManager`.
- `Services/MapKitRouteProvider.swift` — computes the route via `MKDirections` and converts it to
  `RoutePoint`s (note: MapKit only exposes total route duration, not per-segment timing, so
  per-point ETAs are approximated assuming a uniform average speed across the route).
- `Services/AppleWeatherKitProvider.swift` — the real WeatherKit adapter, ready to enable once you
  have the capability set up (see below).

## Setup: building the iOS app in Xcode

This was written and organized in a Linux sandbox with no Xcode/Swift toolchain available, so
**none of this has been compiled.** The `WazeWeatherTripCore` package follows standard,
well-established Foundation APIs and should be verified first (see below); the SwiftUI/MapKit/
WeatherKit app layer follows standard documented Apple APIs but should be treated as a first
draft — please report back any build errors in Xcode and I'll fix them.

1. **Verify the core logic first** (fast, no Xcode needed if you have the Xcode Command Line
   Tools installed — `xcode-select --install`):
   ```
   cd ios/WazeWeatherTripCore
   swift test
   ```
2. **Create the Xcode project:**
   - File > New > Project > iOS > App. Interface: SwiftUI. Name it `WazeWeatherTrip`.
   - Set the deployment target to **iOS 17.0** (needed for the SwiftUI `Map`/`MapPolyline` API
     used in `TripMapView`; WeatherKit itself only needs iOS 16).
3. **Add the Core package:** File > Add Package Dependencies > Add Local… > select
   `ios/WazeWeatherTripCore`. Add `WazeWeatherTripCore` to the app target.
4. **Add the app source:** delete the placeholder `ContentView.swift`/`App.swift` Xcode
   generated, then drag the contents of `ios/WazeWeatherTripApp/` (the `.swift` files and
   `Services`/`Views`/`ViewModels` folders) into the project navigator, adding them to the app
   target.
5. **Add a location usage description:** in the target's Info tab (or Info.plist), add
   `NSLocationWhenInUseUsageDescription` with a string like "Used to start your route from your
   current location."
6. Build and run on a simulator or device.

## Switching to Apple WeatherKit

1. In the [Apple Developer portal](https://developer.apple.com/account), under Identifiers,
   enable the **WeatherKit** capability for this app's bundle ID.
2. In Xcode, Signing & Capabilities tab > "+ Capability" > add **WeatherKit**.
3. In `ios/WazeWeatherTripApp/ViewModels/TripPlannerViewModel.swift`, change the default
   `weatherProvider` argument from `OpenMeteoWeatherProvider()` to `AppleWeatherKitProvider()`.
4. Double-check the `WeatherKit.WeatherCondition` case names referenced in
   `Services/AppleWeatherKitProvider.swift` against Xcode's autocomplete — that file was written
   without access to live WeatherKit docs, so verify it against the current SDK before relying on it.

## Known limitations

- Per-waypoint ETA is an average-speed approximation (see `MapKitRouteProvider` above), not
  Waze's actual real-time, traffic-aware ETA — Waze doesn't expose that data to other apps.
- The weather preview is generated when you tap "Plan Trip"; it does not update live as you
  drive, since there's no channel for this app to know your live progress once you've handed
  off to Waze.
- Nothing in this repo has been compiled or run. Treat it as a structured first draft to open in
  Xcode and iterate on.
