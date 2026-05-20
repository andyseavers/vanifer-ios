//
//  Category.swift
//  Vanifer
//
//  Categories of Spanish-language flashcards. Each category carries an SF Symbol
//  and a tint color so we can render consistent chips, headers, and badges
//  throughout the app.
//

import SwiftUI

enum FlashcardCategory: String, CaseIterable, Identifiable, Codable, Hashable {
    case vocabulary    = "Vocabulary"
    case verbs         = "Verbs"
    case conjugation   = "Conjugation"
    case phrases       = "Phrases"
    case grammar       = "Grammar"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .vocabulary:  return "character.book.closed.fill"
        case .verbs:       return "bolt.fill"
        case .conjugation: return "arrow.triangle.branch"
        case .phrases:     return "quote.bubble.fill"
        case .grammar:     return "text.book.closed.fill"
        }
    }

    var tint: Color {
        switch self {
        case .vocabulary:  return Color(red: 1.00, green: 0.42, blue: 0.88) // pink
        case .verbs:       return Color(red: 1.00, green: 0.55, blue: 0.20) // orange
        case .conjugation: return Color(red: 0.40, green: 0.78, blue: 1.00) // sky
        case .phrases:     return Color(red: 0.65, green: 0.50, blue: 1.00) // violet
        case .grammar:     return Color(red: 0.30, green: 0.85, blue: 0.65) // mint
        }
    }
}
