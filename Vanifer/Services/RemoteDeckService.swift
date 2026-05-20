//
//  RemoteDeckService.swift
//  Vanifer
//
//  Fetches the canonical deck.json from a public URL (default: a raw GitHub
//  URL set via Self.remoteURL below) and decodes it into [Flashcard] suitable
//  for handing to FlashcardStore.merge(remoteCards:).
//
//  Networking is intentionally minimal: a plain GET with a short timeout, ETag
//  caching via URLCache, and a version check so we don't re-process unchanged
//  payloads. There is no authentication — the deck file is meant to be
//  publicly readable. If you need a private repo, swap to a token-authed fetch
//  here (e.g. add an `Authorization` header).
//
//  The other Claude on the scheduled task writes deck.json; this service only
//  reads it.
//

import Foundation

// MARK: - Wire types (mirror deck.json exactly)

struct RemoteCard: Decodable {
    let id: UUID
    let english: String
    let spanish: String
    let category: String
    let notes: String?
    let lessonId: String?
}

struct RemoteLesson: Decodable {
    let id: String
    let incorporatedAt: String?
}

struct RemoteLessons: Decodable {
    let incorporated: [RemoteLesson]?
}

struct RemoteDeck: Decodable {
    let schemaVersion: Int
    let deckVersion: Int
    let updatedAt: String
    let cards: [RemoteCard]
    let lessons: RemoteLessons?
}

// MARK: - Errors

enum RemoteDeckError: Error, CustomStringConvertible {
    case noURLConfigured
    case badStatus(Int)
    case decodeFailed(String)

    var description: String {
        switch self {
        case .noURLConfigured: return "No remote deck URL configured."
        case .badStatus(let n): return "HTTP \(n)"
        case .decodeFailed(let m): return "Decode failed: \(m)"
        }
    }
}

// MARK: - Service

@MainActor
final class RemoteDeckService {

    /// The canonical raw URL of deck.json. Set this once, after creating the
    /// GitHub repo (see VANIFER_REMOTE_SETUP.md). Leave as nil to disable
    /// remote sync (the app will still work with the bundled seed).
    static let remoteURL: URL? = URL(string:
        "https://raw.githubusercontent.com/andyseavers/vanifer-deck/main/deck.json"
    )

    private static let lastSyncedVersionKey = "vanifer.remote.lastSyncedDeckVersion"
    private static let lastSyncedAtKey      = "vanifer.remote.lastSyncedAt"

    /// Fetch the remote deck and return it if (and only if) its `deckVersion`
    /// is newer than the locally-tracked last-synced version.
    /// Returns nil for "no update available." Throws for network/parse errors.
    func fetchIfNewer() async throws -> RemoteDeck? {
        guard let url = Self.remoteURL, url.absoluteString.contains("CHANGE-ME") == false else {
            // URL hasn't been configured yet — silently skip.
            return nil
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        req.cachePolicy = .reloadRevalidatingCacheData

        let (data, response) = try await URLSession.shared.data(for: req)

        guard let http = response as? HTTPURLResponse else {
            throw RemoteDeckError.badStatus(0)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw RemoteDeckError.badStatus(http.statusCode)
        }

        let decoder = JSONDecoder()
        let deck: RemoteDeck
        do {
            deck = try decoder.decode(RemoteDeck.self, from: data)
        } catch {
            throw RemoteDeckError.decodeFailed(String(describing: error))
        }

        let lastSynced = UserDefaults.standard.integer(forKey: Self.lastSyncedVersionKey)
        guard deck.deckVersion > lastSynced else {
            return nil   // no update
        }

        return deck
    }

    /// Mark a remote deck as successfully applied.
    func markApplied(_ deck: RemoteDeck) {
        UserDefaults.standard.set(deck.deckVersion, forKey: Self.lastSyncedVersionKey)
        UserDefaults.standard.set(Date(),           forKey: Self.lastSyncedAtKey)
    }

    var lastSyncedAt: Date? {
        UserDefaults.standard.object(forKey: Self.lastSyncedAtKey) as? Date
    }

    var lastSyncedVersion: Int {
        UserDefaults.standard.integer(forKey: Self.lastSyncedVersionKey)
    }
}

// MARK: - Mapping wire -> domain

extension RemoteCard {
    /// Convert to a Flashcard. Returns nil if `category` is unrecognized.
    ///
    /// Matching is tolerant: case-insensitive and whitespace-insensitive so
    /// "vocabulary", "Vocabulary", "  vocabulary " all resolve correctly. If
    /// we ever add multi-word categories ("Common Phrases") this still works.
    func toFlashcard() -> Flashcard? {
        let normalize: (String) -> String = { s in
            s.lowercased().filter { !$0.isWhitespace }
        }
        let needle = normalize(category)
        guard let cat = FlashcardCategory.allCases.first(where: { normalize($0.rawValue) == needle })
        else { return nil }
        return Flashcard(
            id: id,
            english: english,
            spanish: spanish,
            category: cat,
            notes: notes ?? "",
            origin: .remote
        )
    }
}
