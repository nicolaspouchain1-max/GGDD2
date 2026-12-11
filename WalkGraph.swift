import Foundation
import CoreLocation

/// Graphe piéton : nœuds (intersections / points) + liaisons.
final class WalkGraph {
    var coords: [Int64: CLLocationCoordinate2D] = [:]
    var adj: [Int64: Set<Int64>] = [:]
    var loadedCenters: [CLLocationCoordinate2D] = []

    func add(nodes: [Int64: CLLocationCoordinate2D], ways: [[Int64]]) {
        for (id, c) in nodes { coords[id] = c }
        for way in ways {
            if way.count < 2 { continue }
            for i in 0..<(way.count - 1) {
                let a = way[i]
                let b = way[i + 1]
                if a == b { continue }
                if coords[a] == nil || coords[b] == nil { continue }
                adj[a, default: []].insert(b)
                adj[b, default: []].insert(a)
            }
        }
    }

    func nearestNode(to c: CLLocationCoordinate2D) -> (id: Int64, dist: Double)? {
        var bestId: Int64? = nil
        var bestDist = Double.greatestFiniteMagnitude
        for (id, p) in coords where adj[id] != nil {
            let d = Geo.distance(c, p)
            if d < bestDist {
                bestDist = d
                bestId = id
            }
        }
        if let id = bestId { return (id: id, dist: bestDist) }
        return nil
    }
}
