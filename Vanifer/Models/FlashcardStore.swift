//
//  FlashcardStore.swift
//  Vanifer
//
//  Observable store that owns the full deck.
//
//  Sources of cards (in priority order applied on launch):
//    1. Persisted JSON in the user's Documents directory   (highest priority — has user edits)
//    2. Bundled SeedDeck                                    (fallback for first launch / wiped state)
//    3. Remote deck.json fetched via RemoteDeckService      (overlays on top of local for `.remote` cards)
//
//  User-created cards (origin: .local) are NEVER touched by the remote sync —
//  add, edit, delete remains the user's prerogative. Remote sync only ever
//  inserts/updates/removes cards whose `origin` is `.remote`.
//

import Foundation
import Observation

@MainActor
@Observable
final class FlashcardStore {
    var cards: [Flashcard] = []

    /// Status of the most recent remote sync. The UI can observe this.
    enum SyncStatus: Equatable {
        case idle
        case syncing
        case upToDate(at: Date)
        case updated(at: Date, added: Int, updated: Int, removed: Int)
        case failed(String)
    }
    var syncStatus: SyncStatus = .idle

    private static let seedVersionKey = "vanifer.lastAppliedSeedVersion"

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("vanifer-deck.json")
    }()

    private let remote = RemoteDeckService()

    init() {
        load()

        // Apply embedded seed on first launch or after a bundled-seed bump.
        // Crucially, this preserves user-added `.local` cards even on a bump —
        // we re-apply remote cards from the seed but never touch local ones.
        let lastApplied = UserDefaults.standard.integer(forKey: Self.seedVersionKey)
        if cards.isEmpty {
            cards = SeedDeck.cards
            UserDefaults.standard.set(SeedDeck.version, forKey: Self.seedVersionKey)
            save()
        } else if lastApplied < SeedDeck.version {
            let localOnly = cards.filter { $0.origin == .local }
            cards = SeedDeck.cards + localOnly
            UserDefaults.standard.set(SeedDeck.version, forKey: Self.seedVersionKey)
            save()
        }
    }

    // MARK: - CRUD (user actions)

    func add(_ card: Flashcard) {
        // Cards added via the app's Add tab are always .local.
        var c = card
        c.origin = .local
        cards.insert(c, at: 0)
        save()
    }

    func update(_ card: Flashcard) {
        guard let i = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[i] = card
        save()
    }

    func delete(_ card: Flashcard) {
        cards.removeAll { $0.id == card.id }
        save()
    }

    func cards(in categories: Set<FlashcardCategory>) -> [Flashcard] {
        guard !categories.isEmpty else { return cards }
        return cards.filter { categories.contains($0.category) }
    }

    /// Re-apply the bundled seed. Preserves user-added (`.local`) cards by default;
    /// pass `keepLocal: false` to nuke everything.
    func resetToSeed(keepLocal: Bool = true) {
        let localOnly = keepLocal ? cards.filter { $0.origin == .local } : []
        cards = SeedDeck.cards + localOnly
        UserDefaults.standard.set(SeedDeck.version, forKey: Self.seedVersionKey)
        save()
    }

    // MARK: - Remote sync

    /// Pull the remote deck and merge. Safe to call anytime; respects version
    /// gating in RemoteDeckService so repeated calls are cheap.
    @MainActor
    func syncFromRemote() async {
        syncStatus = .syncing
        do {
            guard let deck = try await remote.fetchIfNewer() else {
                if let when = remote.lastSyncedAt {
                    syncStatus = .upToDate(at: when)
                } else {
                    syncStatus = .upToDate(at: .now)
                }
                return
            }
            let (added, updated, removed) = merge(remote: deck)
            remote.markApplied(deck)
            save()
            syncStatus = .updated(at: .now, added: added, updated: updated, removed: removed)
        } catch {
            syncStatus = .failed(String(describing: error))
        }
    }

    /// Merge a remote deck into the local store.
    /// Returns (added, updated, removed) counts.
    @discardableResult
    private func merge(remote deck: RemoteDeck) -> (Int, Int, Int) {
        // Convert wire cards to Flashcards
        let incoming: [Flashcard] = deck.cards.compactMap { $0.toFlashcard() }
        let incomingByID = Dictionary(uniqueKeysWithValues: incoming.map { ($0.id, $0) })

        var added = 0
        var updated = 0
        var removed = 0

        // 1) Update or remove existing .remote cards
        var newCards: [Flashcard] = []
        for c in cards {
            if c.origin == .local {
                // User cards are sacred — keep as-is.
                newCards.append(c)
                continue
            }
            // .remote: compare against incoming
            if let r = incomingByID[c.id] {
                if r.english != c.english || r.spanish != c.spanish ||
                   r.notes != c.notes || r.category != c.category {
                    updated += 1
                }
                newCards.append(r)  // always take the remote version
            } else {
                // Remote no longer has this card -> retire it
                removed += 1
            }
        }

        // 2) Insert .remote cards we haven't seen before
        let existingRemoteIDs = Set(cards.filter { $0.origin == .remote }.map { $0.id })
        for r in incoming where !existingRemoteIDs.contains(r.id) {
            newCards.append(r)
            added += 1
        }

        cards = newCards
        return (added, updated, removed)
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Flashcard].self, from: data)
        else { return }
        cards = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(cards) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
