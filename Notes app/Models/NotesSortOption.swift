//
//  NotesSortOption.swift
//  Notes app
//

import Foundation

/// Sorting options supported on the Notes home screen.
enum NotesSortOption: String, CaseIterable, Identifiable {
    case dateEdited
    case dateCreated
    case title

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dateEdited:
            return "Date Edited"
        case .dateCreated:
            return "Date Created"
        case .title:
            return "Title"
        }
    }

    var systemImage: String {
        switch self {
        case .dateEdited:
            return "clock"
        case .dateCreated:
            return "calendar"
        case .title:
            return "textformat.abc"
        }
    }

    func sort(_ notes: [Note]) -> [Note] {
        notes.sorted { lhs, rhs in
            switch self {
            case .dateEdited:
                return lhs.updatedAt > rhs.updatedAt
            case .dateCreated:
                return lhs.createdAt > rhs.createdAt
            case .title:
                let comparison = lhs.displayTitle.localizedStandardCompare(rhs.displayTitle)
                if comparison == .orderedSame {
                    return lhs.updatedAt > rhs.updatedAt
                }
                return comparison == .orderedAscending
            }
        }
    }
}

