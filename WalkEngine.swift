import Foundation
import CoreLocation

enum Turn {
    case left
    case right
}

struct WalkResult: Identifiable {
    let id = UUID()
    let path: [CLLocationCoordinate2D]
    let end: CLLocationCoordinate2D
    let distance: Double
    let turns: Int
}

/// Moteur du jeu : applique le cycle  G, G, D, D, G, G, D, D ...
///
/// RÈGLES (modifiables ici) :
///  - À chaque intersection (2 sorties ou plus hors voie d'arrivée), on prend
///    la PREMIÈRE voie du côté voulu = celle la plus proche du tout droit.
///  - S'il n'y a pas de voie du côté voulu, on continue tout droit
///    (la prochaine étape du cycle n'est pas consommée).
///  - Cul-de-sac : demi-tour.
///  - Un virage simple (une seule sortie) n'est pas une intersection.
final class WalkEngine {
    static let cycle: [Turn] = [.left, .left, .right, .right]
    /// En dessous de cet angle (°), une voie est considérée "tout droit".
    static let straightThreshold = 20.0

    let graph = WalkGraph()
    let loadRadius = 2000.0      // rayon téléchargé à chaque fois (m)
    let reloadDistance = 1200.0  // on recharge quand on s'éloigne de ça du dernier centre (m)
    var onProgress: (@Sendable (String) -> Void)?

    private func ensureLoaded(near c: CLLocationCoordinate2D) async throws {
        let covered = graph.loadedCenters.contains { Geo.distance($0, c) < reloadDistance }
        if covered { return }
        onProgress?("Chargement des routes (zone \(graph.loadedCenters.count + 1))…")
        let data = try await OverpassService.fetch(center: c, radius: loadRadius)
        graph.add(nodes: data.nodes, ways: data.ways)
        graph.loadedCenters.append(c)
    }

    func compute(start: CLLocationCoordinate2D,
                 hours: Double,
                 speedKmh: Double,
                 startBearing: Double) async throws -> WalkResult {

        try await ensureLoaded(near: start)

        guard let nearest = graph.nearestNode(to: start), nearest.dist < 400 else {
            throw WalkError.noRoad
        }

        let target = hours * speedKmh * 1000.0
        var current = nearest.id
        var prev: Int64? = nil
        var heading = startBearing
        var travelled = 0.0
        var stepIndex = 0
        var turns = 0
        var iterations = 0
        var path: [CLLocationCoordinate2D] = []
        if let p = graph.coords[current] { path.append(p) }

        while travelled < target && iterations < 500_000 {
            iterations += 1
            guard let here = graph.coords[current] else { break }
            try await ensureLoaded(near: here)

            if iterations % 300 == 0 {
                let pct = Int(min(100, travelled / target * 100))
                onProgress?("Calcul du parcours… \(pct) %")
            }

            let candidates = (graph.adj[current] ?? []).filter { $0 != prev }
            let rel: [(id: Int64, angle: Double)] = candidates.compactMap { id in
                guard let p = graph.coords[id] else { return nil }
                return (id: id, angle: Geo.angleDiff(Geo.bearing(from: here, to: p), heading))
            }

            let next: Int64
            if prev == nil {
                // Premier pas : voie la plus alignée avec le cap choisi
                guard let best = rel.min(by: { abs($0.angle) < abs($1.angle) }) else {
                    throw WalkError.noRoad
                }
                next = best.id
            } else if rel.isEmpty {
                // Cul-de-sac : demi-tour
                next = prev!
            } else if rel.count == 1 {
                // Simple virage / pas d'intersection
                next = rel[0].id
            } else {
                let wanted = WalkEngine.cycle[stepIndex % WalkEngine.cycle.count]
                let thr = WalkEngine.straightThreshold
                let lefts = rel.filter { $0.angle < -thr }.sorted { abs($0.angle) < abs($1.angle) }
                let rights = rel.filter { $0.angle > thr }.sorted { abs($0.angle) < abs($1.angle) }

                if wanted == .left, let l = lefts.first {
                    next = l.id
                    stepIndex += 1
                    turns += 1
                } else if wanted == .right, let r = rights.first {
                    next = r.id
                    stepIndex += 1
                    turns += 1
                } else {
                    // Pas de voie du bon côté : tout droit (ou la voie la plus proche)
                    next = rel.min(by: { abs($0.angle) < abs($1.angle) })!.id
                }
            }

            guard let nc = graph.coords[next] else { break }
            let seg = Geo.distance(here, nc)

            if travelled + seg >= target {
                let f = (target - travelled) / max(seg, 0.001)
                path.append(Geo.interpolate(here, nc, f))
                travelled = target
                break
            }

            travelled += seg
            if seg > 0.5 { heading = Geo.bearing(from: here, to: nc) }
            prev = current
            current = next
            path.append(nc)
        }

        guard let end = path.last else { throw WalkError.noRoad }
        return WalkResult(path: path, end: end, distance: travelled, turns: turns)
    }
}
