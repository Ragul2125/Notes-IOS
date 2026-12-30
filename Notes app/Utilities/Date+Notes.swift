//
//  Date+Notes.swift
//  Notes app
//

import Foundation

extension Date {
    /// Compact Apple Notes–style timestamp used in the notes list.
    /// - Today: time (e.g. "9:05 PM")
    /// - Yesterday: "Yesterday"
    /// - Within last 7 days: weekday name (e.g. "Monday")
    /// - Older: short localized date (e.g. "12/01/26")
    func notesListFormatted(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> String {
        if calendar.isDate(self, inSameDayAs: referenceDate) {
            return formatted(date: .omitted, time: .shortened)
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: referenceDate),
           calendar.isDate(self, inSameDayAs: yesterday) {
            return "Yesterday"
        }

        if let weekAgo = calendar.date(byAdding: .day, value: -7, to: referenceDate),
           self >= weekAgo && self <= referenceDate {
            return formatted(.dateTime.weekday(.wide))
        }

        return formatted(date: .numeric, time: .omitted)
    }

    /// Full timestamp displayed at the top of the note editor.
    func notesEditorFormatted(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> String {
        if calendar.isDate(self, inSameDayAs: referenceDate) {
            return "Today at \(formatted(date: .omitted, time: .shortened))"
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: referenceDate),
           calendar.isDate(self, inSameDayAs: yesterday) {
            return "Yesterday at \(formatted(date: .omitted, time: .shortened))"
        }

        return formatted(
            .dateTime
                .day()
                .month(.abbreviated)
                .year()
                .hour()
                .minute()
        )
    }
}

