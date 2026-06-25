import SwiftUI
import WazeWeatherTripCore

struct TripPlannerView: View {
    @StateObject private var locationManager: LocationManager
    @StateObject private var viewModel: TripPlannerViewModel

    init() {
        let manager = LocationManager()
        _locationManager = StateObject(wrappedValue: manager)
        _viewModel = StateObject(wrappedValue: TripPlannerViewModel(locationManager: manager))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Trip") {
                    TextField("Destination", text: $viewModel.destinationQuery)
                    DatePicker("Departure", selection: $viewModel.departure)
                }

                Section {
                    Button {
                        Task { await viewModel.planTrip() }
                    } label: {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text("Plan Trip")
                        }
                    }
                    .disabled(viewModel.destinationQuery.isEmpty || viewModel.isLoading)
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }

                if let trip = viewModel.trip {
                    Section {
                        TripMapView(trip: trip)
                            .frame(height: 240)
                            .listRowInsets(EdgeInsets())
                    }

                    Section("Weather along the way") {
                        WeatherTimelineView(trip: trip)
                    }

                    Section {
                        Button("Start Navigation in Waze") {
                            viewModel.startInWaze()
                        }
                    }
                }
            }
            .navigationTitle("Waze Weather Trip")
            .onAppear { locationManager.requestAuthorization() }
        }
    }
}

#Preview {
    TripPlannerView()
}
