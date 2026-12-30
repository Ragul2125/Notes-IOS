//
//  NotesListViewModel.swift
//  Notes app
//

import Foundation
import Observation

/// Manages the Notes home screen state, search filtering, sorting, and CRUD actions.
@MainActor
@Observable
final class NotesListViewModel {
    private let repository: NotesRepositoryProtocol

    private(set) var allNotes: [Note] = []
    var searchText: String = ""
    var sortOption: NotesSortOption = .dateEdited
    var errorMessage: String?

    init(repository: NotesRepositoryProtocol) {
        self.repository = repository
        loadNotes()
    }

    // MARK: - Derived Collections

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var filteredNotes: [Note] {
        let matching = isSearching
            ? allNotes.filter { $0.matches(query: searchText) }
            : allNotes
        return sortOption.sort(matching)
    }

    var pinnedNotes: [Note] {
        filteredNotes.filter(\.isPinned)
    }

    var unpinnedNotes: [Note] {
        filteredNotes.filter { !$0.isPinned }
    }

    var hasNotes: Bool {
        !allNotes.isEmpty
    }

    var hasSearchResults: Bool {
        !filteredNotes.isEmpty
    }

    // MARK: - Note Count Strings

    var noteCountText: String {
        let total = allNotes.count
        if isSearching {
            let matches = filteredNotes.count
            return matches == 1 ? "1 Match" : "\(matches) of \(total) Notes"
        }

        switch total {
        case 0:
            return "No Notes"
        case 1:
            return "1 Note"
        default:
            return "\(total) Notes"
        }
    }

    var noteCountAccessibilityText: String {
        if isSearching {
            let matches = filteredNotes.count
            let suffix = matches == 1 ? "result" : "results"
            return "\(matches) search \(suffix) out of \(allNotes.count) notes"
        }
        return noteCountText
    }

    // MARK: - Actions

    func loadNotes() {
        do {
            allNotes = try repository.fetchNotes()
        } catch {
            errorMessage = "Unable to load notes: \(error.localizedDescription)"
        }
    }

    func note(withID id: UUID) -> Note? {
        if let cached = allNotes.first(where: { $0.id == id }) {
            return cached
        }
        return try? repository.note(withID: id)
    }

    func togglePin(_ note: Note) {
        do {
            try repository.togglePin(for: note)
            loadNotes()
        } catch {
            errorMessage = "Unable to update pin state: \(error.localizedDescription)"
        }
    }

    func delete(_ note: Note) {
        do {
            try repository.deleteNote(note)
            loadNotes()
        } catch {
            errorMessage = "Unable to delete note: \(error.localizedDescription)"
        }
    }

    func deleteNotes(from section: [Note], at offsets: IndexSet) {
        let targets = offsets.map { section[$0] }
        do {
            for target in targets {
                try repository.deleteNote(target)
            }
            loadNotes()
        } catch {
            errorMessage = "Unable to delete selected notes: \(error.localizedDescription)"
        }
    }

    func clearError() {
        errorMessage = nil
    }
}

