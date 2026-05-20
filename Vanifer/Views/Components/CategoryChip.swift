//
//  CategoryChip.swift
//  Vanifer
//
//  Pill-shaped filter chip rendered in Liquid Glass. Used by Study and Quiz.
//

import SwiftUI

struct CategoryChip: View {
    let category: FlashcardCategory
    let isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: category.symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(category.rawValue)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .white.opacity(0.85))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .glassSurface(
                in: Capsule(),
                tint: isSelected ? category.tint.opacity(0.85) : nil,
                interactive: true
            )
        }
        .buttonStyle(.plain)
    }
}

struct AllChip: View {
    let isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("All")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .white.opacity(0.85))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .glassSurface(
                in: Capsule(),
                tint: isSelected ? .white.opacity(0.25) : nil,
                interactive: true
            )
        }
        .buttonStyle(.plain)
    }
}
