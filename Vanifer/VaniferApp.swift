//
//  VaniferApp.swift
//  Vanifer
//
//  App entry point. Owns the FlashcardStore and kicks off a remote deck sync
//  shortly after launch. Sync is best-effort: a failure (no network, bad URL,
//  malformed JSON) is silently logged and the app keeps using its local data.
//

import SwiftUI

@main
struct VaniferApp: App {
    @State private var store = FlashcardStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Color(red: 1.00, green: 0.42, blue: 0.88))
                .task {
                    // Fire-and-forget remote sync. Cheap if up to date.
                    await store.syncFromRemote()
                }
        }
    }
}
