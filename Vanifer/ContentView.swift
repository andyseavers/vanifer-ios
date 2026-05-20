//
//  ContentView.swift
//  Vanifer
//
//  The root TabView. On iOS 26 the tab bar automatically renders as Liquid
//  Glass; on earlier OSes it falls back to the standard translucent bar.
//

import SwiftUI

struct ContentView: View {
    @State private var selection: MainTab = .study

    enum MainTab: Hashable { case study, add, quiz }

    var body: some View {
        TabView(selection: $selection) {
            Tab("Study", systemImage: "rectangle.on.rectangle.angled", value: MainTab.study) {
                StudyView()
            }
            Tab("Add", systemImage: "plus.rectangle.on.rectangle", value: MainTab.add) {
                AddCardView()
            }
            Tab("Quiz", systemImage: "questionmark.bubble.fill", value: MainTab.quiz) {
                QuizView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(FlashcardStore())
}
