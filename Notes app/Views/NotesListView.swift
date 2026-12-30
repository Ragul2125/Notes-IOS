//
//  NotesListView.swift
//  Notes app
//

import SwiftUI

/// Home screen inspired by Apple Notes with large title, search bar, note count, list of notes, and New Note button.
struct NotesListView: View {
    private enum NoteRoute: Hashable {
        case new
        case edit(UUID)
    }

    private let repository: NotesRepositoryProtocol
    @State private var viewModel: NotesListViewModel
    @State private var navigationPath: [NoteRoute] = []
    @Environment(\.colorScheme) private var colorScheme

    init(repository: NotesRepositoryProtocol) {
        self.repository = repository
        _viewModel = State(initialValue: NotesListViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if !viewModel.hasNotes {
                    emptyLibraryView
                } else if !viewModel.hasSearchResults {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else {
                    notesList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Notes")
            .navigationBarTitleDisplayMode(.large)
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    sortMenu
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    // Balances the trailing compose button so the note count stays optically centered.
                    Color.clear
                        .frame(width: 28, height: 28)
                        .accessibilityHidden(true)

                    Spacer()

                    Text(viewModel.noteCountText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .accessibilityLabel(viewModel.noteCountAccessibilityText)

                    Spacer()

                    Button {
                        openNewNote()
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 19, weight: .regular))
                    }
                    .accessibilityLabel("New Note")
                    .accessibilityHint("Opens a blank note editor")
                }
            }
            .navigationDestination(for: NoteRoute.self) { route in
                destinationView(for: route)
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
                viewModel.loadNotes()
            }
            .onChange(of: navigationPath) { oldPath, newPath in
                if newPath.count < oldPath.count {
                    viewModel.loadNotes()
                }
            }
        }
    }

    // MARK: - Subviews

    private var notesList: some View {
        List {
            if !viewModel.pinnedNotes.isEmpty {
                Section {
                    ForEach(viewModel.pinnedNotes) { note in
                        noteRow(for: note, showsPinBadge: false)
                    }
                    .onDelete { offsets in
                        viewModel.deleteNotes(from: viewModel.pinnedNotes, at: offsets)
                    }
                } header: {
                    Label("Pinned", systemImage: "pin.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .textCase(nil)
                }
            }

            if !viewModel.unpinnedNotes.isEmpty {
                Section {
                    ForEach(viewModel.unpinnedNotes) { note in
                        noteRow(for: note, showsPinBadge: false)
                    }
                    .onDelete { offsets in
                        viewModel.deleteNotes(from: viewModel.unpinnedNotes, at: offsets)
                    }
                } header: {
                    if !viewModel.pinnedNotes.isEmpty {
                        Text("Notes")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .textCase(nil)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
        .animation(.default, value: viewModel.sortOption)
        .animation(.default, value: viewModel.pinnedNotes.map(\.id))
    }

    private func noteRow(for note: Note, showsPinBadge: Bool) -> some View {
        Button {
            navigationPath.append(.edit(note.id))
        } label: {
            NoteRowView(note: note, showsPinBadge: showsPinBadge)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                viewModel.togglePin(note)
            } label: {
                Label(
                    note.isPinned ? "Unpin" : "Pin",
                    systemImage: note.isPinned ? "pin.slash.fill" : "pin.fill"
                )
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                viewModel.delete(note)
            } label: {
                Label("Delete", systemImage: "trash.fill")
            }
        }
        .contextMenu {
            Button {
                viewModel.togglePin(note)
            } label: {
                Label(
                    note.isPinned ? "Unpin Note" : "Pin Note",
                    systemImage: note.isPinned ? "pin.slash" : "pin"
                )
            }

            if !note.isContentEmpty {
                ShareLink(item: note.shareableText) {
                    Label("Share Note", systemImage: "square.and.arrow.up")
                }
            }

            Divider()

            Button(role: .destructive) {
                viewModel.delete(note)
            } label: {
                Label("Delete Note", systemImage: "trash")
            }
        }
    }

    private var emptyLibraryView: some View {
        ContentUnavailableView {
            Label("No Notes", systemImage: "note.text")
        } description: {
            Text("Tap the compose button below to capture your first thought.")
        } actions: {
            Button {
                openNewNote()
            } label: {
                Text("New Note")
                    .fontWeight(.semibold)
                    .foregroundStyle(colorScheme == .dark ? .black : .white)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort By", selection: $viewModel.sortOption) {
                ForEach(NotesSortOption.allCases) { option in
                    Label(option.label, systemImage: option.systemImage)
                        .tag(option)
                }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .disabled(!viewModel.hasNotes)
        .accessibilityLabel("Sort and view options")
    }

    @ViewBuilder
    private func destinationView(for route: NoteRoute) -> some View {
        switch route {
        case .new:
            NoteEditorView(
                viewModel: NoteEditorViewModel(note: nil, repository: repository)
            )
        case .edit(let id):
            if let note = viewModel.note(withID: id) {
                NoteEditorView(
                    viewModel: NoteEditorViewModel(note: note, repository: repository)
                )
            } else {
                ContentUnavailableView(
                    "Note Unavailable",
                    systemImage: "exclamationmark.triangle",
                    description: Text("This note may have been deleted.")
                )
            }
        }
    }

    // MARK: - Actions

    private func openNewNote() {
        navigationPath.append(.new)
    }
}

#Preview("With Notes") {
    let container = NotesDataController.makePreviewContainer()
    let repository = SwiftDataNotesRepository(modelContext: container.mainContext)
    NotesListView(repository: repository)
        .modelContainer(container)
}

#Preview("Empty") {
    let container = try! NotesDataController.makeContainer(inMemory: true)
    let repository = SwiftDataNotesRepository(modelContext: container.mainContext)
    NotesListView(repository: repository)
        .modelContainer(container)
}
