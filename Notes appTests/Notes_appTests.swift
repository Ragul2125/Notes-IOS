//
//  Notes_appTests.swift
//  Notes appTests
//

import Foundation
import SwiftData
import Testing
@testable import Notes_app

@MainActor
struct Notes_appTests {

    private func makeInMemoryRepository() throws -> SwiftDataNotesRepository {
        let container = try NotesDataController.makeContainer(inMemory: true)
        return SwiftDataNotesRepository(modelContext: container.mainContext)
    }

    // MARK: - Note Model Tests

    @Test func displayTitleAndPreviewFallbacks() {
        let emptyNote = Note(title: "   ", body: "\n  ")
        #expect(emptyNote.displayTitle == "New Note")
        #expect(emptyNote.previewText == "No additional text")
        #expect(emptyNote.isContentEmpty)

        let bodyOnlyNote = Note(title: "", body: "First line\nSecond line\nThird line")
        #expect(bodyOnlyNote.displayTitle == "First line")
        #expect(bodyOnlyNote.previewText == "Second line Third line")
        #expect(!bodyOnlyNote.isContentEmpty)

        let fullNote = Note(title: "Shopping", body: "Milk\nBread")
        #expect(fullNote.displayTitle == "Shopping")
        #expect(fullNote.previewText == "Milk Bread")
        #expect(fullNote.shareableText == "Shopping\n\nMilk\nBread")
    }

    @Test func searchMatchingIsCaseAndDiacriticInsensitive() {
        let note = Note(title: "Café Plans", body: "Meet Alex at 5 PM")
        #expect(note.matches(query: "cafe"))
        #expect(note.matches(query: "ALEX"))
        #expect(note.matches(query: "   "))
        #expect(!note.matches(query: "dentist"))
    }

    // MARK: - Repository & List ViewModel Tests

    @Test func repositoryCRUDAndListCounts() throws {
        let repository = try makeInMemoryRepository()
        let listVM = NotesListViewModel(repository: repository)

        #expect(listVM.noteCountText == "No Notes")
        #expect(!listVM.hasNotes)

        let first = try repository.createNote(title: "Alpha", body: "First note", isPinned: false)
        listVM.loadNotes()
        #expect(listVM.noteCountText == "1 Note")

        let second = try repository.createNote(title: "Beta", body: "Pinned reminder", isPinned: true)
        listVM.loadNotes()
        #expect(listVM.noteCountText == "2 Notes")
        #expect(listVM.pinnedNotes.map(\.id) == [second.id])
        #expect(listVM.unpinnedNotes.map(\.id) == [first.id])

        // Search filtering
        listVM.searchText = "reminder"
        #expect(listVM.filteredNotes.map(\.id) == [second.id])
        #expect(listVM.noteCountText == "1 Match")

        // Delete
        listVM.searchText = ""
        listVM.delete(first)
        #expect(listVM.allNotes.count == 1)
        #expect(listVM.noteCountText == "1 Note")
    }

    @Test func sortByTitleOrdersAlphabetically() throws {
        let repository = try makeInMemoryRepository()
        try repository.createNote(title: "Zebra", body: "", isPinned: false)
        try repository.createNote(title: "Apple", body: "", isPinned: false)
        try repository.createNote(title: "Mango", body: "", isPinned: false)

        let listVM = NotesListViewModel(repository: repository)
        listVM.sortOption = .title

        #expect(listVM.filteredNotes.map(\.displayTitle) == ["Apple", "Mango", "Zebra"])
    }

    // MARK: - Editor ViewModel Tests

    @Test func emptyNewNoteIsNotPersistedOnFlush() throws {
        let repository = try makeInMemoryRepository()
        let editorVM = NoteEditorViewModel(note: nil, repository: repository)

        editorVM.title = "   "
        editorVM.body = "\n"
        editorVM.flushSave(cleanupIfEmpty: true)

        #expect(try repository.fetchNotes().isEmpty)
    }

    @Test func newNotePersistsOnFlushAndUpdatesOnSubsequentEdit() throws {
        let repository = try makeInMemoryRepository()
        let editorVM = NoteEditorViewModel(note: nil, repository: repository)

        editorVM.title = "Meeting Notes"
        editorVM.body = "Discuss roadmap"
        editorVM.flushSave(cleanupIfEmpty: true)

        let afterCreate = try repository.fetchNotes()
        #expect(afterCreate.count == 1)
        #expect(afterCreate.first?.title == "Meeting Notes")
        #expect(afterCreate.first?.body == "Discuss roadmap")

        editorVM.body = "Discuss Q1 roadmap"
        editorVM.flushSave(cleanupIfEmpty: false)

        let afterEdit = try repository.fetchNotes()
        #expect(afterEdit.count == 1)
        #expect(afterEdit.first?.body == "Discuss Q1 roadmap")
    }

    @Test func viewingExistingNoteDoesNotChangeUpdatedAt() throws {
        let repository = try makeInMemoryRepository()
        let originalDate = Date(timeIntervalSince1970: 1_700_000_000)
        let note = try repository.createNote(title: "Unchanged", body: "Content", isPinned: false)
        try repository.updateNote(note, title: "Unchanged", body: "Content", updatedAt: originalDate)

        let editorVM = NoteEditorViewModel(note: note, repository: repository)
        editorVM.flushSave(cleanupIfEmpty: true)

        let fetched = try repository.note(withID: note.id)
        #expect(fetched?.updatedAt == originalDate)
    }

    @Test func clearingExistingNoteDeletesOnClose() throws {
        let repository = try makeInMemoryRepository()
        let note = try repository.createNote(title: "Temporary", body: "Erase me", isPinned: false)

        let editorVM = NoteEditorViewModel(note: note, repository: repository)
        editorVM.title = ""
        editorVM.body = "   "
        editorVM.flushSave(cleanupIfEmpty: true)

        #expect(try repository.fetchNotes().isEmpty)
    }

    @Test func deleteFromEditorStopsAutoSave() throws {
        let repository = try makeInMemoryRepository()
        let note = try repository.createNote(title: "Delete Me", body: "Bye", isPinned: false)

        let editorVM = NoteEditorViewModel(note: note, repository: repository)
        editorVM.body = "Edited right before deleting"
        let deleted = editorVM.deleteNote()
        editorVM.flushSave(cleanupIfEmpty: true)

        #expect(deleted)
        #expect(try repository.fetchNotes().isEmpty)
    }
}
