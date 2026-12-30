//
//  NoteEditorViewModel.swift
//  Notes app
//

import Foundation
import Observation

/// Manages editing state, debounced auto-save, pin state, and deletion for a single note.
@MainActor
@Observable
final class NoteEditorViewModel {
    private let repository: NotesRepositoryProtocol
    private let autoSaveDelay: Duration

    private(set) var note: Note?
    private(set) var lastEditedAt: Date
    private(set) var hasUnsavedChanges: Bool = false
    private(set) var didDelete: Bool = false

    private var lastSavedTitle: String
    private var lastSavedBody: String
    private var autoSaveTask: Task<Void, Never>?

    var title: String {
        didSet {
            guard title != oldValue else { return }
            markDirtyAndScheduleSave()
        }
    }

    var body: String {
        didSet {
            guard body != oldValue else { return }
            markDirtyAndScheduleSave()
        }
    }

    var isPinned: Bool
    var isShowingDeleteConfirmation: Bool = false
    var errorMessage: String?

    init(
        note: Note? = nil,
        repository: NotesRepositoryProtocol,
        autoSaveDelay: Duration = .milliseconds(400)
    ) {
        self.note = note
        self.repository = repository
        self.autoSaveDelay = autoSaveDelay

        let initialTitle = note?.title ?? ""
        let initialBody = note?.body ?? ""
        self.title = initialTitle
        self.body = initialBody
        self.lastSavedTitle = initialTitle
        self.lastSavedBody = initialBody
        self.isPinned = note?.isPinned ?? false
        self.lastEditedAt = note?.updatedAt ?? Date()
    }

    // MARK: - Computed Properties

    var isNewNote: Bool {
        note == nil
    }

    var isContentEmpty: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var timestampText: String {
        lastEditedAt.notesEditorFormatted()
    }

    var wordCount: Int {
        let combined = "\(title) \(body)"
        return combined.split { $0.isWhitespace || $0.isNewline }.count
    }

    var wordCountText: String {
        wordCount == 1 ? "1 word" : "\(wordCount) words"
    }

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

    // MARK: - Auto-Save & Persistence

    private func markDirtyAndScheduleSave() {
        guard !didDelete else { return }
        hasUnsavedChanges = (title != lastSavedTitle || body != lastSavedBody)
        guard hasUnsavedChanges else {
            autoSaveTask?.cancel()
            autoSaveTask = nil
            return
        }

        autoSaveTask?.cancel()
        let delay = autoSaveDelay
        autoSaveTask = Task { [weak self] in
            do {
                try await Task.sleep(for: delay)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.persistChanges(cleanupIfEmpty: false)
        }
    }

    /// Immediately persists pending edits (e.g., when dismissing the view or backgrounding the app).
    func flushSave(cleanupIfEmpty: Bool) {
        autoSaveTask?.cancel()
        autoSaveTask = nil
        persistChanges(cleanupIfEmpty: cleanupIfEmpty)
    }

    private func persistChanges(cleanupIfEmpty: Bool) {
        guard !didDelete else { return }

        if isContentEmpty {
            if cleanupIfEmpty, let existing = note {
                do {
                    try repository.deleteNote(existing)
                    note = nil
                    hasUnsavedChanges = false
                } catch {
                    errorMessage = "Unable to remove empty note: \(error.localizedDescription)"
                }
            } else {
                hasUnsavedChanges = false
            }
            return
        }

        guard hasUnsavedChanges || note == nil else { return }

        let now = Date()
        do {
            if let existing = note {
                try repository.updateNote(existing, title: title, body: body, updatedAt: now)
            } else {
                let created = try repository.createNote(title: title, body: body, isPinned: isPinned)
                note = created
            }
            lastSavedTitle = title
            lastSavedBody = body
            lastEditedAt = now
            hasUnsavedChanges = false
        } catch {
            errorMessage = "Unable to save note: \(error.localizedDescription)"
        }
    }

    // MARK: - Actions

    func togglePin() {
        guard !didDelete else { return }
        if let existing = note {
            do {
                try repository.togglePin(for: existing)
                isPinned = existing.isPinned
            } catch {
                errorMessage = "Unable to update pin state: \(error.localizedDescription)"
            }
        } else {
            isPinned.toggle()
        }
    }

    /// Deletes the current note if it has been persisted, and stops any pending auto-save.
    @discardableResult
    func deleteNote() -> Bool {
        autoSaveTask?.cancel()
        autoSaveTask = nil
        didDelete = true
        hasUnsavedChanges = false

        guard let existing = note else {
            return true
        }

        do {
            try repository.deleteNote(existing)
            note = nil
            return true
        } catch {
            didDelete = false
            errorMessage = "Unable to delete note: \(error.localizedDescription)"
            return false
        }
    }

    func clearError() {
        errorMessage = nil
    }
}

