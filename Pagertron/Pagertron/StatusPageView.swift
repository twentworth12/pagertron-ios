//
//  StatusPageView.swift
//  Pagertron
//

import SwiftUI

struct StatusPageView: View {
    @Environment(\.dismiss) private var dismiss

    private let rows: [(name: String, detail: String)] = [
        ("Pagers", "They are the incident."),
        ("On-call", "Someone is already awake."),
        ("Deploys", "Rolled forward, with enthusiasm."),
        ("Coffee", "The only mitigation still online."),
        ("Status page", "This page is paging you about itself.")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("All systems pagered")
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("The status page has joined the on-call rotation.")
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(CRT.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(rows, id: \.name) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(row.name)
                                    .font(.system(size: 18, weight: .bold, design: .serif))
                                    .foregroundColor(CRT.text)
                                Spacer()
                                Text("Pagered")
                                    .font(.system(size: 14, weight: .bold, design: .serif))
                                    .foregroundColor(CRT.orange)
                            }
                            Text(row.detail)
                                .font(.system(size: 14, weight: .medium, design: .serif))
                                .foregroundColor(CRT.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(CRT.card)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CRT.orange.opacity(0.7), lineWidth: 1))
                        )
                    }
                }
                .padding(20)
            }
            .background(CRT.background)
            .navigationTitle("Status")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(CRT.orange)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
