import SwiftUI

struct RootView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case send = "Send"
        case schedules = "Schedules"
        case settings = "Settings"
        var id: String { rawValue }
    }
    @State private var selection: Tab = .send

    var body: some View {
        NavigationSplitView {
            List(Tab.allCases, selection: $selection) { tab in
                Text(tab.rawValue).tag(tab)
            }
            .navigationSplitViewColumnWidth(160)
        } detail: {
            switch selection {
            case .send: SendNowView()
            case .schedules: ScheduleListView()
            case .settings: SettingsView()
            }
        }
        .frame(minWidth: 720, minHeight: 480)
    }
}
