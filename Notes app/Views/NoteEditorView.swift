//
//  NoteEditorView.swift
//  Notes app
//

import SwiftUI

/// Full-screen native note editor with editable title and body, auto-save, share, pin, and delete actions.
struct NoteEditorView: View {
    private enum EditorField: Hashable {
        case title
        case body
    }

    @State private var viewModel: NoteEditorViewModel
    @FocusState private var focusedField: EditorField?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: NoteEditorViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            timestampHeader
                .padding(.top, 8)
                .padding(.bottom, 12)

            titleField
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

            bodyEditor
                .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.systemBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                moreActionsMenu

                if focusedField != nil {
                    Button("Done") {
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                }
            }

            ToolbarItemGroup(placement: .keyboard) {
                Text(viewModel.wordCountText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Spacer()

                Button {
                    focusedField = nil
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.body)
                }
                .accessibilityLabel("Dismiss keyboard")
            }
        }
        .alert("Delete Note?", isPresented: $viewModel.isShowingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                if viewModel.deleteNote() {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This note will be permanently deleted from your device.")
        }
        .alert(
            "Something Went Wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented { viewModel.clearError() }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                viewModel.clearError()
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear {
            if viewModel.isNewNote {
                focusedField = .title
            }
        }
        .onDisappear {
            viewModel.flushSave(cleanupIfEmpty: true)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .inactive || newPhase == .background {
                viewModel.flushSave(cleanupIfEmpty: false)
            }
        }
    }

    // MARK: - Subviews

    private var timestampHeader: some View {
        HStack(spacing: 6) {
            if viewModel.isPinned {
                Image(systemName: "pin.fill")
                    .font(.caption2)
                    .foregroundStyle(.tint)
            }

            Text(viewModel.timestampText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(viewModel.isPinned ? "Pinned, edited \(viewModel.timestampText)" : "Edited \(viewModel.timestampText)")
    }

    private var titleField: some View {
        TextField("Title", text: $viewModel.title, axis: .vertical)
            .font(.title2.weight(.bold))
            .foregroundStyle(.primary)
            .submitLabel(.next)
            .focused($focusedField, equals: .title)
            .accessibilityLabel("Note title")
            .onChange(of: viewModel.title) { _, newValue in
                handleTitleNewlineIfNeeded(newValue)
            }
    }

    private var bodyEditor: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $viewModel.body)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(4)
                .scrollContentBackground(.hidden)
                .focused($focusedField, equals: .body)
                .accessibilityLabel("Note body")

            if viewModel.body.isEmpty {
                Text("Start writing…")
                    .font(.body)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 8)
                    .padding(.leading, 5)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var moreActionsMenu: some View {
        Menu {
            Button {
                viewModel.togglePin()
            } label: {
                Label(
                    viewModel.isPinned ? "Unpin Note" : "Pin Note",
                    systemImage: viewModel.isPinned ? "pin.slash" : "pin"
                )
            }

            if !viewModel.isContentEmpty {
                ShareLink(item: viewModel.shareableText) {
                    Label("Share Note", systemImage: "square.and.arrow.up")
                }
            }

            Divider()

            Button(role: .destructive) {
                viewModel.isShowingDeleteConfirmation = true
            } label: {
                Label("Delete Note", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel("More actions")
    }

    // MARK: - Helpers

    /// Intercepts Return or multi-line paste in the title field and advances cleanly into the note body.
    private func handleTitleNewlineIfNeeded(_ newValue: String) {
        guard let newlineIndex = newValue.firstIndex(of: "\n") else { return }

        let titlePrefix = String(newValue[..<newlineIndex])
        let afterNewlineIndex = newValue.index(after: newlineIndex)
        let overflow = String(newValue[afterNewlineIndex...])

        viewModel.title = titlePrefix

        if !overflow.isEmpty {
            viewModel.body = viewModel.body.isEmpty ? overflow : "\(overflow)\n\(viewModel.body)"
        }

        focusedField = .body
    }
}

#Preview {
    let container = NotesDataController.makePreviewContainer()
    let repository = SwiftDataNotesRepository(modelContext: container.mainContext)
    let sample = (try? repository.fetchNotes().first)

    NavigationStack {
        NoteEditorView(
            viewModel: NoteEditorViewModel(note: sample, repository: repository)
        )
    }
    .modelContainer(container)
}
