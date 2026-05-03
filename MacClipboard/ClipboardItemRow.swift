import SwiftUI
import AppKit

/// A single row in the clipboard history list.
///
/// Shows a text preview (up to 3 lines) or an image thumbnail.
/// Action buttons (copy / delete) appear on hover.
struct ClipboardItemRow: View {

    // MARK: - Inputs

    let item: ClipboardItem
    let onCopy: () -> Void
    let onDelete: () -> Void

    // MARK: - State

    @State private var isHovered = false

    // MARK: - Body

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            contentPreview
                .frame(maxWidth: .infinity, alignment: .leading)

            if isHovered {
                actionButtons
                    .transition(.opacity.animation(.easeInOut(duration: 0.12)))
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered
                      ? Color.accentColor.opacity(0.10)
                      : Color.clear)
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
        .onTapGesture {
            onCopy()
        }
    }

    // MARK: - Content Preview

    @ViewBuilder
    private var contentPreview: some View {
        switch item.contentType {
        case .text:
            textPreview
        case .image:
            imagePreview
        }
    }

    private var textPreview: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.text ?? "")
                .lineLimit(3)
                .font(.system(size: 12))
                .foregroundColor(.primary)
            timestampLabel
        }
    }

    private var imagePreview: some View {
        HStack(alignment: .center, spacing: 8) {
            if let nsImage = item.image {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 72, height: 52)
                    .cornerRadius(4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.secondary.opacity(0.25), lineWidth: 0.5)
                    )
            } else {
                // Fallback placeholder if the NSImage is no longer available
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(width: 72, height: 52)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.secondary)
                    )
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayText)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                timestampLabel
            }
        }
    }

    private var timestampLabel: some View {
        Text(item.timestamp, style: .relative)
            .font(.system(size: 10))
            .foregroundColor(.secondary)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 4) {
            Button(action: onCopy) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
            }
            .buttonStyle(.borderless)
            .help("Copy to clipboard")

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundColor(.red)
            }
            .buttonStyle(.borderless)
            .help("Remove from history")
        }
    }
}
