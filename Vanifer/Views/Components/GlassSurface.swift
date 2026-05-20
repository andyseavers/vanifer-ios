//
//  GlassSurface.swift
//  Vanifer
//
//  A thin wrapper around the iOS 26 `.glassEffect()` modifier with a graceful
//  fallback for older runtimes. Use anywhere we want a Liquid Glass panel,
//  card, or chip.
//

import SwiftUI

struct GlassSurface<S: Shape>: ViewModifier {
    var shape: S
    var tint: Color?
    var interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            // Use Liquid Glass on iOS 26+
            content.glassEffect(.regular.tint(tint ?? .clear).interactive(interactive), in: shape)
        } else {
            // Fallback: classic .ultraThinMaterial with a soft border
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.45), Color.white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
        }
    }
}

extension View {
    /// Apply a Liquid Glass surface to the view.
    func glassSurface<S: Shape>(
        in shape: S,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(GlassSurface(shape: shape, tint: tint, interactive: interactive))
    }

    /// Quick rounded-rectangle glass surface — covers the 90% case.
    func glassSurface(cornerRadius: CGFloat = 24, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(GlassSurface(shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), tint: tint, interactive: interactive))
    }
}
