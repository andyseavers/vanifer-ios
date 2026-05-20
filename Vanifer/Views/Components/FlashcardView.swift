//
//  FlashcardView.swift
//  Vanifer
//
//  The flippable flashcard surface. English on the front, Spanish on the back.
//  Tap to flip; the parent view binds `isFlipped`. Animation uses a true 3D
//  rotation around the Y axis with mid-flip face swap so text never appears
//  mirrored.
//

import SwiftUI

struct FlashcardView: View {
    let card: Flashcard
    @Binding var isFlipped: Bool

    var body: some View {
        ZStack {
            face(text: card.english, subtitle: "English", icon: card.category.symbol)
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

            face(text: card.spanish, subtitle: "Español", icon: card.category.symbol, isBack: true, notes: card.notes)
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                isFlipped.toggle()
            }
        }
    }

    @ViewBuilder
    private func face(text: String, subtitle: String, icon: String, isBack: Bool = false, notes: String = "") -> some View {
        VStack(spacing: 18) {
            HStack {
                Label(card.category.rawValue, systemImage: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glassSurface(in: Capsule(), tint: card.category.tint.opacity(0.55))
                Spacer()
                Text(subtitle.uppercased())
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.55))
            }

            Spacer()

            Text(text)
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 8)

            if isBack && !notes.isEmpty {
                Text(notes)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "hand.tap.fill")
                Text(isBack ? "Tap to flip back" : "Tap to reveal")
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white.opacity(0.6))
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassSurface(
            in: RoundedRectangle(cornerRadius: 36, style: .continuous),
            tint: isBack ? card.category.tint.opacity(0.35) : .white.opacity(0.12)
        )
        .shadow(color: card.category.tint.opacity(0.35), radius: 30, x: 0, y: 20)
    }
}
