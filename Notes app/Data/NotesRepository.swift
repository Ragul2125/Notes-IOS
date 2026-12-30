//
//  NotesRepository.swift
//  Notes app
//

import Foundation
import SwiftData

/// Abstraction over note persistence so ViewModels stay decoupled from SwiftData internals.
@MainActor
protocol NotesRepositoryProtocol {
    func fetchNotes() throws -> [Note]
    func note(withID id: UUID) throws -> Note?
    @discardableResult
    func createNote(title: String, body: String, isPinned: Bool) throws -> Note
    func updateNote(_ note: Note, title: String, body: String, updatedAt: Date) throws
    func togglePin(for note: Note) throws
    func deleteNote(_ note: Note) throws
    func save() throws
}

/// SwiftData-backed implementation of `NotesRepositoryProtocol`.
@MainActor
final class SwiftDataNotesRepository: NotesRepositoryProtocol {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchNotes() throws -> [Note] {
        let descriptor = FetchDescriptor<Note>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func note(withID id: UUID) throws -> Note? {
        let targetID = id
        var descriptor = FetchDescriptor<Note>(
            predicate: #Predicate<Note> { note in
                note.id == targetID
            }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    @discardableResult
    func createNote(title: String, body: String, isPinned: Bool = false) throws -> Note {
        let now = Date()
        let note = Note(
            title: title,
            body: body,
            createdAt: now,
            updatedAt: now,
            isPinned: isPinned
        )
        modelContext.insert(note)
        try modelContext.save()
        return note
    }

    func updateNote(_ note: Note, title: String, body: String, updatedAt: Date = Date()) throws {
        note.title = title
        note.body = body
        note.updatedAt = updatedAt
        try modelContext.save()
    }

    func togglePin(for note: Note) throws {
        note.isPinned.toggle()
        try modelContext.save()
    }

    func deleteNote(_ note: Note) throws {
        modelContext.delete(note)
        try modelContext.save()
    }

    func save() throws {
        if modelContext.hasChanges {
            try modelContext.save()
        }
    }
}

