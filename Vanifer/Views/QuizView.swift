//
//  QuizView.swift
//  Vanifer
//
//  Quiz flow:
//    1. Setup    — pick categories and per-category count
//    2. Question — show card, tap to reveal answer
//    3. Grade    — user self-marks correct / incorrect
//    4. Score    — final summary with score and per-category breakdown
//

import SwiftUI

struct QuizView: View {
    @Environment(FlashcardStore.self) private var store

    @State private var phase: Phase = .setup
    @State private var perCategoryCount: [FlashcardCategory: Int] = [:]
    @State private var quizDeck: [Flashcard] = []
    @State private var current: Int = 0
    @State private var isFlipped: Bool = false
    @State private var correctIds: Set<UUID> = []
    @State private var incorrectIds: Set<UUID> = []

    enum Phase { case setup, question, score }

    var body: some View {
        ZStack {
            AnimatedBackground()
            switch phase {
            case .setup:    setupView
            case .question: questionView
            case .score:    scoreView
            }
        }
    }

    // MARK: - Setup

    private var setupView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Quiz")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Choose categories and how many cards")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)

                VStack(spacing: 10) {
                    ForEach(FlashcardCategory.allCases) { cat in
                        categoryRow(cat)
                    }
                }
                .padding(.horizontal, 20)

                summaryAndStart
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 40)
            }
        }
    }

    private func categoryRow(_ cat: FlashcardCategory) -> some View {
        let available = store.cards.filter { $0.category == cat }.count
        let count = perCategoryCount[cat] ?? 0

        return HStack(spacing: 14) {
            Image(systemName: cat.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(cat.tint.opacity(count > 0 ? 0.85 : 0.35), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(cat.rawValue)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(available) available")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            // Stepper
            HStack(spacing: 8) {
                Button {
                    update(cat, by: -1, max: available)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .glassSurface(in: Circle(), interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(count == 0)
                .opacity(count == 0 ? 0.45 : 1)

                Text("\(count)")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(minWidth: 28)

                Button {
                    update(cat, by: 1, max: available)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .glassSurface(in: Circle(), tint: cat.tint.opacity(0.7), interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(count >= available)
                .opacity(count >= available ? 0.45 : 1)
            }
        }
        .padding(14)
        .glassSurface(cornerRadius: 22)
    }

    private var summaryAndStart: some View {
        let total = perCategoryCount.values.reduce(0, +)
        return VStack(spacing: 12) {
            HStack {
                Text("Total questions")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text("\(total)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(16)
            .glassSurface(cornerRadius: 22)

            Button(action: startQuiz) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Start quiz")
                }
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .glassSurface(
                    cornerRadius: 22,
                    tint: total > 0 ? Color(red: 0.40, green: 0.78, blue: 1.00).opacity(0.85) : .white.opacity(0.08),
                    interactive: true
                )
            }
            .buttonStyle(.plain)
            .disabled(total == 0)
            .opacity(total == 0 ? 0.55 : 1)
        }
    }

    // MARK: - Question

    private var questionView: some View {
        VStack(spacing: 0) {
            // Top: progress and exit
            HStack {
                Button {
                    phase = .setup
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .glassSurface(in: Circle(), interactive: true)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(current + 1) / \(quizDeck.count)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .glassSurface(in: Capsule())

                Spacer()

                Text("\(correctIds.count) ✓")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .glassSurface(in: Capsule(), tint: Color.green.opacity(0.55))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // Card
            if let card = quizDeck[safe: current] {
                FlashcardView(card: card, isFlipped: $isFlipped)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 10)
            }

            // Grade buttons appear only after flip
            if isFlipped {
                gradeButtons
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Text("Tap the card to reveal the answer")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.82), value: isFlipped)
    }

    private var gradeButtons: some View {
        HStack(spacing: 12) {
            Button(action: { grade(correct: false) }) {
                HStack(spacing: 8) {
                    Image(systemName: "xmark")
                    Text("Incorrect")
                }
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .glassSurface(
                    cornerRadius: 22,
                    tint: Color(red: 1.0, green: 0.35, blue: 0.45).opacity(0.7),
                    interactive: true
                )
            }
            .buttonStyle(.plain)

            Button(action: { grade(correct: true) }) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                    Text("Correct")
                }
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .glassSurface(
                    cornerRadius: 22,
                    tint: Color(red: 0.20, green: 0.85, blue: 0.55).opacity(0.7),
                    interactive: true
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Score

    private var scoreView: some View {
        let total = quizDeck.count
        let correct = correctIds.count
        let pct = total > 0 ? Int((Double(correct) / Double(total) * 100).rounded()) : 0

        return ScrollView {
            VStack(spacing: 22) {
                Text("Quiz complete")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.top, 24)

                // Big score ring
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.12), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: total > 0 ? CGFloat(correct) / CGFloat(total) : 0)
                        .stroke(
                            LinearGradient(
                                colors: [Color(red: 0.20, green: 0.85, blue: 0.55), Color(red: 0.40, green: 0.78, blue: 1.00)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text("\(pct)%")
                            .font(.system(size: 48, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(correct) of \(total)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .frame(width: 220, height: 220)

                // Per-category breakdown
                let breakdown = buildBreakdown()
                if !breakdown.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(breakdown, id: \.category) { row in
                            HStack(spacing: 12) {
                                Image(systemName: row.category.symbol)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(row.category.tint.opacity(0.85), in: Circle())
                                Text(row.category.rawValue)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(row.correct) / \(row.total)")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            .padding(12)
                            .glassSurface(cornerRadius: 18)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                // Actions
                HStack(spacing: 12) {
                    Button {
                        phase = .setup
                    } label: {
                        Text("New quiz")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .glassSurface(cornerRadius: 22, interactive: true)
                    }
                    .buttonStyle(.plain)

                    Button(action: retake) {
                        Text("Retake")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .glassSurface(
                                cornerRadius: 22,
                                tint: Color(red: 0.40, green: 0.78, blue: 1.00).opacity(0.85),
                                interactive: true
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
    }

    // MARK: - State actions

    private func update(_ cat: FlashcardCategory, by delta: Int, max maxVal: Int) {
        let current = perCategoryCount[cat] ?? 0
        let new = min(maxVal, max(0, current + delta))
        if new == 0 {
            perCategoryCount.removeValue(forKey: cat)
        } else {
            perCategoryCount[cat] = new
        }
    }

    private func startQuiz() {
        var deck: [Flashcard] = []
        for (cat, count) in perCategoryCount {
            let pool = store.cards.filter { $0.category == cat }.shuffled()
            deck.append(contentsOf: pool.prefix(count))
        }
        deck.shuffle()
        guard !deck.isEmpty else { return }
        quizDeck = deck
        current = 0
        isFlipped = false
        correctIds.removeAll()
        incorrectIds.removeAll()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            phase = .question
        }
    }

    private func grade(correct: Bool) {
        guard let card = quizDeck[safe: current] else { return }
        if correct { correctIds.insert(card.id) } else { incorrectIds.insert(card.id) }

        if current + 1 >= quizDeck.count {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                phase = .score
            }
        } else {
            isFlipped = false
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                current += 1
            }
        }
    }

    private func retake() {
        quizDeck.shuffle()
        current = 0
        isFlipped = false
        correctIds.removeAll()
        incorrectIds.removeAll()
        phase = .question
    }

    private struct CategoryRow {
        let category: FlashcardCategory
        let correct: Int
        let total: Int
    }

    private func buildBreakdown() -> [CategoryRow] {
        let byCategory = Dictionary(grouping: quizDeck, by: { $0.category })
        return byCategory.map { cat, cards in
            let correct = cards.filter { correctIds.contains($0.id) }.count
            return CategoryRow(category: cat, correct: correct, total: cards.count)
        }
        .sorted { $0.category.rawValue < $1.category.rawValue }
    }
}
