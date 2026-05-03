import SwiftUI

/// Inline preferences panel shown as a popover from the gear icon in the
/// clipboard history header.
struct PreferencesView: View {

    @ObservedObject var settings: ClipboardSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Preferences")
                .font(.headline)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                // History limit
                HStack {
                    Text("History limit:")
                        .frame(width: 110, alignment: .leading)
                    Stepper(
                        "\(settings.maxItems) items",
                        value: $settings.maxItems,
                        in: 10...500,
                        step: 10
                    )
                }

                // Poll interval
                HStack {
                    Text("Poll interval:")
                        .frame(width: 110, alignment: .leading)
                    Stepper(
                        String(format: "%.2f s", settings.pollInterval),
                        value: $settings.pollInterval,
                        in: 0.25...5.0,
                        step: 0.25
                    )
                }
            }
            .font(.subheadline)

            Divider()

            Button("Restore Defaults") {
                settings.maxItems     = ClipboardSettings.defaultMaxItems
                settings.pollInterval = ClipboardSettings.defaultPollInterval
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(width: 300)
    }
}
