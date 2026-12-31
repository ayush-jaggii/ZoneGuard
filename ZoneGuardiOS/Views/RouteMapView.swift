import SwiftUI
import MapKit

struct RouteMapView: View {
    let route: [RouteCoordinate]
    let splits: [SplitRecord]

    private var coordinates: [CLLocationCoordinate2D] {
        route.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
    }

    var body: some View {
        if coordinates.count >= 2 {
            Map {
                MapPolyline(coordinates: coordinates)
                    .stroke(ZoneGuardTheme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))

                if let start = coordinates.first {
                    Annotation("Start", coordinate: start) {
                        Circle()
                            .fill(.green)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                    }
                }

                if let end = coordinates.last {
                    Annotation("Finish", coordinate: end) {
                        Image(systemName: "flag.checkered.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white, .black)
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        } else {
            ContentUnavailableView(
                "No Route Data",
                systemImage: "map",
                description: Text("GPS route coordinates were not recorded for this workout.")
            )
            .frame(maxWidth: .infinity, minHeight: 200)
            .background(ZoneGuardTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }
}
