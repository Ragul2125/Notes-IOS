//
//  NoteRowView.swift
//  Notes app
//

import SwiftUI

/// Compact Apple Notes–inspired list row displaying title, last edited date, and preview snippet.
struct NoteRowView: View {
    let note: Note
    var showsPinBadge: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if showsPinBadge && note.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }

                Text(note.displayTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(note.updatedAt.notesListFormatted())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .layoutPriority(1)

                Text(note.previewText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint("Opens note for editing")
    }

    private var accessibilityDescription: String {
        var components: [String] = []
        if note.isPinned {
            components.append("Pinned")
        }
        components.append(note.displayTitle)
        components.append("Edited \(note.updatedAt.notesEditorFormatted())")
        components.append(note.previewText)
        return components.joined(separator: ", ")
    }
}

#Preview {
    List {
        NoteRowView(
            note: Note(
                title: "Weekend Trip Packing",
                body: "Passport, chargers, lightweight jacket, running shoes, and sunglasses.",
                updatedAt: Date().addingTimeInterval(-1200),
                isPinned: true
            ),
            showsPinBadge: true
        )
        NoteRowView(
            note: Note(
                title: "Grocery List",
                body: "Milk, eggs, sourdough bread, avocados, blueberries.",
                updatedAt: Date().addingTimeInterval(-86400)
            )
        )
    }
    .listStyle(.insetGrouped)
}

