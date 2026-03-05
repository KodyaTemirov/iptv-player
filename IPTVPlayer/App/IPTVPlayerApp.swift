import SwiftUI

@main
struct IPTVPlayerApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .toolbar) {
                Button("Воспроизведение/Пауза") {
                    appState.playerViewModel.togglePlayPause()
                }
                .keyboardShortcut(.space, modifiers: [])

                Divider()

                Button("Поиск") {
                    NotificationCenter.default.post(name: .focusSearch, object: nil)
                }
                .keyboardShortcut("f", modifiers: .command)

                Button("Загрузить плейлист") {
                    NotificationCenter.default.post(name: .showPlaylistSheet, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            CommandGroup(after: .sidebar) {
                Button("Следующий канал") {
                    NotificationCenter.default.post(name: .nextChannel, object: nil)
                }
                .keyboardShortcut(.downArrow, modifiers: [])

                Button("Предыдущий канал") {
                    NotificationCenter.default.post(name: .previousChannel, object: nil)
                }
                .keyboardShortcut(.upArrow, modifiers: [])
            }
        }
    }
}

extension Notification.Name {
    static let focusSearch = Notification.Name("focusSearch")
    static let doFocusSearch = Notification.Name("doFocusSearch")
    static let showPlaylistSheet = Notification.Name("showPlaylistSheet")
    static let nextChannel = Notification.Name("nextChannel")
    static let previousChannel = Notification.Name("previousChannel")
}
