import SwiftUI
import MapKit

struct ContentView: View {
    @StateObject private var loc = LocationManager()
    @StateObject private var vm = WalkViewModel()
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $position) {
                UserAnnotation()
                if let r = vm.result {
                    MapPolyline(coordinates: r.path)
                        .stroke(.blue, lineWidth: 5)
                    Marker("Arrivée", systemImage: "flag.checkered", coordinate: r.end)
                        .tint(.red)
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .ignoresSafeArea()

            panel
        }
        .onAppear { loc.start() }
        .onChange(of: vm.result?.id) { _, _ in
            if let r = vm.result { fit(r.path) }
        }
    }

    private var panel: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Durée de marche")
                Spacer()
                Text(formatHours(vm.hours)).bold()
            }
            Slider(value: $vm.hours, in: 0.25...8, step: 0.25)

            HStack {
                Picker("Départ", selection: $vm.direction) {
                    ForEach(DirectionChoice.allCases) { d in
                        Text(d.label).tag(d)
                    }
                }
                .pickerStyle(.menu)
                Spacer()
                Stepper(value: $vm.speed, in: 2...8, step: 0.5) {
                    Text("\(vm.speed, specifier: "%.1f") km/h")
                }
                .fixedSize()
            }

            Text("Cycle : Gauche · Gauche · Droite · Droite")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Button {
                if let l = loc.location {
                    vm.compute(from: l, compassHeading: loc.heading)
                }
            } label: {
                if vm.isComputing {
                    ProgressView().frame(maxWidth: .infinity)
                } else {
                    Label("Calculer mon point d'arrivée", systemImage: "figure.walk")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(loc.location == nil || vm.isComputing)

            if loc.location == nil {
                Text("En attente du signal GPS… (autorise la localisation)")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }

            if !vm.statusText.isEmpty {
                Text(vm.statusText).font(.footnote).foregroundStyle(.secondary)
            }

            if let err = vm.errorMessage {
                Text(err).font(.footnote).foregroundStyle(.red)
            }

            if let r = vm.result {
                VStack(spacing: 6) {
                    Text("\(r.distance / 1000, specifier: "%.2f") km parcourus · \(r.turns) virages")
                        .font(.subheadline)
                    Button("Ouvrir l'arrivée dans Plans") { openInMaps(r.end) }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private func formatHours(_ h: Double) -> String {
        let total = Int((h * 60).rounded())
        let hh = total / 60
        let mm = total % 60
        if hh == 0 { return "\(mm) min" }
        if mm == 0 { return "\(hh) h" }
        return "\(hh) h \(String(format: "%02d", mm))"
    }

    private func fit(_ coords: [CLLocationCoordinate2D]) {
        guard let first = coords.first else { return }
        var minLat = first.latitude, maxLat = first.latitude
        var minLon = first.longitude, maxLon = first.longitude
        for c in coords {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2,
                                            longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(latitudeDelta: max((maxLat - minLat) * 1.6, 0.005),
                                    longitudeDelta: max((maxLon - minLon) * 1.6, 0.005))
        position = .region(MKCoordinateRegion(center: center, span: span))
    }

    private func openInMaps(_ c: CLLocationCoordinate2D) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: c))
        item.name = "Arrivée ZigZag"
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}
