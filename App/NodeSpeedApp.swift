import SwiftUI

enum ThemeMode: String, CaseIterable {
    case system, light, dark
    var label: String {
        switch self {
        case .system: return L10n.t(.followSystem)
        case .light: return L10n.t(.light)
        case .dark: return L10n.t(.dark)
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@main struct NodeSpeedApp: App {
    @StateObject private var store = SpeedStore()
    @StateObject private var lang = LanguageManager.shared
    @AppStorage("themeMode") private var themeMode: ThemeMode = .system
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(lang)
                .preferredColorScheme(themeMode.colorScheme)
        }
    }
}
