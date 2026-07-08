import SwiftUI

/// A 2D d20 die: a hexagonal silhouette whose front face is a triangle
/// inscribed at alternating hexagon vertices, with facet lines to the other
/// vertices and the face number inside — the classic d20 icon, viewed face-on
/// (PLAN.md §1.3 — 2D, not 3D).
struct CinematicDieView: View {
    let face: Int
    let rotation: Double
    var glow: Bool = false
    var cracked: Bool = false
    /// Die width/height: 108 for a single die; advantage/disadvantage shows
    /// a smaller pair side by side. The number scales with it.
    var size: CGFloat = 108

    var body: some View {
        ZStack {
            // Nat-20 glow halo.
            if glow {
                DieHexagon()
                    .fill(.yellow)
                    .blur(radius: 14)
                    .opacity(0.7)
            }

            DieHexagon()
                .fill(.tint.opacity(0.20))

            // Front face + adjacent-facet lines. Drawn before the border so
            // the triangle's tips tuck under the outline at the shared vertices.
            DieFacets()
                .stroke(.tint.opacity(0.55), lineWidth: 1.5)

            DieHexagon()
                .strokeBorder(glow ? AnyShapeStyle(.yellow) : AnyShapeStyle(.tint), lineWidth: 2.5)

            // Sized to stay inside the front face (its incircle radius is a
            // quarter of the die's width).
            Text("\(face)")
                .font(.system(size: size * 0.29, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(glow ? .yellow : .primary)

            if cracked {
                CrackLines()
                    .stroke(.red, lineWidth: 1.6)
                    .opacity(0.9)
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(rotation))
        .shadow(color: glow ? .yellow.opacity(0.6) : .clear, radius: 10)
        .scaleEffect(glow ? 1.06 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: glow)
    }
}

/// A pointy-top regular hexagon inscribed in the frame.
private struct DieHexagon: InsettableShape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2 - inset
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        for i in 0..<6 {
            let angle = Double.pi / 180 * (Double(i) * 60 - 90)
            let pt = CGPoint(x: c.x + r * cos(angle), y: c.y + r * sin(angle))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

/// The internal edges of a d20 seen face-on: the front face is a triangle
/// whose vertices coincide with alternating vertices of the hexagon
/// silhouette, and each remaining hexagon vertex gets a short facet line to
/// the midpoint of the nearest face edge. Uses the same vertex math as
/// `DieHexagon` so everything stays aligned under rotation.
private struct DieFacets: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2
        let c = CGPoint(x: rect.midX, y: rect.midY)
        func vertex(_ i: Int) -> CGPoint {
            let angle = Double.pi / 180 * (Double(i) * 60 - 90)
            return CGPoint(x: c.x + r * cos(angle), y: c.y + r * sin(angle))
        }
        func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }

        // Front face: top, lower-right, lower-left hexagon vertices.
        let top = vertex(0), lowerRight = vertex(2), lowerLeft = vertex(4)
        var p = Path()
        p.move(to: top)
        p.addLine(to: lowerRight)
        p.addLine(to: lowerLeft)
        p.closeSubpath()

        // Facet lines from the in-between hexagon vertices.
        p.move(to: vertex(1)); p.addLine(to: midpoint(top, lowerRight))
        p.move(to: vertex(3)); p.addLine(to: midpoint(lowerRight, lowerLeft))
        p.move(to: vertex(5)); p.addLine(to: midpoint(lowerLeft, top))
        return p
    }
}

/// A couple of jagged lines drawn across a nat-1 "cracked" die.
private struct CrackLines: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY + 6))
        p.addLine(to: CGPoint(x: rect.midX - 8, y: rect.midY - 4))
        p.addLine(to: CGPoint(x: rect.midX + 6, y: rect.midY + 8))
        p.addLine(to: CGPoint(x: rect.midX - 4, y: rect.maxY - 6))

        p.move(to: CGPoint(x: rect.midX + 6, y: rect.midY + 8))
        p.addLine(to: CGPoint(x: rect.maxX - 8, y: rect.midY + 2))
        return p
    }
}

#Preview {
    VStack(spacing: 16) {
        CinematicDieView(face: 20, rotation: 0, glow: true)
        CinematicDieView(face: 1, rotation: 12, cracked: true)
    }
    .tint(.purple)
}
