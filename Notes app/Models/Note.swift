//
//  Note.swift
//  Notes app
//

import Foundation
import SwiftData

/// Persistent model representing a single note saved locally with SwiftData.
@Model
final class Note {
    var id: UUID
    var title: String
    var body: String
    var createdAt: Date
    var updatedAt: Date
    var isPinned: Bool

    init(
        id: UUID = UUID(),
        title: String = "",
        body: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isPinned = isPinned
    }

    // MARK: - Presentation Helpers

    /// Trimmed title, falling back to the first non-empty line of the body or "New Note".
    var displayTitle: String {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            return trimmedTitle
        }

        if let firstBodyLine = body
            .components(separatedBy: .newlines)
            .map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) })
            .first(where: { !$0.isEmpty }) {
            return firstBodyLine
        }

        return "New Note"
    }

    /// Short preview snippet shown beneath the title in the notes list.
    var previewText: String {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = body
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if trimmedTitle.isEmpty {
            // Skip the first line because it is already promoted to displayTitle.
            let remaining = lines.dropFirst().joined(separator: " ")
            return remaining.isEmpty ? "No additional text" : remaining
        }

        let combined = lines.joined(separator: " ")
        return combined.isEmpty ? "No additional text" : combined
    }

    /// True when both title and body contain no visible text.
    var isContentEmpty: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Plain-text representation suitable for sharing or exporting.
    var shareableText: String {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)

        switch (trimmedTitle.isEmpty, trimmedBody.isEmpty) {
        case (false, false):
            return "\(trimmedTitle)\n\n\(trimmedBody)"
        case (false, true):
            return trimmedTitle
        case (true, false):
            return trimmedBody
        case (true, true):
            return ""
        }
    }

    /// Checks whether the note matches a search query (case- and diacritic-insensitive).
    func matches(query: String) -> Bool {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return true }

        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return title.range(of: trimmedQuery, options: options) != nil ||
               body.range(of: trimmedQuery, options: options) != nil
    }
}

