import Foundation

enum ClipKind: String, Codable {
    case text
    case image
    case file
}

/// One formatted representation of copied text, e.g. RTF or HTML.
struct RichTextFormat: Codable {
    var type: String
    var data: Data
}

struct ClipboardItem: Codable, Identifiable, Equatable {
    let id: UUID
    var kind: ClipKind
    /// Text content (for `.text` items).
    var text: String?
    /// File name of the stored PNG inside the images directory (for `.image` items).
    var imageFileName: String?
    var imageWidth: Int?
    var imageHeight: Int?
    var byteCount: Int?
    /// Absolute paths (for `.file` items).
    var filePaths: [String]?
    /// File name of the saved formatting (RTF / HTML) for `.text` items that had any.
    var richTextFileName: String?
    /// Content hash used to de-duplicate entries.
    var hash: String
    var date: Date
    var sourceAppBundleID: String?
    var sourceAppName: String?

    var title: String {
        switch kind {
        case .text:
            let trimmed = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let firstLine = trimmed.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
            return String(firstLine.prefix(300))
        case .image:
            if let w = imageWidth, let h = imageHeight { return "Image (\(w)×\(h))" }
            return "Image"
        case .file:
            let names = (filePaths ?? []).map { ($0 as NSString).lastPathComponent }
            return names.joined(separator: ", ")
        }
    }

    func matches(_ query: String) -> Bool {
        switch kind {
        case .text:
            return text?.localizedCaseInsensitiveContains(query) ?? false
        case .image:
            return "image".localizedCaseInsensitiveContains(query)
                || (sourceAppName?.localizedCaseInsensitiveContains(query) ?? false)
        case .file:
            return (filePaths ?? []).contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
}
