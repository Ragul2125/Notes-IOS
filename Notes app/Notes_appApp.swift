//
//  Notes_appApp.swift
//  Notes app
//
//  Created by vishal on 22/12/26.
//

import SwiftData
import SwiftUI

@main
struct Notes_appApp: App {
    private let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try NotesDataController.makeContainer()
        } catch {
            fatalError("Failed to initialize SwiftData container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
