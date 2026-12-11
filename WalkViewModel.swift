import Foundation
import CoreLocation

enum DirectionChoice: String, CaseIterable, Identifiable {
    case compass, north, east, south, west

    var id: String { rawValue }

    var label: String {
        switch self {
        case .compass: return "Départ : boussole"
        case .north: return "Départ : nord"
        case .east: return "Départ : est"
        case .south: return "Départ : sud"
        case .west: return "Départ : ouest"
        }
    }

    func bearing(compass: Double?) -> Double {
        switch self {
        case .compass: return compass ?? 0
        case .north: return 0
        case .east: return 90
        case .south: return 180
        case .west: return 270
        }
    }
}

@MainActor
final class WalkViewModel: ObservableObject {
    @Published var hours: Double = 1.0
    @Published var speed: Double = 5.0
    @Published var direction: DirectionChoice = .compass
    @Published var isComputing = false
    @Published var statusText = ""
    @Published var result: WalkResult?
    @Published var errorMessage: String?

    func compute(from location: CLLocation, compassHeading: Double?) {
        guard !isComputing else { return }
        isComputing = true
        errorMessage = nil
        statusText = "Démarrage…"

        let start = location.coordinate
        let hours = self.hours
        let speed = self.speed
        let bearing = direction.bearing(compass: compassHeading)

        Task {
            let engine = WalkEngine()
            engine.onProgress = { [weak self] text in
                Task { @MainActor in self?.statusText = text }
            }
            do {
                let r = try await engine.compute(start: start, hours: hours, speedKmh: speed, startBearing: bearing)
                self.result = r
                self.statusText = ""
            } catch {
                self.errorMessage = error.localizedDescription
                self.statusText = ""
            }
            self.isComputing = false
        }
    }
}
