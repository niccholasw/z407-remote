import SwiftUI

@main
struct Z407App: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @StateObject private var speaker = Speaker()
    @Environment(\.scenePhase) private var scenePhase

    private var ready: Bool { speaker.link == .ready }

    var body: some View {
        VStack(spacing: 0) {
            header

            Spacer(minLength: 20)

            Dial(indicator: indicatorColor) { step in
                if step > 0 { speaker.volumeUp() } else { speaker.volumeDown() }
            }
            .padding(.horizontal, 28)
            .disabled(!ready)
            .opacity(ready ? 1 : 0.35)

            Text("Turn for volume")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 14)

            Spacer(minLength: 20)

            VStack(spacing: 14) {
                inputPicker
                bassRow
            }
        }
        .padding(24)
        .background(Color(white: 0.04).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: speaker.resume()
            case .background: speaker.suspend()
            default: break
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Z407")
                .font(.system(size: 34, weight: .bold))
            HStack(spacing: 8) {
                Circle()
                    .fill(ready ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(status)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var status: String {
        switch speaker.link {
        case .ready: "Connected"
        case .connecting: "Connecting"
        case .searching: "Looking for the speaker"
        case .bluetoothOff: "Bluetooth is off"
        case .unauthorized: "Allow Bluetooth for Z407 in Settings"
        }
    }

    /// Same colours as the light on the real dial.
    private var indicatorColor: Color {
        switch speaker.input {
        case .bluetooth: Color(red: 0.25, green: 0.55, blue: 1.0)
        case .aux: Color(red: 0.70, green: 0.42, blue: 1.0)
        case .usb: .white
        case nil: Color(white: 0.5)
        }
    }

    private var inputPicker: some View {
        HStack(spacing: 8) {
            ForEach(Speaker.Input.allCases, id: \.self) { input in
                let selected = speaker.input == input
                Button {
                    speaker.select(input)
                } label: {
                    Text(label(for: input))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .foregroundStyle(selected ? Color.black : Color.white)
                        .background(selected ? Color.white : Color.white.opacity(0.08),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .disabled(!ready)
        .opacity(ready ? 1 : 0.35)
    }

    private func label(for input: Speaker.Input) -> String {
        switch input {
        case .bluetooth: "Bluetooth"
        case .aux: "3.5mm"
        case .usb: "USB"
        }
    }

    private var bassRow: some View {
        HStack(spacing: 8) {
            Text("Bass")
                .font(.subheadline.weight(.semibold))
            Spacer()
            bassButton("minus", action: speaker.bassDown)
            bassButton("plus", action: speaker.bassUp)
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .frame(height: 64)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .disabled(!ready)
        .opacity(ready ? 1 : 0.35)
    }

    private func bassButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 48)
                .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonRepeatBehavior(.enabled)
    }
}
