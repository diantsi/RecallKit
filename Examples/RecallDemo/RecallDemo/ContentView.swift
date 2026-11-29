//
//  ContentView.swift
//  RecallDemo
//
//  Created by Діана Цісарук on 28.11.2026.
//

import RecallKit
import SwiftUI

struct ContentView: View {
    @State private var viewModel = ContentViewModel()

    var body: some View {
        VStack(spacing: 20) {
            if let card = viewModel.card {
                Text(card.id).font(.largeTitle)
                Text(viewModel.words[card.id] ?? "").foregroundStyle(.secondary)
                HStack {
                    Button("Forgot") { rate(.failure) }
                    Button("Good") { rate(.good) }
                    Button("Easy") { rate(.perfect) }
                }
            } else {
                Text("All done for today")
            }
            Text(viewModel.message).font(.footnote)
            statistics
        }
        .padding()
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var statistics: some View {
        if let progress = viewModel.progress {
            VStack(alignment: .leading, spacing: 8) {
                Text("New \(progress.newCount) · Learning \(progress.learningCount) · Due now \(progress.dueCount)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                HStack {
                    ForEach(viewModel.forecast, id: \.date) { day in
                        VStack {
                            Text("\(day.dueCount)").bold()
                            Text(day.date, format: .dateTime.weekday(.narrow))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.top)
        }
    }

    private func rate(_ score: EaseScore) {
        Task { await viewModel.rate(score) }
    }
}

#Preview {
    ContentView()
}
