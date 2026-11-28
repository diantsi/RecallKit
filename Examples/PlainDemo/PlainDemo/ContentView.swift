//
//  ContentView.swift
//  PlainDemo
//
//  Created by Діана Цісарук on 28.11.2026.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = ContentViewModel()

    var body: some View {
        VStack(spacing: 20) {
            if let card = viewModel.card {
                Text(card.id).font(.largeTitle)
                Text(viewModel.words[card.id] ?? "").foregroundStyle(.secondary)

                HStack {
                    Button("Forgot") { viewModel.rate(1) }
                    Button("Good") { viewModel.rate(4) }
                    Button("Easy") { viewModel.rate(5) }
                }
            } else {
                Text("All done for today")
            }
            Text(viewModel.message).font(.footnote)
        }
        .onAppear { viewModel.load() }
    }
}

#Preview {
    ContentView()
}
