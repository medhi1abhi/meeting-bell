//
//  MeetingBellApp.swift
//  MeetingBell
//
//  Created by Claw-bot on 15/03/26.
//

import SwiftUI

@main
struct MeetingBellApp: App {
    var body: some Scene {
        WindowGroup {
            SettingsView()
        }
    }
}

struct SettingsView: View {
    var body: some View {
        Text("Settings Screen Placeholder")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
    }
}

