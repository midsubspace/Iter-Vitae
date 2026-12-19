import SwiftUI
import SwiftData

@main
struct IterVitaeApp: App {
    @AppStorage("appearance") private var appearance = "System"
    private let container: ModelContainer?
    private let storageError: String?

    init() {
        do {
            let config = ModelConfiguration("IterVitae", cloudKitDatabase: .none)
            container = try ModelContainer(for: Tracker.self, configurations: config)
            storageError = nil
        } catch {
            // Never silently replace the user's database with an empty store.
            container = nil
            storageError = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    RootView().modelContainer(container)
                } else {
                    ContentUnavailableView("Could not open your data", systemImage: "externaldrive.badge.exclamationmark", description: Text("Your existing data has not been intentionally deleted. Restart the app and try again. " + (storageError ?? "")))
                }
            }
            .preferredColorScheme(appearance == "Light" ? .light : appearance == "Dark" ? .dark : nil)
            .tint(Palette.color("Lagoon"))
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Dashboard", systemImage: "square.grid.2x2") }
            NavigationStack { HistoryView() }
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            NavigationStack { StatisticsView() }
                .tabItem { Label("Statistics", systemImage: "chart.bar.xaxis") }
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
