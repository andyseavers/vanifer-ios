# Vanifer

A modern, native iOS flashcard app for learning Spanish. Built in **SwiftUI**
with Apple's **Liquid Glass** design language (iOS 26+) and a graceful fallback
to `.ultraThinMaterial` for iOS 18/25.

## Features

- **Study tab** — Free-form practice. Filter by one or more categories
  (Vocabulary, Verbs, Conjugation, Phrases, Grammar). Tap or swipe to flip the
  card. Swipe left/right to navigate.
- **Add tab** — Form to add a new card with category, English, Spanish, and an
  optional note. Existing deck shown below with one-tap delete.
- **Quiz tab** — Pick one or more categories and how many cards from each. Tap
  the card to reveal the answer, then self-grade Correct / Incorrect. Final
  screen shows your percentage and per-category breakdown.
- **Persistence** — Cards are saved as JSON in the app's Documents directory,
  so they survive relaunch. Twenty example cards are seeded on first launch.
- **Modern design** — Animated aurora background, Liquid Glass cards/chips/
  buttons, true 3D flip animation, spring physics throughout, SF Symbols.

## Requirements

- Xcode 16 or 26 (Xcode 26 recommended for true Liquid Glass)
- iOS 18.0 minimum deployment target (iOS 26 enables Liquid Glass)
- Swift 5.10+

## Getting it into Xcode

**The fast path:** double-click `Vanifer.xcodeproj`. The project file is
included, so Xcode opens with everything wired up — sources, asset catalog,
deployment target (iOS 18), bundle identifier, accent color, app icon slot.
Pick a simulator and press **Cmd-R**.

The first time you build to a real device, set your team:
**Project ▸ Vanifer target ▸ Signing & Capabilities ▸ Team**.

**If the project file ever gets corrupted**, you can rebuild it manually:

1. Open Xcode → **File ▸ New ▸ Project…**
2. Choose **iOS ▸ App** → **Product Name:** `Vanifer`, **Interface:** SwiftUI,
   **Language:** Swift, **Storage:** None.
3. Delete the auto-generated `VaniferApp.swift`, `ContentView.swift`, and
   `Assets.xcassets`.
4. Drag this folder's `Vanifer/Vanifer/` contents into the project navigator
   (Copy items if needed, Create groups, target = Vanifer).
5. Set **Minimum Deployments** to **iOS 18.0** under the target's General tab.
6. Build & run.

## Project structure

```
Vanifer/
├── VaniferApp.swift              ← @main, builds the FlashcardStore
├── ContentView.swift             ← Root TabView (Study / Add / Quiz)
├── Models/
│   ├── Category.swift            ← FlashcardCategory enum + tint + symbol
│   ├── Flashcard.swift           ← Codable card model
│   └── FlashcardStore.swift      ← @Observable store + JSON persistence + seed
├── Views/
│   ├── StudyView.swift           ← Free-study mode
│   ├── AddCardView.swift         ← Card creation form + deck list
│   ├── QuizView.swift            ← Quiz setup → question → score flow
│   └── Components/
│       ├── AnimatedBackground.swift   ← Aurora gradient blobs
│       ├── GlassSurface.swift         ← Liquid Glass wrapper modifier
│       ├── CategoryChip.swift         ← Pill filter chip
│       └── FlashcardView.swift        ← The flipping card (3D rotation)
└── Assets.xcassets/
    ├── AccentColor.colorset/
    └── AppIcon.appiconset/
```

## Design notes

- **Liquid Glass:** Apple's design language for iOS 26. We use `.glassEffect()`
  with shape, tint, and interactive variants. On iOS 25 and earlier we fall
  back to `.ultraThinMaterial` with a soft gradient border so the look stays
  consistent.
- **Aurora background:** Required behind any glass. Without colorful content
  behind it, glass has nothing to refract and looks gray. The
  `AnimatedBackground` view provides slow-moving color blobs.
- **3D flip:** `rotation3DEffect` around the Y axis with mid-flip opacity
  crossover so text is never displayed mirrored.
- **Dark-first:** The aesthetic is locked to dark mode in `VaniferApp.swift`
  (remove `.preferredColorScheme(.dark)` to enable light mode too).

## Adding your own content

The example deck in `FlashcardStore.seedDeck` exists so the app is alive on
first run. Replace it (or add to it through the **Add** tab) with your own
study material. The deck file lives at
`<Documents>/vanifer-deck.json` once persisted.

## Why "Vanifer"

Your call.
