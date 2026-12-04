import AppKit
import SwiftUI

struct PickerView: View {
    @ObservedObject var model: PickerModel
    var onPaste: (ClipboardItem) -> Void
    var onCopy: (ClipboardItem) -> Void

    @FocusState private var searchFocused: Bool

    var body: some View {
        let items = model.filtered
        let selected = model.selected

        VStack(spacing: 0) {
            searchBar
            Divider()
            HStack(spacing: 0) {
                ItemList(items: items, selectedID: selected?.id, store: model.store,
                         onSelect: { model.selectedID = $0.id },
                         onPaste: onPaste)
                    .frame(width: 300)
                Divider()
                Group {
                    if let selected {
                        PreviewPane(item: selected, store: model.store)
                    } else {
                        emptyState
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            footer
        }
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.12)))
        .onAppear { focusSearch() }
        .onChange(of: model.focusToken) { _ in focusSearch() }
    }

    private func focusSearch() {
        DispatchQueue.main.async { searchFocused = true }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search clipboard history…", text: $model.query)
                .textFieldStyle(.plain)
                .font(.system(size: 17))
                .focused($searchFocused)
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 32))
                .foregroundStyle(.tertiary)
            Text(model.query.isEmpty ? "Your clipboard history is empty" : "No matches")
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            if !Paster.isTrusted {
                Button {
                    Paster.openAccessibilitySettings()
                } label: {
                    Label("Enable Accessibility to auto-paste", systemImage: "exclamationmark.triangle.fill")
                }
                .buttonStyle(.link)
                .foregroundStyle(.orange)
            } else {
                Text("\(model.filtered.count) items").foregroundStyle(.secondary)
            }
            Spacer()
            KeyHint(key: "↵", label: Paster.isTrusted ? "Paste" : "Copy")
            KeyHint(key: "⌘↵", label: Paster.isTrusted ? "Paste Plain Text" : "Copy Plain Text")
            KeyHint(key: "⌥↵", label: "Copy")
            KeyHint(key: "⌘⌫", label: "Delete")
            KeyHint(key: "esc", label: "Close")
        }
        .font(.system(size: 11))
        .padding(.horizontal, 14)
        .frame(height: 34)
    }
}

private struct KeyHint: View {
    let key: String
    let label: String
    var body: some View {
        HStack(spacing: 5) {
            Text(label).foregroundStyle(.secondary)
            Text(key)
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)))
        }
    }
}

// MARK: - List

private struct ItemList: View {
    let items: [ClipboardItem]
    let selectedID: UUID?
    let store: ClipboardStore
    let onSelect: (ClipboardItem) -> Void
    let onPaste: (ClipboardItem) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ItemRow(item: item, index: index, isSelected: item.id == selectedID, store: store)
                            .id(item.id)
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) { onPaste(item) }
                            .simultaneousGesture(TapGesture().onEnded { onSelect(item) })
                    }
                }
                .padding(6)
            }
            .onChange(of: selectedID) { id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
        }
    }
}

private struct ItemRow: View {
    let item: ClipboardItem
    let index: Int
    let isSelected: Bool
    let store: ClipboardStore

    var body: some View {
        HStack(spacing: 10) {
            ItemIcon(item: item, store: store)
                .frame(width: 22, height: 22)
                .overlay(alignment: .bottomTrailing) {
                    if item.kind != .text, let icon = store.sourceAppIcon(for: item) {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 13, height: 13)
                            .shadow(color: .black.opacity(0.35), radius: 1)
                            .offset(x: 4, y: 4)
                    }
                }
            Text(item.title.isEmpty ? " " : item.title)
                .lineLimit(1)
                .truncationMode(.tail)
                .font(.system(size: 13))
            Spacer(minLength: 4)
            if index < 9 {
                Text("⌘\(index + 1)")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 34)
        .background(
            RoundedRectangle(cornerRadius: 7)
                .fill(isSelected ? Color.accentColor.opacity(0.28) : Color.clear)
        )
    }
}

private struct ItemIcon: View {
    let item: ClipboardItem
    let store: ClipboardStore

    var body: some View {
        switch item.kind {
        case .text:
            if let icon = store.sourceAppIcon(for: item) {
                Image(nsImage: icon)
                    .resizable()
            } else {
                Image(systemName: looksLikeLink ? "link" : "text.alignleft")
                    .foregroundStyle(.secondary)
            }
        case .image:
            if let image = store.image(for: item) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 22, height: 22)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Image(systemName: "photo").foregroundStyle(.secondary)
            }
        case .file:
            Image(nsImage: NSWorkspace.shared.icon(forFile: item.filePaths?.first ?? "/"))
                .resizable()
        }
    }

    private var looksLikeLink: Bool {
        guard let text = item.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.contains(where: \.isWhitespace),
              let url = URL(string: text), let scheme = url.scheme else { return false }
        return scheme == "http" || scheme == "https"
    }
}

// MARK: - Preview

private struct PreviewPane: View {
    let item: ClipboardItem
    let store: ClipboardStore

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            InfoTable(rows: infoRows)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch item.kind {
        case .text:
            ScrollView {
                Text(previewText)
                    .font(.system(size: 13, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(16)
            }
        case .image:
            if let image = store.image(for: item) {
                imageView(image)
            } else {
                Text("Image not found").foregroundStyle(.secondary)
            }
        case .file:
            if let path = item.filePaths?.first, let image = imageFile(at: path) {
                imageView(image)
            } else {
                VStack(spacing: 10) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: item.filePaths?.first ?? "/"))
                        .resizable()
                        .frame(width: 96, height: 96)
                    Text((item.filePaths ?? []).joined(separator: "\n"))
                        .font(.system(size: 12))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .padding(16)
            }
        }
    }

    private func imageView(_ image: NSImage) -> some View {
        Image(nsImage: image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: min(image.size.width, 2000), maxHeight: min(image.size.height, 2000))
            .padding(16)
    }

    private func imageFile(at path: String) -> NSImage? {
        let ext = (path as NSString).pathExtension.lowercased()
        guard ["png", "jpg", "jpeg", "gif", "heic", "tiff", "tif", "bmp", "webp"].contains(ext) else { return nil }
        return NSImage(contentsOfFile: path)
    }

    private var previewText: String {
        let text = item.text ?? ""
        let limit = 50_000
        return text.count > limit ? String(text.prefix(limit)) + "\n…" : text
    }

    private var infoRows: [(String, String)] {
        var rows: [(String, String)] = []
        if let app = item.sourceAppName { rows.append(("Source", app)) }
        switch item.kind {
        case .text:
            let text = item.text ?? ""
            rows.append(("Content type", "Text"))
            rows.append(("Characters", text.count.formatted()))
            rows.append(("Words", text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count.formatted()))
        case .image:
            rows.append(("Content type", "Image"))
            if let w = item.imageWidth, let h = item.imageHeight { rows.append(("Dimensions", "\(w)×\(h)")) }
            if let bytes = item.byteCount {
                rows.append(("Size", ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)))
            }
        case .file:
            let count = item.filePaths?.count ?? 0
            rows.append(("Content type", count == 1 ? "File" : "\(count) files"))
        }
        rows.append(("Copied", item.date.formatted(date: .abbreviated, time: .shortened)))
        return rows
    }
}

private struct InfoTable: View {
    let rows: [(String, String)]
    var body: some View {
        VStack(spacing: 5) {
            ForEach(rows, id: \.0) { row in
                HStack {
                    Text(row.0).foregroundStyle(.secondary)
                    Spacer()
                    Text(row.1).lineLimit(1).truncationMode(.middle)
                }
                .font(.system(size: 12))
            }
        }
    }
}
