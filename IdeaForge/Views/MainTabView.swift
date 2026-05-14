import SwiftUI

struct MainTabView: View {
    @State private var appState = AppState()
    @Environment(ThemeManager.self) private var themeManager

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            IdeaListView()
                .tabItem { Label("Ideas", systemImage: "list.bullet") }
                .tag(0)

            CaptureView()
                .tabItem { Label("Capture", systemImage: "plus.circle.fill") }
                .tag(1)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
                .tag(2)
        }
        .id(themeManager.activeTheme)
        .tint(Theme.jade)
        .environment(appState)
    }
}
