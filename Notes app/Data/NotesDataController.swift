//
//  NotesDataController.swift
//  Notes app
//

import Foundation
import SwiftData

/// Configures and provides the SwiftData `ModelContainer` for the app, previews, and tests.
enum NotesDataController {
    static let schema = Schema([Note.self])

    /// Creates a SwiftData container.
    /// - Parameter inMemory: Use `true` for SwiftUI previews and unit tests.
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// Pre-populated in-memory container for SwiftUI previews.
    @MainActor
    static func makePreviewContainer() -> ModelContainer {
        let container: ModelContainer
        do {
            container = try makeContainer(inMemory: true)
        } catch {
            fatalError("Failed to create preview ModelContainer: \(error)")
        }

        let context = container.mainContext
        let now = Date()
        let samples: [Note] = [
            Note(
                title: "Weekend Trip Packing",
                body: "Passport, chargers, lightweight jacket, running shoes, and sunglasses. Check weather forecast Friday night.",
                createdAt: now.addingTimeInterval(-3600 * 50),
                updatedAt: now.addingTimeInterval(-60 * 24),
                isPinned: true
            ),
            Note(
                title: "Grocery List",
                body: "Milk, eggs, sourdough bread, avocados, blueberries, oat milk, coffee beans, and olive oil.",
                createdAt: now.addingTimeInterval(-3600 * 12),
                updatedAt: now.addingTimeInterval(-3600 * 3)
            ),
            Note(
                title: "Book Recommendations",
                body: "The Design of Everyday Things\nAtomic Habits\nProject Hail Mary\nBuild by Tony Fadell",
                createdAt: now.addingTimeInterval(-86400 * 3),
                updatedAt: now.addingTimeInterval(-86400)
            ),
            Note(
                title: "Product Ideas",
                body: "Explore a minimal habit tracker with Home Screen widgets, subtle haptics, and instant iCloud sync.",
                createdAt: now.addingTimeInterval(-86400 * 8),
                updatedAt: now.addingTimeInterval(-86400 * 4)
            )
        ]

        samples.forEach { context.insert($0) }
        try? context.save()
        return container
    }
}

