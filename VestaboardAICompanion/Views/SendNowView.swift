import SwiftUI

struct SendNowView: View {
    @Environment(AppContainer.self) private var container
    @State private var prompt: String = ""
    @State private var preview: String = ""
    @State private var sending = false
    @State private var status: String?

    var body: some View {
        @Bindable var container = container
        VStack(alignment: .leading, spacing: 12) {
            Text("Generate & Send").font(.title2).bold()

            TextField("Prompt", text: $prompt, axis: .vertical)
                .lineLimit(3...8)
                .textFieldStyle(.roundedBorder)
                .onAppear { if prompt.isEmpty { prompt = container.settings.defaultPrompt } }

            HStack {
                Button(sending ? "Sending..." : "Generate & Send") {
                    Task { await runOnce() }
                }
                .disabled(sending || prompt.isEmpty)

                Spacer()
            }

            if !preview.isEmpty {
                GroupBox("Last message") {
                    Text(preview).font(.system(.body, design: .monospaced))
                }
            }

            if let s = status { Text(s).foregroundStyle(.secondary) }
        }
        .padding()
        .frame(minWidth: 480, minHeight: 360)
    }

    private func runOnce() async {
        sending = true
        defer { sending = false }
        do {
            let sent = try await container.runPipeline(prompt: prompt)
            preview = sent
            status = "Sent."
        } catch {
            status = "Failed: \(error.localizedDescription)"
        }
    }
}
