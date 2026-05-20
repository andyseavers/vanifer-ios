//
//  StudyView.swift
//  Vanifer
//
//  Free study mode. Pick one or more category filters at the top, then flip
//  through cards. Swipe left/right to navigate, tap to flip.
//

import SwiftUI

struct StudyView: View {
    @Environment(FlashcardStore.self) private var store

    @State private var selectedCategories: Set<FlashcardCategory> = []
    @State private var currentIndex: Int = 0
    @State private var isFlipped: Bool = false
    @State private var dragOffset: CGSize = .zero

    private var filteredCards: [Flashcard] {
        store.cards(in: selectedCategories)
    }

    var body: some View {
        ZStack {
            AnimatedBackground()

            VStack(spacing: 0) {
                header

                filterBar
                    .padding(.top, 4)
                    .padding(.bottom, 12)

                if filteredCards.isEmpty {
                    emptyState
                        .padding(.top, 60)
                    Spacer()
                } else {
                    cardArea
                    progressBar
                        .padding(.horizontal, 24)
                        .padding(.bottom, 8)
                    controls
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                }
            }
        }
        .onChange(of: selectedCategories) { _, _ in
            currentIndex = 0
            isFlipped = false
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Study")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(filteredCards.count) cards in deck")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                AllChip(isSelected: selectedCategories.isEmpty) {
                    selectedCategories.removeAll()
                }
                ForEach(FlashcardCategory.allCases) { cat in
                    CategoryChip(category: cat, isSelected: selectedCategories.contains(cat)) {
                        if selectedCategories.contains(cat) {
                            selectedCategories.remove(cat)
                        } else {
                            selectedCategories.insert(cat)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
        }
    }

    // MARK: - Card Area

    private var cardArea: some View {
        GeometryReader { geo in
            ZStack {
                if let card = filteredCards[safe: currentIndex] {
                    FlashcardView(card: card, isFlipped: $isFlipped)
                        .frame(width: geo.size.width - 48, height: geo.size.height - 24)
                        .offset(x: dragOffset.width)
                        .rotationEffect(.degrees(Double(dragOffset.width / 25)))
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    // Only horizontal nav drag; vertical swipes still flip via inner gesture
                                    if abs(value.translation.width) > abs(value.translation.height) {
                                        dragOffset = value.translation
                                    }
                                }
                                .onEnded { value in
                                    let threshold: CGFloat = 90
                                    if value.translation.width < -threshold {
                                        next()
                                    } else if value.translation.width > threshold {
                                        prev()
                                    } else {
                                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                                            dragOffset = .zero
                                        }
                                    }
                                }
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var progressBar: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(currentIndex + 1) / \(filteredCards.count)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
            }
            GeometryReader { geo in
                let progress = filteredCards.isEmpty ? 0 : CGFloat(currentIndex + 1) / CGFloat(filteredCards.count)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.12))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.00, green: 0.42, blue: 0.88), Color(red: 0.65, green: 0.50, blue: 1.00)],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * progress))
                        .animation(.spring(response: 0.5, dampingFraction: 0.9), value: progress)
                }
            }
            .frame(height: 6)
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            controlButton(symbol: "chevron.left", label: "Previous", action: prev)
            controlButton(symbol: "shuffle", label: "Shuffle", action: shuffle)
            controlButton(symbol: "chevron.right", label: "Next", action: next)
        }
    }

    private func controlButton(symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .glassSurface(cornerRadius: 22, interactive: true)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "tray")
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(.white.opacity(0.7))
            Text("No cards match those filters")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Text("Try selecting different categories, or add a new card from the Add tab.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    // MARK: - Actions

    private func next() {
        guard !filteredCards.isEmpty else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            dragOffset = CGSize(width: -500, height: 0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                isFlipped = false
                currentIndex = (currentIndex + 1) % filteredCards.count
                dragOffset = CGSize(width: 500, height: 0)
            }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                dragOffset = .zero
            }
        }
    }

    private func prev() {
        guard !filteredCards.isEmpty else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            dragOffset = CGSize(width: 500, height: 0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                isFlipped = false
                currentIndex = (currentIndex - 1 + filteredCards.count) % filteredCards.count
                dragOffset = CGSize(width: -500, height: 0)
            }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                dragOffset = .zero
            }
        }
    }

    private func shuffle() {
        isFlipped = false
        currentIndex = Int.random(in: 0..<max(filteredCards.count, 1))
    }
}

// MARK: - Helpers

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
