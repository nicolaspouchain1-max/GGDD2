import Foundation
import CoreLocation

enum Geo {
    /// Distance en mètres (haversine)
    static func distance(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let r = 6_371_000.0
        let dLat: Double = (b.latitude - a.latitude) * Double.pi / 180
        let dLon: Double = (b.longitude - a.longitude) * Double.pi / 180
        let la1: Double = a.latitude * Double.pi / 180
        let la2: Double = b.latitude * Double.pi / 180
        let s1: Double = sin(dLat / 2)
        let s2: Double = sin(dLon / 2)
        let h: Double = s1 * s1 + cos(la1) * cos(la2) * s2 * s2
        return 2 * r * asin(min(1, sqrt(h)))
    }

    /// Cap en degrés (0 = nord, 90 = est), entre 0 et 360
    static func bearing(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> Double {
        let la1: Double = a.latitude * Double.pi / 180
        let la2: Double = b.latitude * Double.pi / 180
        let dLon: Double = (b.longitude - a.longitude) * Double.pi / 180
        let y: Double = sin(dLon) * cos(la2)
        let x: Double = cos(la1) * sin(la2) - sin(la1) * cos(la2) * cos(dLon)
        let deg: Double = atan2(y, x) * 180 / Double.pi
        return (deg + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Angle relatif entre un cap cible et le cap actuel, dans ]-180, 180].
    /// Négatif = gauche, positif = droite.
    static func angleDiff(_ target: Double, _ heading: Double) -> Double {
        var d = (target - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d <= -180 { d += 360 }
        return d
    }

    static func interpolate(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D, _ f: Double) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: a.latitude + (b.latitude - a.latitude) * f,
            longitude: a.longitude + (b.longitude - a.longitude) * f
        )
    }
}
