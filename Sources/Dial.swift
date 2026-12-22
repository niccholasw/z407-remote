import SwiftUI

/// An endless knob, like the real dial: it reports steps, not a position,
/// because the speaker only understands "one louder" and "one quieter".
struct Dial: View {
    var indicator: Color
    var onStep: (Int) -> Void // +1 clockwise, -1 anticlockwise

    @State private var angle = 0.0 // knob rotation, degrees
    @State private var lastTouch: Double? // angle of the finger on the last update
    @State private var pending = 0.0 // rotation not yet turned into steps
    @State private var ticks = 0

    private let degreesPerStep = 15.0

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let inset = size * 0.11

            ZStack {
                ForEach(0..<48, id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(i % 4 == 0 ? 0.4 : 0.16))
                        .frame(width: 2, height: i % 4 == 0 ? 11 : 6)
                        .offset(y: -size / 2 + 8)
                        .rotationEffect(.degrees(Double(i) / 48 * 360))
                }

                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.24), Color(white: 0.10)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                    .shadow(color: .black.opacity(0.7), radius: 20, y: 12)
                    .padding(inset)

                Circle()
                    .fill(indicator)
                    .frame(width: 11, height: 11)
                    .offset(y: -size / 2 + inset + 24)
                    .rotationEffect(.degrees(angle))
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        // Angles go wild next to the middle, so ignore the finger there
                        guard hypot(dx, dy) > size * 0.12 else {
                            lastTouch = nil
                            return
                        }
                        let touch = atan2(dy, dx) * 180 / .pi
                        defer { lastTouch = touch }
                        guard let previous = lastTouch else { return }

                        var delta = touch - previous
                        if delta > 180 { delta -= 360 }
                        if delta < -180 { delta += 360 }
                        angle += delta
                        pending += delta
                        while abs(pending) >= degreesPerStep {
                            let direction = pending > 0 ? 1 : -1
                            pending -= Double(direction) * degreesPerStep
                            ticks += 1
                            onStep(direction)
                        }
                    }
                    .onEnded { _ in
                        lastTouch = nil
                        pending = 0
                    }
            )
            .sensoryFeedback(.selection, trigger: ticks)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
