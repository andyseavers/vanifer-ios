//
//  AddCardView.swift
//  Vanifer
//
//  Form for adding a new flashcard. Also shows a scrolling list of existing
//  cards so users can verify their deck and swipe-delete.
//

import SwiftUI

struct AddCardView: View {
    @Environment(FlashcardStore.self) private var store

    @State private var english: String = ""
    @State private var spanish: String = ""
    @State private var notes: String = ""
    @State private var category: FlashcardCategory = .vocabulary
    @State private var showSaved: Bool = false
    @FocusState private var focusedField: Field?

    enum Field { case english, spanish, notes }

    var body: some View {
        ZStack {
            AnimatedBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    // The form panel
                    VStack(alignment: .leading, spacing: 16) {
                        labeledField(label: "English",  text: $english, placeholder: "House", field: .english)
                        labeledField(label: "Spanish",  text: $spanish, placeholder: "Casa",  field: .spanish)
                        labeledField(label: "Notes (optional)", text: $notes, placeholder: "feminine — la casa", field: .notes)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(FlashcardCategory.allCases) { cat in
                                        CategoryChip(category: cat, isSelected: category == cat) {
                                            category = cat
                                        }
                                    }
                                }
                            }
                        }

                        Button(action: save) {
                            HStack(spacing: 8) {
                                Image(systemName: showSaved ? "checkmark.circle.fill" : "plus.circle.fill")
                                Text(showSaved ? "Added!" : "Add card")
                            }
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .glassSurface(
                                cornerRadius: 22,
                                tint: canSave ? category.tint.opacity(0.85) : .white.opacity(0.08),
                                interactive: true
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSave)
                        .opacity(canSave ? 1 : 0.55)
                    }
                    .padding(20)
                    .glassSurface(cornerRadius: 28)
                    .padding(.horizontal, 20)

                    // Existing deck
                    HStack {
                        Text("Your Deck")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(store.cards.count) cards")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)

                    LazyVStack(spacing: 10) {
                        ForEach(store.cards) { card in
                            cardRow(card)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Add Card")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Build your personal deck")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func labeledField(label: String, text: Binding<String>, placeholder: String, field: Field) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(.white.opacity(0.35)))
                .focused($focusedField, equals: field)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(.white)
                .tint(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .glassSurface(cornerRadius: 16, tint: .white.opacity(0.04))
        }
    }

    private func cardRow(_ card: Flashcard) -> some View {
        HStack(spacing: 12) {
            Image(systemName: card.category.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(card.category.tint.opacity(0.7), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(card.english)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text(card.spanish)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Spacer()

            Button {
                store.delete(card)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(8)
                    .glassSurface(in: Circle(), interactive: true)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .glassSurface(cornerRadius: 20)
    }

    private var canSave: Bool {
        !english.trimmingCharacters(in: .whitespaces).isEmpty &&
        !spanish.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func save() {
        guard canSave else { return }
        let card = Flashcard(
            english: english.trimmingCharacters(in: .whitespaces),
            spanish: spanish.trimmingCharacters(in: .whitespaces),
            category: category,
            notes: notes.trimmingCharacters(in: .whitespaces)
        )
        store.add(card)

        // Reset
        english = ""
        spanish = ""
        notes = ""
        focusedField = .english

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            showSaved = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation { showSaved = false }
        }
    }
}
