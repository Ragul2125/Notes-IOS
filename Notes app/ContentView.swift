//
//  ContentView.swift
//  Notes app
//
//  Created by vishal on 22/12/26.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NotesListView(
            repository: SwiftDataNotesRepository(modelContext: modelContext)
        )
    }
}

#Preview {
    let container = NotesDataController.makePreviewContainer()
    ContentView()
        .modelContainer(container)
}
