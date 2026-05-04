//
//  ContentView.swift
//  MailFilterWithOllama
//
//  Created by Thanasis Georgiou on 2026-04-16.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RulesAndFoldersView()
                .tabItem {
                    Label("Rules & Folders", systemImage: "list.bullet")
                }

            ActionLogView()
                .tabItem {
                    Label("Action Log", systemImage: "clock")
                }
        }
        .frame(minWidth: 600, minHeight: 500)
    }
}

#Preview {
    ContentView()
}
