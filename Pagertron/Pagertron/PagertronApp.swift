//
//  PagertronApp.swift
//  Pagertron
//
//  Created by Tom Wentworth on 7/1/25.
//

import SwiftUI

@main
struct PagertronApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear { GameCenterClient.start() }
        }
    }
}
