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
        guard let openAI = container.makeOpenAIClient() else {
            status = "Set OpenAI API key in Settings."
            return
        }
        guard let board = container.makeVestaboardClient() else {
            status = "Set Vestaboard credentials in Settings."
            return
        }
        sending = true
        defer { sending = false }
        do {
            let out = try await MessageGenerator.generate(
                client: openAI,
                model: container.settings.openAIModel,
                userPrompt: prompt
            )
            let doc = try VBMLBuilder.build(text: out.text, hints: out.hints)
            try await board.send(doc)
            preview = out.text
            status = "Sent."
        } catch {
            status = "Failed: \(error.localizedDescription)"
        }
    }
}
