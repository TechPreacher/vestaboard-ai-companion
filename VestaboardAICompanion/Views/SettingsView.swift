import SwiftUI

struct SettingsView: View {
    @Environment(AppContainer.self) private var container
    @State private var statusMessage: String?
    @State private var localURLDraft: String = ""
    @State private var localURLError: String?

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
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Local Base URL (http://192.168.x.x:7000)",
                                  text: $localURLDraft)
                        if let error = localURLError {
                            Text(error)
                                .foregroundStyle(.red)
                                .font(.caption)
                        }
                    }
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
                    if container.settings.backend == .local && !localURLDraft.trimmingCharacters(in: .whitespaces).isEmpty {
                        if let url = validateLocalURL() {
                            container.settings.localBaseURL = url
                        } else {
                            statusMessage = "Local URL is invalid: \(localURLError ?? "")"
                            return
                        }
                    } else if localURLDraft.trimmingCharacters(in: .whitespaces).isEmpty {
                        container.settings.localBaseURL = nil
                    }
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
        .onAppear {
            localURLDraft = container.settings.localBaseURL?.absoluteString ?? ""
        }
    }

    private func validateLocalURL() -> URL? {
        let trimmed = localURLDraft.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") else {
            localURLError = "URL must start with http:// or https://"
            return nil
        }
        guard let url = URL(string: trimmed),
              url.host != nil,
              url.scheme == "http" || url.scheme == "https" else {
            localURLError = "URL must start with http:// or https://"
            return nil
        }
        localURLError = nil
        return url
    }
}
