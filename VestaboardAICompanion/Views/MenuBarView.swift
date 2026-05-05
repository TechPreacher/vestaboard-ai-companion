import SwiftUI

struct MenuBarView: View {
    @Environment(AppContainer.self) private var container
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading) {
            Button("Open Vestaboard AI Companion") {
                openWindow(id: "main")
            }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }
        }
        .padding(8)
        .frame(width: 240)
    }
}
