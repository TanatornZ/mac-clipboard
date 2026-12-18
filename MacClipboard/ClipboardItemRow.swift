import SwiftUI

struct ClipboardItemRow: View {
    let item: ClipboardItem
    let isSelected: Bool
    let palette: ClipboardPalette
    var focus: FocusState<ClipboardFocus?>.Binding
    let onCopy: () -> Void
    let onPin: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 2) {
            Button(action: onCopy) {
                HStack(spacing: 8) {
                    kindPreview
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.displayText)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(3)
                            .foregroundColor(palette.ink)
                        Text(item.timestamp, style: .relative)
                            .font(.system(size: 10))
                            .foregroundColor(palette.slate)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.slate)
                }
                .padding(6)
                .frame(minHeight: 42)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focused(focus, equals: .copy(item.id))
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(focus.wrappedValue == .copy(item.id) ? palette.indigo : .clear)
                    .allowsHitTesting(false)
            )
            .accessibilityLabel("Copy clip")
            .accessibilityValue(item.displayText)
            .help("Copy to clipboard")

            Button(action: onPin) {
                Image(systemName: item.isPinned ? "star.fill" : "star")
            }
            .buttonStyle(ClipboardIconButtonStyle(
                palette: palette,
                isFocused: focus.wrappedValue == .pin(item.id),
                isActive: item.isPinned
            ))
            .focused(focus, equals: .pin(item.id))
            .accessibilityLabel(item.isPinned ? "Unpin clip" : "Pin clip")
            .help(item.isPinned ? "Unpin clip" : "Pin clip")

            Button(action: onDelete) {
                Image(systemName: "trash")
            }
            .buttonStyle(ClipboardIconButtonStyle(palette: palette, isFocused: focus.wrappedValue == .remove(item.id)))
            .focused(focus, equals: .remove(item.id))
            .accessibilityLabel("Remove from history")
            .help("Remove from history")
        }
        .padding(.trailing, 4)
        .background(rowBackground, in: rowShape)
        .overlay(
            rowShape.strokeBorder(
                isSelected ? palette.indigo : isHovered ? palette.rule : .clear,
                lineWidth: isSelected ? 2 : 1
            )
            .allowsHitTesting(false)
        )
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .contain)
    }

    private var rowShape: RoundedRectangle { RoundedRectangle(cornerRadius: 8) }

    private var rowBackground: Color {
        if isSelected { return palette.selection }
        return item.isPinned ? palette.lavender : palette.frost
    }

    @ViewBuilder
    private var kindPreview: some View {
        if let image = item.image {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 56, height: 40)
                .background(palette.panel, in: RoundedRectangle(cornerRadius: 5))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(palette.rule))
                .accessibilityHidden(true)
        } else {
            Text("Aa")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(palette.indigo)
                .frame(width: 28, height: 28)
                .background(palette.panel, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(palette.rule))
                .accessibilityHidden(true)
        }
    }
}
