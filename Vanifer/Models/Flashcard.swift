//
//  Flashcard.swift
//  Vanifer
//
//  A single flashcard. English is the prompt; Spanish is the answer. Optional
//  notes can carry a usage hint (gender, conjugation form, etc.). The `origin`
//  field distinguishes user-created cards from cards that came from the remote
//  deck — the remote sync only ever touches `.remote` cards, never `.local`.
//

import Foundation

struct Flashcard: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var english: String
    var spanish: String
    var category: FlashcardCategory
    var notes: String = ""
    var createdAt: Date = .now
    var origin: Origin = .local

    enum Origin: String, Codable, Hashable {
        case local      // user-added, in the app
        case remote     // synced from deck.json
    }

    // MARK: - Codable (custom for forward/backward compatibility)
    //
    // Older user JSON (saved before the `origin` field existed) doesn't include
    // the key. We default it to `.local` in that case so user-created cards
    // pre-update aren't accidentally wiped by a remote sync that thinks they're
    // stale remote entries.

    enum CodingKeys: String, CodingKey {
        case id, english, spanish, category, notes, createdAt, origin
    }

    init(
        id: UUID = UUID(),
        english: String,
        spanish: String,
        category: FlashcardCategory,
        notes: String = "",
        createdAt: Date = .now,
        origin: Origin = .local
    ) {
        self.id = id
        self.english = english
        self.spanish = spanish
        self.category = category
        self.notes = notes
        self.createdAt = createdAt
        self.origin = origin
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id        = try c.decodeIfPresent(UUID.self,              forKey: .id)        ?? UUID()
        self.english   = try c.decode(String.self,                     forKey: .english)
        self.spanish   = try c.decode(String.self,                     forKey: .spanish)
        self.category  = try c.decode(FlashcardCategory.self,          forKey: .category)
        self.notes     = try c.decodeIfPresent(String.self,            forKey: .notes)     ?? ""
        self.createdAt = try c.decodeIfPresent(Date.self,              forKey: .createdAt) ?? .now
        self.origin    = try c.decodeIfPresent(Origin.self,            forKey: .origin)    ?? .local
    }
}
