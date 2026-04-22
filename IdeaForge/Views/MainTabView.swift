import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            IdeaListView()
                .tabItem { Label("Ideas", systemImage: "list.bullet") }

            CaptureView()
                .tabItem { Label("Capture", systemImage: "plus.circle.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
        .tint(Theme.jade)
    }
}
