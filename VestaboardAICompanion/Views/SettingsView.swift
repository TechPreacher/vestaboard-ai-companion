import SwiftUI

struct SettingsView: View {
    @Environment(AppContainer.self) private var container
    @State private var statusMessage: String?

    var body: some View {
        @Bindable var container = container
        Form {
            Section("Vestaboard API") {
                Picker("Backend", selection: $container.settings.backend) {
                    Text("Cloud").tag(APIBackend.cloud)
                    Text("Local").tag(APIBackend.local)
                }
                .pickerStyle(.segmented)

                if container.settings.backend == .cloud {
                    SecureField("Read/Write Key",
                                text: Binding(
                                    get: { container.settings.cloudReadWriteKey ?? "" },
                                    set: { container.settings.cloudReadWriteKey = $0 }))
                } else {
                    TextField("Local Base URL (http://192.168.x.x:7000)",
                              text: Binding(
                                get: { container.settings.localBaseURL?.absoluteString ?? "" },
                                set: { container.settings.localBaseURL = URL(string: $0) }))
                    SecureField("Local API Key",
                                text: Binding(
                                    get: { container.settings.localAPIKey ?? "" },
                                    set: { container.settings.localAPIKey = $0 }))
                }
            }

            Section("OpenAI") {
                SecureField("API Key",
                            text: Binding(
                                get: { container.settings.openAIAPIKey ?? "" },
                                set: { container.settings.openAIAPIKey = $0 }))

                Picker("Model", selection: $container.settings.openAIModel) {
                    ForEach(container.modelCatalog.ids, id: \.self) { id in
                        Text(id).tag(id)
                    }
                }

                Button("Refresh model list") {
                    Task {
                        if let client = container.makeOpenAIClient() {
                            await container.modelCatalog.refresh(client: client)
                        }
                    }
                }
            }

            Section("Defaults") {
                TextField("Default prompt", text: $container.settings.defaultPrompt, axis: .vertical)
                    .lineLimit(2...6)
            }

            if let m = statusMessage {
                Text(m).foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Save") {
                    do {
                        try container.saveSettings()
                        statusMessage = "Saved."
                    } catch {
                        statusMessage = "Save failed: \(error)"
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 480, minHeight: 480)
    }
}
