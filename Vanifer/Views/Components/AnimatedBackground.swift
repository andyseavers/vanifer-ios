//
//  AnimatedBackground.swift
//  Vanifer
//
//  A slow, gentle aurora the Liquid Glass surfaces sit on top of. This is what
//  makes the glass actually *look* like glass — Liquid Glass needs something
//  colorful behind it to refract.
//

import SwiftUI

struct AnimatedBackground: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        ZStack {
            // Base
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.05, blue: 0.16),
                    Color(red: 0.10, green: 0.04, blue: 0.22),
                    Color(red: 0.03, green: 0.06, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Floating color blobs
            Circle()
                .fill(Color(red: 1.00, green: 0.42, blue: 0.88).opacity(0.55))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: -120 + phase * 30, y: -260 + phase * 20)

            Circle()
                .fill(Color(red: 0.40, green: 0.78, blue: 1.00).opacity(0.55))
                .frame(width: 380, height: 380)
                .blur(radius: 100)
                .offset(x: 140 - phase * 25, y: 280 - phase * 15)

            Circle()
                .fill(Color(red: 1.00, green: 0.55, blue: 0.20).opacity(0.35))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: 80 + phase * 20, y: 60 + phase * 10)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                phase = 1
            }
        }
    }
}

#Preview {
    AnimatedBackground()
}
