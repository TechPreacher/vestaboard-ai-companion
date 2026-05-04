import SwiftUI

@main
struct VestaboardAICompanionApp: App {
    var body: some Scene {
        MenuBarExtra("Vestaboard AI", systemImage: "rectangle.split.3x3") {
            Text("Vestaboard AI Companion")
                .padding()
        }
        .menuBarExtraStyle(.window)
    }
}
