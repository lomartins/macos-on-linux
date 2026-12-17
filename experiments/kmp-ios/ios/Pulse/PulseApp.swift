import Signal
import SwiftUI

@main
struct PulseApp: App {
    var body: some Scene {
        WindowGroup {
            PulseView()
        }
    }
}

private struct PulseView: View {
    @State private var step: Int32 = 0
    private let copy = PulseCopy()

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "waveform.path")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(.mint)
                .accessibilityHidden(true)

            Text("Signal")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)

            Text(copy.caption(step: step))
                .font(.title3.monospaced())
                .accessibilityIdentifier("signal-caption")

            Button(step == 0 ? "Sample signal" : "Reset signal") {
                step = step == 0 ? 3 : 0
            }
            .buttonStyle(.borderedProminent)
            .tint(.mint)
            .foregroundStyle(.black)
            .accessibilityIdentifier("sample-signal")
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.06, green: 0.10, blue: 0.14).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}
