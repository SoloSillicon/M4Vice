import M4ViceCore
import SwiftUI

struct HolidaySnowfallOverlay: View {
    let isActive: Bool

    private struct Flake {
        let xFraction: Double
        let speed: Double
        let size: Double
        let phase: Double
        let drift: Double
        let opacity: Double
    }

    // Fixed deterministic flake table so rendering stays zero-allocation and calm.
    private static let flakes: [Flake] = (0..<22).map { i in
        let seed = Double(i + 1)
        return Flake(
            xFraction: (seed * 0.371).truncatingRemainder(dividingBy: 1.0),
            speed: 0.035 + (seed * 0.013).truncatingRemainder(dividingBy: 0.045),
            size: 1.6 + (seed * 0.7).truncatingRemainder(dividingBy: 2.0),
            phase: (seed * 0.53).truncatingRemainder(dividingBy: 1.0),
            drift: 4.0 + (seed * 3.1).truncatingRemainder(dividingBy: 6.0),
            opacity: 0.14 + (seed * 0.07).truncatingRemainder(dividingBy: 0.18)
        )
    }

    var body: some View {
        if isActive {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !isActive)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                Canvas { graphics, size in
                    for flake in Self.flakes {
                        let progress = (flake.phase + t * flake.speed).truncatingRemainder(dividingBy: 1.0)
                        let x = flake.xFraction * size.width + sin(t * 0.6 + flake.phase * 12.0) * flake.drift
                        let y = progress * size.height
                        let rect = CGRect(x: x, y: y, width: flake.size, height: flake.size)
                        graphics.fill(
                            Path(ellipseIn: rect),
                            with: .color(Color.m4OffWhite.opacity(flake.opacity))
                        )
                    }
                }
            }
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }
}
