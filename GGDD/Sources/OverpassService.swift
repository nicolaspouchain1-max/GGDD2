import Foundation
import CoreLocation

enum WalkError: LocalizedError {
    case noRoad
    case network(String)

    var errorDescription: String? {
        switch self {
        case .noRoad:
            return "Aucune route ou chemin trouvé à proximité de votre position."
        case .network(let message):
            return "Erreur réseau : \(message)"
        }
    }
}

/// Récupère les rues / chemins piétons depuis OpenStreetMap (API Overpass, gratuite).
enum OverpassService {
    static let endpoints = [
        "https://overpass-api.de/api/interpreter",
        "https://overpass.kumi.systems/api/interpreter",
        "https://overpass.private.coffee/api/interpreter"
    ]

    struct Response: Decodable {
        let elements: [Element]
    }

    struct Element: Decodable {
        let type: String
        let id: Int64
        let lat: Double?
        let lon: Double?
        let nodes: [Int64]?
    }

    static func fetch(center: CLLocationCoordinate2D, radius: Double) async throws
        -> (nodes: [Int64: CLLocationCoordinate2D], ways: [[Int64]]) {

        let lat = center.latitude
        let lon = center.longitude
        let r = Int(radius)

        // On exclut : autoroutes, trottoirs, passages piétons, parkings, accès privés.
        let query = """
        [out:json][timeout:60];
        way["highway"~"^(primary|secondary|tertiary|unclassified|residential|living_street|pedestrian|service|track|path|footway|steps|cycleway|road|primary_link|secondary_link|tertiary_link)$"]["footway"!~"^(sidewalk|crossing)$"]["access"!~"^(private|no)$"]["foot"!="no"]["service"!~"^(parking_aisle|driveway|drive-through)$"](around:\(r),\(lat),\(lon));
        (._;>;);
        out skel qt;
        """

        var lastError: Error = WalkError.network("Serveur Overpass indisponible")

        for endpoint in endpoints {
            do {
                guard let url = URL(string: endpoint) else { continue }
                var req = URLRequest(url: url)
                req.httpMethod = "POST"
                req.timeoutInterval = 90
                req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                req.setValue("ZigZagWalk/1.0 (prototype de jeu iOS)", forHTTPHeaderField: "User-Agent")
                let encoded = query.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? query
                req.httpBody = "data=\(encoded)".data(using: .utf8)

                let (data, resp) = try await URLSession.shared.data(for: req)
                guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
                    throw WalkError.network("réponse invalide de \(endpoint)")
                }
                let decoded = try JSONDecoder().decode(Response.self, from: data)

                var nodes: [Int64: CLLocationCoordinate2D] = [:]
                var ways: [[Int64]] = []
                for e in decoded.elements {
                    if e.type == "node", let la = e.lat, let lo = e.lon {
                        nodes[e.id] = CLLocationCoordinate2D(latitude: la, longitude: lo)
                    } else if e.type == "way", let n = e.nodes {
                        ways.append(n)
                    }
                }
                return (nodes: nodes, ways: ways)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }
}
