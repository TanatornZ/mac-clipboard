import SwiftUI

struct PreferencesView: View {
    @ObservedObject var settings: ClipboardSettings
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = ClipboardPalette(scheme: colorScheme)

        VStack(alignment: .leading, spacing: 12) {
            Text("Preferences")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 9) {
                Stepper(
                    value: $settings.maxItems,
                    in: 10...500,
                    step: 10
                ) {
                    settingLabel("History limit", value: "\(settings.maxItems) items", palette: palette)
                }
                Stepper(
                    value: $settings.pollInterval,
                    in: 0.25...5.0,
                    step: 0.25
                ) {
                    settingLabel("Poll interval", value: String(format: "%.2f s", settings.pollInterval), palette: palette)
                }
            }
            .font(.subheadline)
            .padding(10)
            .background(palette.frost, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.rule).allowsHitTesting(false))

            Button("Restore Defaults", action: settings.restoreDefaults)
                .buttonStyle(ClipboardTextButtonStyle(palette: palette))
        }
        .padding(14)
        .frame(width: 300)
        .foregroundColor(palette.ink)
        .background(palette.panel)
        .tint(palette.indigo)
    }

    private func settingLabel(_ name: String, value: String, palette: ClipboardPalette) -> some View {
        HStack(spacing: 10) {
            Text(name)
            Spacer()
            Text(value)
                .monospacedDigit()
                .foregroundColor(palette.slate)
        }
        .accessibilityElement(children: .combine)
    }
}
