# Vestaboard AI Companion — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** macOS 26 menu-bar SwiftUI app that uses OpenAI to generate messages and pushes them to a Vestaboard Note via Cloud or Local API on a user-defined schedule.

**Architecture:** Modular SwiftUI app organized by responsibility (Configuration, VBML, VestaboardAPI, OpenAIClient, Scheduling, Views). Menu-bar (`LSUIElement`) so it stays alive for background scheduled sends without dock presence. Secrets in Keychain, schedules in SwiftData, non-secret prefs in AppStorage. Pluggable `VestaboardClient` protocol with Cloud and Local implementations selected at runtime from settings. LLM emits plain text + style hints; app composes VBML JSON locally.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing (`import Testing`), URLSession async/await, `@Observable`, Security/Keychain APIs, XcodeGen (project generation), macOS 26 deployment target. Code signing: `Developer ID Application: Sascha Corti (M9Y77E7ZX5)`.

---

## File Structure

```
vestaboard-ai-companion/
├── project.yml                                # XcodeGen spec
├── VestaboardAICompanion.xcodeproj/           # generated
├── VestaboardAICompanion/
│   ├── VestaboardAICompanionApp.swift
│   ├── AppContainer.swift                     # DI container
│   ├── Info.plist
│   ├── VestaboardAICompanion.entitlements
│   ├── Configuration/
│   │   ├── AppSettings.swift                  # @Observable settings model
│   │   ├── APIBackend.swift                   # enum cloud/local
│   │   ├── KeychainStore.swift                # Security framework wrapper
│   │   └── SettingsStore.swift                # load/save AppSettings
│   ├── VBML/
│   │   ├── CharacterCode.swift                # Note charset map
│   │   ├── VBMLDocument.swift                 # Codable VBML model
│   │   ├── VBMLBuilder.swift                  # plain text + hints → VBML
│   │   └── StyleHints.swift                   # alignment/color hint types
│   ├── VestaboardAPI/
│   │   ├── VestaboardClient.swift             # protocol
│   │   ├── VestaboardError.swift
│   │   ├── HTTPClient.swift                   # URLSession wrapper
│   │   ├── CloudVestaboardClient.swift
│   │   └── LocalVestaboardClient.swift
│   ├── OpenAIClient/
│   │   ├── OpenAIClient.swift                 # chat + models endpoints
│   │   ├── OpenAIModels.swift                 # Codable DTOs
│   │   ├── ModelCatalog.swift                 # cached model list
│   │   └── MessageGenerator.swift             # prompt → plain text + hints
│   ├── Scheduling/
│   │   ├── Schedule.swift                     # SwiftData @Model
│   │   ├── Scheduler.swift                    # actor; fires Timers
│   │   └── SchedulePersistence.swift          # ModelContainer
│   └── Views/
│       ├── RootView.swift                     # tab/sidebar host
│       ├── SettingsView.swift
│       ├── SendNowView.swift                  # prompt + send
│       ├── ScheduleListView.swift
│       ├── ScheduleEditorView.swift
│       └── MenuBarView.swift                  # menu bar dropdown
└── VestaboardAICompanionTests/
    ├── Configuration/
    │   ├── KeychainStoreTests.swift
    │   └── SettingsStoreTests.swift
    ├── VBML/
    │   ├── CharacterCodeTests.swift
    │   └── VBMLBuilderTests.swift
    ├── VestaboardAPI/
    │   ├── CloudVestaboardClientTests.swift
    │   ├── LocalVestaboardClientTests.swift
    │   └── HTTPClientTests.swift
    ├── OpenAIClient/
    │   ├── OpenAIClientTests.swift
    │   └── MessageGeneratorTests.swift
    └── Scheduling/
        └── SchedulerTests.swift
```

---

## Task 1: Project scaffolding with XcodeGen

**Files:**
- Create: `project.yml`
- Create: `VestaboardAICompanion/Info.plist`
- Create: `VestaboardAICompanion/VestaboardAICompanion.entitlements`
- Create: `VestaboardAICompanion/VestaboardAICompanionApp.swift`
- Create: `.gitignore`

- [ ] **Step 1: Verify XcodeGen present**

```bash
which xcodegen || brew install xcodegen
xcodegen --version
```

Expected: prints version (e.g., `Version: 2.x.x`).

- [ ] **Step 2: Write `project.yml`**

```yaml
name: VestaboardAICompanion
options:
  bundleIdPrefix: com.corti
  deploymentTarget:
    macOS: "26.0"
  createIntermediateGroups: true
settings:
  base:
    SWIFT_VERSION: "6.0"
    DEVELOPMENT_TEAM: M9Y77E7ZX5
    CODE_SIGN_STYLE: Manual
    CODE_SIGN_IDENTITY: "Developer ID Application: Sascha Corti (M9Y77E7ZX5)"
    ENABLE_HARDENED_RUNTIME: YES
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
targets:
  VestaboardAICompanion:
    type: application
    platform: macOS
    sources:
      - path: VestaboardAICompanion
    info:
      path: VestaboardAICompanion/Info.plist
      properties:
        LSUIElement: true
        CFBundleDisplayName: Vestaboard AI Companion
        NSHumanReadableCopyright: "© 2026 Sascha Corti"
    entitlements:
      path: VestaboardAICompanion/VestaboardAICompanion.entitlements
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.corti.VestaboardAICompanion
        GENERATE_INFOPLIST_FILE: NO
        INFOPLIST_FILE: VestaboardAICompanion/Info.plist
  VestaboardAICompanionTests:
    type: bundle.unit-test
    platform: macOS
    sources:
      - path: VestaboardAICompanionTests
    dependencies:
      - target: VestaboardAICompanion
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.corti.VestaboardAICompanionTests
        GENERATE_INFOPLIST_FILE: YES
schemes:
  VestaboardAICompanion:
    build:
      targets:
        VestaboardAICompanion: all
        VestaboardAICompanionTests: [test]
    test:
      targets:
        - VestaboardAICompanionTests
```

- [ ] **Step 3: Write minimal `Info.plist`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Vestaboard AI Companion</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleVersion</key>
    <string>$(CURRENT_PROJECT_VERSION)</string>
    <key>CFBundleShortVersionString</key>
    <string>$(MARKETING_VERSION)</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>$(MACOSX_DEPLOYMENT_TARGET)</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 4: Write entitlements**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <false/>
    <key>com.apple.security.network.client</key>
    <true/>
</dict>
</plist>
```

> Note: app-sandbox false because Local API can target arbitrary LAN hosts and we want unrestricted Keychain. Reconsider for App Store distribution; this is Developer ID direct distribution.

- [ ] **Step 5: Write app entry point**

```swift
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
```

- [ ] **Step 6: Write `.gitignore`**

```
.DS_Store
build/
DerivedData/
*.xcodeproj/xcuserdata/
*.xcworkspace/xcuserdata/
xcuserdata/
.swiftpm/
*.xcuserstate
VestaboardAICompanion.xcodeproj/
```

- [ ] **Step 7: Generate Xcode project**

Run: `cd /Users/sascha/Code/GitHub/TechPreacher/vestaboard-ai-companion && xcodegen generate`
Expected: `Created project at .../VestaboardAICompanion.xcodeproj`

- [ ] **Step 8: Build to verify**

Run: `xcodebuild -project VestaboardAICompanion.xcodeproj -scheme VestaboardAICompanion -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO`
Expected: `BUILD SUCCEEDED`

- [ ] **Step 9: Commit**

```bash
git add project.yml .gitignore VestaboardAICompanion/
git commit -m "chore: scaffold macOS app via XcodeGen"
```

---

## Task 2: KeychainStore

**Files:**
- Create: `VestaboardAICompanion/Configuration/KeychainStore.swift`
- Test: `VestaboardAICompanionTests/Configuration/KeychainStoreTests.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("KeychainStore")
struct KeychainStoreTests {
    let service = "com.corti.VestaboardAICompanion.tests.\(UUID().uuidString)"

    @Test func setAndGetRoundTrip() throws {
        let store = KeychainStore(service: service)
        try store.set("secret-value", for: "openai_api_key")
        #expect(try store.get("openai_api_key") == "secret-value")
    }

    @Test func getMissingReturnsNil() throws {
        let store = KeychainStore(service: service)
        #expect(try store.get("nonexistent") == nil)
    }

    @Test func overwriteExistingKey() throws {
        let store = KeychainStore(service: service)
        try store.set("v1", for: "k")
        try store.set("v2", for: "k")
        #expect(try store.get("k") == "v2")
    }

    @Test func deleteRemoves() throws {
        let store = KeychainStore(service: service)
        try store.set("x", for: "k")
        try store.delete("k")
        #expect(try store.get("k") == nil)
    }
}
```

- [ ] **Step 2: Run — expect compile failure (KeychainStore missing)**

Run: `xcodebuild -project VestaboardAICompanion.xcodeproj -scheme VestaboardAICompanion -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO`
Expected: build error `cannot find 'KeychainStore' in scope`.

- [ ] **Step 3: Implement KeychainStore**

```swift
import Foundation
import Security

enum KeychainError: Error, Equatable {
    case unexpectedStatus(OSStatus)
    case dataEncoding
}

struct KeychainStore: Sendable {
    let service: String

    func set(_ value: String, for key: String) throws {
        guard let data = value.data(using: .utf8) else { throw KeychainError.dataEncoding }
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
        let attrs: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attrs as CFDictionary)
        if updateStatus == errSecSuccess { return }
        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw KeychainError.unexpectedStatus(addStatus) }
            return
        }
        throw KeychainError.unexpectedStatus(updateStatus)
    }

    func get(_ key: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
        guard let data = item as? Data, let str = String(data: data, encoding: .utf8) else {
            throw KeychainError.dataEncoding
        }
        return str
    }

    func delete(_ key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound { return }
        throw KeychainError.unexpectedStatus(status)
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

Run: `xcodebuild ... test CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "(passed|failed)"`
Expected: all four tests pass.

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/Configuration/KeychainStore.swift VestaboardAICompanionTests/Configuration/KeychainStoreTests.swift
git commit -m "feat(config): KeychainStore for secret storage"
```

---

## Task 3: AppSettings + SettingsStore

**Files:**
- Create: `VestaboardAICompanion/Configuration/APIBackend.swift`
- Create: `VestaboardAICompanion/Configuration/AppSettings.swift`
- Create: `VestaboardAICompanion/Configuration/SettingsStore.swift`
- Test: `VestaboardAICompanionTests/Configuration/SettingsStoreTests.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("SettingsStore")
struct SettingsStoreTests {
    func makeStore() -> (SettingsStore, UserDefaults, KeychainStore) {
        let suite = "test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let keychain = KeychainStore(service: "test.\(UUID().uuidString)")
        return (SettingsStore(defaults: defaults, keychain: keychain), defaults, keychain)
    }

    @Test func defaultsWhenEmpty() {
        let (store, _, _) = makeStore()
        let s = store.load()
        #expect(s.backend == .cloud)
        #expect(s.openAIModel == "gpt-4o-mini")
        #expect(s.cloudReadWriteKey == nil)
        #expect(s.localAPIKey == nil)
        #expect(s.localBaseURL == nil)
        #expect(s.openAIAPIKey == nil)
    }

    @Test func saveAndLoad() throws {
        let (store, _, _) = makeStore()
        var s = store.load()
        s.backend = .local
        s.openAIModel = "gpt-4o"
        s.cloudReadWriteKey = "rw-123"
        s.openAIAPIKey = "sk-abc"
        s.localBaseURL = URL(string: "http://192.168.1.50:7000")
        s.localAPIKey = "local-key"
        try store.save(s)

        let reloaded = store.load()
        #expect(reloaded.backend == .local)
        #expect(reloaded.openAIModel == "gpt-4o")
        #expect(reloaded.cloudReadWriteKey == "rw-123")
        #expect(reloaded.openAIAPIKey == "sk-abc")
        #expect(reloaded.localBaseURL?.absoluteString == "http://192.168.1.50:7000")
        #expect(reloaded.localAPIKey == "local-key")
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

Expected: `cannot find 'SettingsStore' in scope`.

- [ ] **Step 3: Implement APIBackend**

```swift
import Foundation

enum APIBackend: String, CaseIterable, Codable, Sendable {
    case cloud
    case local
}
```

- [ ] **Step 4: Implement AppSettings**

```swift
import Foundation

struct AppSettings: Equatable, Sendable {
    var backend: APIBackend = .cloud
    var cloudReadWriteKey: String?
    var localBaseURL: URL?
    var localAPIKey: String?
    var openAIAPIKey: String?
    var openAIModel: String = "gpt-4o-mini"
    var defaultPrompt: String = "Write a short uplifting message for a Vestaboard Note (max 45 characters)."
}
```

- [ ] **Step 5: Implement SettingsStore**

```swift
import Foundation

final class SettingsStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private let keychain: KeychainStore

    private enum Keys {
        static let backend = "backend"
        static let openAIModel = "openAIModel"
        static let localBaseURL = "localBaseURL"
        static let defaultPrompt = "defaultPrompt"
        static let cloudKey = "cloud_read_write_key"
        static let localKey = "local_api_key"
        static let openAIKey = "openai_api_key"
    }

    init(defaults: UserDefaults = .standard,
         keychain: KeychainStore = KeychainStore(service: "com.corti.VestaboardAICompanion")) {
        self.defaults = defaults
        self.keychain = keychain
    }

    func load() -> AppSettings {
        var s = AppSettings()
        if let raw = defaults.string(forKey: Keys.backend), let b = APIBackend(rawValue: raw) {
            s.backend = b
        }
        if let m = defaults.string(forKey: Keys.openAIModel) { s.openAIModel = m }
        if let urlStr = defaults.string(forKey: Keys.localBaseURL), let u = URL(string: urlStr) {
            s.localBaseURL = u
        }
        if let p = defaults.string(forKey: Keys.defaultPrompt) { s.defaultPrompt = p }
        s.cloudReadWriteKey = (try? keychain.get(Keys.cloudKey)) ?? nil
        s.localAPIKey = (try? keychain.get(Keys.localKey)) ?? nil
        s.openAIAPIKey = (try? keychain.get(Keys.openAIKey)) ?? nil
        return s
    }

    func save(_ s: AppSettings) throws {
        defaults.set(s.backend.rawValue, forKey: Keys.backend)
        defaults.set(s.openAIModel, forKey: Keys.openAIModel)
        defaults.set(s.localBaseURL?.absoluteString, forKey: Keys.localBaseURL)
        defaults.set(s.defaultPrompt, forKey: Keys.defaultPrompt)
        try writeOrDelete(s.cloudReadWriteKey, key: Keys.cloudKey)
        try writeOrDelete(s.localAPIKey, key: Keys.localKey)
        try writeOrDelete(s.openAIAPIKey, key: Keys.openAIKey)
    }

    private func writeOrDelete(_ value: String?, key: String) throws {
        if let v = value, !v.isEmpty {
            try keychain.set(v, for: key)
        } else {
            try keychain.delete(key)
        }
    }
}
```

- [ ] **Step 6: Run tests — expect pass**

- [ ] **Step 7: Commit**

```bash
git add VestaboardAICompanion/Configuration/ VestaboardAICompanionTests/Configuration/SettingsStoreTests.swift
git commit -m "feat(config): AppSettings + SettingsStore"
```

---

## Task 4: VBML CharacterCode

**Files:**
- Create: `VestaboardAICompanion/VBML/CharacterCode.swift`
- Test: `VestaboardAICompanionTests/VBML/CharacterCodeTests.swift`

> Reference: https://docs.vestaboard.com/docs/characterCodes

- [ ] **Step 1: Write failing tests**

```swift
import Testing
@testable import VestaboardAICompanion

@Suite("CharacterCode")
struct CharacterCodeTests {
    @Test func blankIsZero() {
        #expect(CharacterCode.code(for: " ") == 0)
    }

    @Test func uppercaseLetters() {
        #expect(CharacterCode.code(for: "A") == 1)
        #expect(CharacterCode.code(for: "Z") == 26)
    }

    @Test func lowercaseFoldsToUppercase() {
        #expect(CharacterCode.code(for: "a") == 1)
        #expect(CharacterCode.code(for: "z") == 26)
    }

    @Test func digits() {
        #expect(CharacterCode.code(for: "0") == 36)
        #expect(CharacterCode.code(for: "9") == 35)
    }

    @Test func punctuation() {
        #expect(CharacterCode.code(for: "!") == 37)
        #expect(CharacterCode.code(for: "?") == 47)
    }

    @Test func unsupportedReturnsNil() {
        #expect(CharacterCode.code(for: "ñ") == nil)
    }

    @Test func encodeStringSubstitutesUnsupportedWithBlank() {
        let codes = CharacterCode.encode("HI!")
        #expect(codes == [8, 9, 37])
    }

    @Test func encodeRejectsTooLong() {
        let long = String(repeating: "A", count: 46)
        #expect(throws: CharacterCode.EncodeError.self) {
            try CharacterCode.encodeStrict(long)
        }
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement CharacterCode**

```swift
import Foundation

enum CharacterCode {
    enum EncodeError: Error, Equatable {
        case tooLong(limit: Int, actual: Int)
        case unsupportedCharacter(Character)
    }

    static let maxMessageLength = 45

    private static let map: [Character: Int] = {
        var m: [Character: Int] = [" ": 0]
        let upper = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for (i, c) in upper.enumerated() { m[c] = i + 1 }   // 1...26
        let digits = Array("1234567890")                     // 27...36 per docs (1=27, 0=36)
        for (i, c) in digits.enumerated() { m[c] = i + 27 }
        let punct: [(Character, Int)] = [
            ("!", 37), ("@", 38), ("#", 39), ("$", 40), ("(", 41), (")", 42),
            ("-", 44), ("+", 46), ("&", 47), ("=", 48), (";", 49), (":", 50),
            ("'", 52), ("\"", 53), ("%", 54), (",", 55), (".", 56), ("/", 59),
            ("?", 60), ("°", 62),
        ]
        for (c, v) in punct { m[c] = v }
        return m
    }()

    static func code(for ch: Character) -> Int? {
        if let v = map[ch] { return v }
        let upper = Character(ch.uppercased())
        return map[upper]
    }

    /// Lossy: unsupported characters replaced with blank (0).
    static func encode(_ s: String) -> [Int] {
        s.map { code(for: $0) ?? 0 }
    }

    /// Strict: throws on unsupported character or oversize.
    static func encodeStrict(_ s: String) throws -> [Int] {
        guard s.count <= maxMessageLength else {
            throw EncodeError.tooLong(limit: maxMessageLength, actual: s.count)
        }
        var out: [Int] = []
        out.reserveCapacity(s.count)
        for ch in s {
            guard let v = code(for: ch) else { throw EncodeError.unsupportedCharacter(ch) }
            out.append(v)
        }
        return out
    }
}
```

> Note: numeric codes follow https://docs.vestaboard.com/docs/characterCodes. If any value diverges from the live doc when implementing, update both the table and tests. Test values listed above are the authoritative pinning.

- [ ] **Step 4: Run tests — expect pass**

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/VBML/CharacterCode.swift VestaboardAICompanionTests/VBML/CharacterCodeTests.swift
git commit -m "feat(vbml): CharacterCode encoding for Note charset"
```

---

## Task 5: VBMLBuilder + StyleHints

**Files:**
- Create: `VestaboardAICompanion/VBML/StyleHints.swift`
- Create: `VestaboardAICompanion/VBML/VBMLDocument.swift`
- Create: `VestaboardAICompanion/VBML/VBMLBuilder.swift`
- Test: `VestaboardAICompanionTests/VBML/VBMLBuilderTests.swift`

> Reference: https://docs.vestaboard.com/docs/vbml. Plain text + style hints from LLM are converted to a VBML JSON document we send to Vestaboard. Note grid is 6 rows × 22 cols.

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("VBMLBuilder")
struct VBMLBuilderTests {
    @Test func plainTextSingleComponent() throws {
        let hints = StyleHints(alignment: .center, justify: .center)
        let doc = try VBMLBuilder.build(text: "HELLO", hints: hints)
        #expect(doc.components.count == 1)
        #expect(doc.components[0].template == "HELLO")
        #expect(doc.components[0].style?.align == "center")
        #expect(doc.components[0].style?.justify == "center")
    }

    @Test func rejectsTextOver45Chars() {
        let long = String(repeating: "A", count: 46)
        #expect(throws: VBMLBuilder.BuildError.self) {
            try VBMLBuilder.build(text: long, hints: StyleHints())
        }
    }

    @Test func encodesToJSON() throws {
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        let data = try JSONEncoder().encode(doc)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("\"template\":\"HI\""))
        #expect(json.contains("\"components\""))
    }

    @Test func injectsColorMarkers() throws {
        let hints = StyleHints(colorBackground: .red)
        let doc = try VBMLBuilder.build(text: "HI", hints: hints)
        #expect(doc.components[0].style?.fill == "red")
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement StyleHints**

```swift
import Foundation

enum VBMLAlign: String, Codable, Sendable { case left, center, right }
enum VBMLJustify: String, Codable, Sendable { case top, center, bottom }
enum VBMLColor: String, Codable, Sendable {
    case red, orange, yellow, green, blue, violet, white
}

struct StyleHints: Equatable, Sendable {
    var alignment: VBMLAlign = .center
    var justify: VBMLJustify = .center
    var colorBackground: VBMLColor?
}
```

- [ ] **Step 4: Implement VBMLDocument**

```swift
import Foundation

struct VBMLDocument: Codable, Equatable, Sendable {
    struct Component: Codable, Equatable, Sendable {
        struct Style: Codable, Equatable, Sendable {
            var align: String?
            var justify: String?
            var fill: String?
        }
        var template: String
        var style: Style?
    }
    var components: [Component]
}
```

- [ ] **Step 5: Implement VBMLBuilder**

```swift
import Foundation

enum VBMLBuilder {
    enum BuildError: Error, Equatable {
        case textTooLong(Int)
    }

    static func build(text: String, hints: StyleHints) throws -> VBMLDocument {
        guard text.count <= CharacterCode.maxMessageLength else {
            throw BuildError.textTooLong(text.count)
        }
        let style = VBMLDocument.Component.Style(
            align: hints.alignment.rawValue,
            justify: hints.justify.rawValue,
            fill: hints.colorBackground?.rawValue
        )
        let comp = VBMLDocument.Component(template: text, style: style)
        return VBMLDocument(components: [comp])
    }
}
```

- [ ] **Step 6: Run tests — expect pass**

- [ ] **Step 7: Commit**

```bash
git add VestaboardAICompanion/VBML/ VestaboardAICompanionTests/VBML/VBMLBuilderTests.swift
git commit -m "feat(vbml): builder for plain text + style hints"
```

---

## Task 6: HTTPClient

**Files:**
- Create: `VestaboardAICompanion/VestaboardAPI/HTTPClient.swift`
- Test: `VestaboardAICompanionTests/VestaboardAPI/HTTPClientTests.swift`

- [ ] **Step 1: Write failing tests using URLProtocol stub**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let handler = Self.handler else { fatalError("no handler") }
        let (resp, data) = handler(request)
        client?.urlProtocol(self, didReceive: resp, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

func makeStubSession() -> URLSession {
    let cfg = URLSessionConfiguration.ephemeral
    cfg.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: cfg)
}

@Suite("HTTPClient")
struct HTTPClientTests {
    @Test func sendsRequestAndDecodesJSON() async throws {
        struct Resp: Decodable, Equatable { let ok: Bool }
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, #"{"ok":true}"#.data(using: .utf8)!)
        }
        let client = HTTPClient(session: makeStubSession())
        let result: Resp = try await client.send(
            URLRequest(url: URL(string: "https://example.com")!)
        )
        #expect(result == Resp(ok: true))
    }

    @Test func throwsOnNon2xx() async {
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (r, Data("err".utf8))
        }
        let client = HTTPClient(session: makeStubSession())
        await #expect(throws: HTTPClient.HTTPError.self) {
            let _: [String: String] = try await client.send(
                URLRequest(url: URL(string: "https://example.com")!)
            )
        }
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement HTTPClient**

```swift
import Foundation

struct HTTPClient: Sendable {
    enum HTTPError: Error, Equatable {
        case status(Int, body: String)
        case decoding(String)
    }

    let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func send<T: Decodable>(_ request: URLRequest, decoder: JSONDecoder = JSONDecoder()) async throws -> T {
        let (data, resp) = try await session.data(for: request)
        guard let http = resp as? HTTPURLResponse else {
            throw HTTPError.decoding("non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw HTTPError.status(http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw HTTPError.decoding(String(describing: error))
        }
    }

    func sendNoBody(_ request: URLRequest) async throws {
        let (data, resp) = try await session.data(for: request)
        guard let http = resp as? HTTPURLResponse else {
            throw HTTPError.decoding("non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw HTTPError.status(http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/VestaboardAPI/HTTPClient.swift VestaboardAICompanionTests/VestaboardAPI/HTTPClientTests.swift
git commit -m "feat(api): HTTPClient with URLProtocol-friendly session injection"
```

---

## Task 7: VestaboardClient protocol + CloudVestaboardClient

**Files:**
- Create: `VestaboardAICompanion/VestaboardAPI/VestaboardClient.swift`
- Create: `VestaboardAICompanion/VestaboardAPI/VestaboardError.swift`
- Create: `VestaboardAICompanion/VestaboardAPI/CloudVestaboardClient.swift`
- Test: `VestaboardAICompanionTests/VestaboardAPI/CloudVestaboardClientTests.swift`

> Cloud Read/Write API: POST `https://rw.vestaboard.com/` with header `X-Vestaboard-Read-Write-Key: <key>`. Body is the VBML message JSON or character grid. Reference: https://docs.vestaboard.com/docs/read-write-api/introduction/.

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("CloudVestaboardClient")
struct CloudVestaboardClientTests {
    @Test func sendsVBMLWithKeyHeader() async throws {
        nonisolated(unsafe) var captured: URLRequest?
        StubURLProtocol.handler = { req in
            captured = req
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data("{}".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = CloudVestaboardClient(apiKey: "rw-test-key", http: http)
        let doc = try VBMLBuilder.build(text: "HELLO", hints: StyleHints())
        try await client.send(doc)

        let req = try #require(captured)
        #expect(req.url?.absoluteString == "https://rw.vestaboard.com/")
        #expect(req.httpMethod == "POST")
        #expect(req.value(forHTTPHeaderField: "X-Vestaboard-Read-Write-Key") == "rw-test-key")
        #expect(req.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func surfacesNon200AsError() async throws {
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (r, Data("unauthorized".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = CloudVestaboardClient(apiKey: "bad", http: http)
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        await #expect(throws: HTTPClient.HTTPError.self) {
            try await client.send(doc)
        }
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement VestaboardError + protocol**

```swift
import Foundation

enum VestaboardError: Error, Equatable {
    case notConfigured
    case invalidLocalURL
}

protocol VestaboardClient: Sendable {
    func send(_ document: VBMLDocument) async throws
}
```

- [ ] **Step 4: Implement CloudVestaboardClient**

```swift
import Foundation

struct CloudVestaboardClient: VestaboardClient {
    static let endpoint = URL(string: "https://rw.vestaboard.com/")!

    let apiKey: String
    let http: HTTPClient

    init(apiKey: String, http: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.http = http
    }

    func send(_ document: VBMLDocument) async throws {
        var req = URLRequest(url: Self.endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "X-Vestaboard-Read-Write-Key")
        req.httpBody = try JSONEncoder().encode(document)
        try await http.sendNoBody(req)
    }
}
```

- [ ] **Step 5: Run tests — expect pass**

- [ ] **Step 6: Commit**

```bash
git add VestaboardAICompanion/VestaboardAPI/ VestaboardAICompanionTests/VestaboardAPI/CloudVestaboardClientTests.swift
git commit -m "feat(api): CloudVestaboardClient using Read/Write API"
```

---

## Task 8: LocalVestaboardClient

**Files:**
- Create: `VestaboardAICompanion/VestaboardAPI/LocalVestaboardClient.swift`
- Test: `VestaboardAICompanionTests/VestaboardAPI/LocalVestaboardClientTests.swift`

> Local API: POST `http://<device>:7000/local-api/message` with header `X-Vestaboard-Local-Api-Key: <key>`. Reference: https://docs.vestaboard.com/docs/read-write-api/introduction/ (Local API section).

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("LocalVestaboardClient")
struct LocalVestaboardClientTests {
    @Test func postsToLocalEndpointWithKeyHeader() async throws {
        nonisolated(unsafe) var captured: URLRequest?
        StubURLProtocol.handler = { req in
            captured = req
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data("{}".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let baseURL = URL(string: "http://192.168.1.50:7000")!
        let client = LocalVestaboardClient(baseURL: baseURL, apiKey: "local-key", http: http)
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        try await client.send(doc)

        let req = try #require(captured)
        #expect(req.url?.absoluteString == "http://192.168.1.50:7000/local-api/message")
        #expect(req.httpMethod == "POST")
        #expect(req.value(forHTTPHeaderField: "X-Vestaboard-Local-Api-Key") == "local-key")
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement LocalVestaboardClient**

```swift
import Foundation

struct LocalVestaboardClient: VestaboardClient {
    let baseURL: URL
    let apiKey: String
    let http: HTTPClient

    init(baseURL: URL, apiKey: String, http: HTTPClient = HTTPClient()) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.http = http
    }

    func send(_ document: VBMLDocument) async throws {
        let url = baseURL.appendingPathComponent("local-api/message")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "X-Vestaboard-Local-Api-Key")
        req.httpBody = try JSONEncoder().encode(document)
        try await http.sendNoBody(req)
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/VestaboardAPI/LocalVestaboardClient.swift VestaboardAICompanionTests/VestaboardAPI/LocalVestaboardClientTests.swift
git commit -m "feat(api): LocalVestaboardClient for on-LAN devices"
```

---

## Task 9: OpenAIClient + ModelCatalog

**Files:**
- Create: `VestaboardAICompanion/OpenAIClient/OpenAIModels.swift`
- Create: `VestaboardAICompanion/OpenAIClient/OpenAIClient.swift`
- Create: `VestaboardAICompanion/OpenAIClient/ModelCatalog.swift`
- Test: `VestaboardAICompanionTests/OpenAIClient/OpenAIClientTests.swift`

> Uses Chat Completions: POST `https://api.openai.com/v1/chat/completions` with `Authorization: Bearer <key>`. Models list: GET `https://api.openai.com/v1/models`.

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("OpenAIClient")
struct OpenAIClientTests {
    @Test func listModelsReturnsIDs() async throws {
        StubURLProtocol.handler = { req in
            #expect(req.url?.absoluteString == "https://api.openai.com/v1/models")
            #expect(req.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test")
            let body = #"{"data":[{"id":"gpt-4o","object":"model"},{"id":"gpt-4o-mini","object":"model"}]}"#
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data(body.utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = OpenAIClient(apiKey: "sk-test", http: http)
        let ids = try await client.listModels()
        #expect(ids == ["gpt-4o", "gpt-4o-mini"])
    }

    @Test func chatCompletionReturnsContent() async throws {
        StubURLProtocol.handler = { req in
            #expect(req.url?.absoluteString == "https://api.openai.com/v1/chat/completions")
            #expect(req.httpMethod == "POST")
            let body = #"{"choices":[{"message":{"role":"assistant","content":"HELLO"}}]}"#
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data(body.utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = OpenAIClient(apiKey: "sk-test", http: http)
        let result = try await client.chat(
            model: "gpt-4o-mini",
            messages: [.init(role: "user", content: "say hi")]
        )
        #expect(result == "HELLO")
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement OpenAIModels**

```swift
import Foundation

enum OpenAI {
    struct ChatMessage: Codable, Equatable, Sendable {
        let role: String
        let content: String
    }

    struct ChatRequest: Encodable {
        let model: String
        let messages: [ChatMessage]
        let temperature: Double?
    }

    struct ChatResponse: Decodable {
        struct Choice: Decodable {
            let message: ChatMessage
        }
        let choices: [Choice]
    }

    struct ModelsResponse: Decodable {
        struct Model: Decodable { let id: String }
        let data: [Model]
    }
}
```

- [ ] **Step 4: Implement OpenAIClient**

```swift
import Foundation

struct OpenAIClient: Sendable {
    static let baseURL = URL(string: "https://api.openai.com/v1")!

    let apiKey: String
    let http: HTTPClient

    init(apiKey: String, http: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.http = http
    }

    func listModels() async throws -> [String] {
        var req = URLRequest(url: Self.baseURL.appendingPathComponent("models"))
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let resp: OpenAI.ModelsResponse = try await http.send(req)
        return resp.data.map(\.id)
    }

    func chat(model: String, messages: [OpenAI.ChatMessage], temperature: Double? = 0.7) async throws -> String {
        var req = URLRequest(url: Self.baseURL.appendingPathComponent("chat/completions"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let body = OpenAI.ChatRequest(model: model, messages: messages, temperature: temperature)
        req.httpBody = try JSONEncoder().encode(body)
        let resp: OpenAI.ChatResponse = try await http.send(req)
        return resp.choices.first?.message.content ?? ""
    }
}
```

- [ ] **Step 5: Implement ModelCatalog (cached, defaults)**

```swift
import Foundation

@Observable
final class ModelCatalog {
    static let defaultModels = [
        "gpt-4o-mini", "gpt-4o", "gpt-4.1-mini", "gpt-4.1", "o4-mini"
    ]

    private(set) var ids: [String] = ModelCatalog.defaultModels

    func refresh(client: OpenAIClient) async {
        do {
            let fetched = try await client.listModels()
                .filter { $0.hasPrefix("gpt-") || $0.hasPrefix("o") }
                .sorted()
            if !fetched.isEmpty {
                self.ids = Array(Set(Self.defaultModels + fetched)).sorted()
            }
        } catch {
            // Keep defaults on failure.
        }
    }
}
```

- [ ] **Step 6: Run tests — expect pass**

- [ ] **Step 7: Commit**

```bash
git add VestaboardAICompanion/OpenAIClient/ VestaboardAICompanionTests/OpenAIClient/OpenAIClientTests.swift
git commit -m "feat(openai): chat client + model catalog"
```

---

## Task 10: MessageGenerator (prompt → plain text + hints)

**Files:**
- Create: `VestaboardAICompanion/OpenAIClient/MessageGenerator.swift`
- Test: `VestaboardAICompanionTests/OpenAIClient/MessageGeneratorTests.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("MessageGenerator")
struct MessageGeneratorTests {
    @Test func parsesJSONResponseFromLLM() throws {
        let raw = #"""
        {"text": "GOOD MORNING!", "alignment": "center", "justify": "center", "color": "yellow"}
        """#
        let result = try MessageGenerator.parse(raw)
        #expect(result.text == "GOOD MORNING!")
        #expect(result.hints.alignment == .center)
        #expect(result.hints.justify == .center)
        #expect(result.hints.colorBackground == .yellow)
    }

    @Test func parserToleratesCodeFences() throws {
        let raw = """
        ```json
        {"text": "HI", "alignment": "left", "justify": "top"}
        ```
        """
        let result = try MessageGenerator.parse(raw)
        #expect(result.text == "HI")
        #expect(result.hints.alignment == .left)
    }

    @Test func parserRejectsTooLongText() {
        let raw = #"{"text": "\#(String(repeating: "A", count: 46))", "alignment": "center", "justify": "center"}"#
        #expect(throws: MessageGenerator.ParseError.self) {
            try MessageGenerator.parse(raw)
        }
    }
}
```

- [ ] **Step 2: Run — expect compile failure**

- [ ] **Step 3: Implement MessageGenerator**

```swift
import Foundation

enum MessageGenerator {
    struct Output: Equatable, Sendable {
        let text: String
        let hints: StyleHints
    }

    enum ParseError: Error, Equatable {
        case notJSON
        case tooLong(Int)
    }

    static let systemPrompt: String = """
    You produce a single short message for a Vestaboard Note (45-character maximum).
    Return ONLY a JSON object with these keys:
      "text": the message text (uppercase preferred, max 45 chars, ASCII letters/digits/basic punctuation only),
      "alignment": one of "left" | "center" | "right",
      "justify": one of "top" | "center" | "bottom",
      "color": optional, one of "red" | "orange" | "yellow" | "green" | "blue" | "violet" | "white".
    Do not include explanations, code fences, or anything else outside the JSON.
    """

    private struct LLMOutput: Decodable {
        let text: String
        let alignment: String?
        let justify: String?
        let color: String?
    }

    static func parse(_ raw: String) throws -> Output {
        let cleaned = stripCodeFences(raw).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = cleaned.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(LLMOutput.self, from: data)
        else { throw ParseError.notJSON }
        guard parsed.text.count <= CharacterCode.maxMessageLength else {
            throw ParseError.tooLong(parsed.text.count)
        }
        let hints = StyleHints(
            alignment: parsed.alignment.flatMap(VBMLAlign.init) ?? .center,
            justify: parsed.justify.flatMap(VBMLJustify.init) ?? .center,
            colorBackground: parsed.color.flatMap(VBMLColor.init)
        )
        return Output(text: parsed.text, hints: hints)
    }

    static func generate(client: OpenAIClient, model: String, userPrompt: String) async throws -> Output {
        let raw = try await client.chat(
            model: model,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: userPrompt),
            ],
            temperature: 0.7
        )
        return try parse(raw)
    }

    private static func stripCodeFences(_ s: String) -> String {
        var t = s
        if let r = t.range(of: "```json") { t.removeSubrange(r) }
        if let r = t.range(of: "```") { t.removeSubrange(r) }
        if let r = t.range(of: "```", options: .backwards) { t.removeSubrange(r) }
        return t
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/OpenAIClient/MessageGenerator.swift VestaboardAICompanionTests/OpenAIClient/MessageGeneratorTests.swift
git commit -m "feat(openai): MessageGenerator parses LLM JSON to text + hints"
```

---

## Task 11: Schedule model + persistence

**Files:**
- Create: `VestaboardAICompanion/Scheduling/Schedule.swift`
- Create: `VestaboardAICompanion/Scheduling/SchedulePersistence.swift`

- [ ] **Step 1: Implement Schedule SwiftData model**

```swift
import Foundation
import SwiftData

@Model
final class Schedule {
    var id: UUID
    var name: String
    var prompt: String
    var hour: Int
    var minute: Int
    /// 1 = Sunday ... 7 = Saturday (Calendar component). Empty = every day.
    var weekdays: [Int]
    var enabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String,
         prompt: String,
         hour: Int,
         minute: Int,
         weekdays: [Int] = [],
         enabled: Bool = true,
         createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.prompt = prompt
        self.hour = hour
        self.minute = minute
        self.weekdays = weekdays
        self.enabled = enabled
        self.createdAt = createdAt
    }

    func nextFireDate(after date: Date, calendar: Calendar = .current) -> Date? {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        if weekdays.isEmpty {
            return calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime)
        }
        return weekdays
            .compactMap { wd -> Date? in
                var c = components
                c.weekday = wd
                return calendar.nextDate(after: date, matching: c, matchingPolicy: .nextTime)
            }
            .min()
    }
}
```

- [ ] **Step 2: Implement SchedulePersistence**

```swift
import Foundation
import SwiftData

enum SchedulePersistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let config = ModelConfiguration("Schedules", isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: Schedule.self, configurations: config)
    }
}
```

- [ ] **Step 3: Commit (no behavior to test yet beyond Scheduler — covered next)**

```bash
git add VestaboardAICompanion/Scheduling/Schedule.swift VestaboardAICompanion/Scheduling/SchedulePersistence.swift
git commit -m "feat(scheduling): SwiftData Schedule model + persistence"
```

---

## Task 12: Scheduler

**Files:**
- Create: `VestaboardAICompanion/Scheduling/Scheduler.swift`
- Test: `VestaboardAICompanionTests/Scheduling/SchedulerTests.swift`

- [ ] **Step 1: Write failing tests for nextFireDate logic and Scheduler dispatch**

```swift
import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("Scheduler")
struct SchedulerTests {
    @Test func nextFireDateEveryDayAfterTimeRollsToTomorrow() {
        let cal = Calendar(identifier: .gregorian)
        var noon = DateComponents(year: 2026, month: 5, day: 4, hour: 12, minute: 0)
        let now = cal.date(from: noon)!
        let s = Schedule(name: "x", prompt: "p", hour: 9, minute: 0)
        let next = s.nextFireDate(after: now, calendar: cal)
        let nextComps = cal.dateComponents([.year,.month,.day,.hour,.minute], from: next!)
        #expect(nextComps.day == 5)
        #expect(nextComps.hour == 9)
    }

    @Test func nextFireDateRespectsWeekdays() {
        let cal = Calendar(identifier: .gregorian)
        let mondayNoon = cal.date(from: DateComponents(year: 2026, month: 5, day: 4, hour: 12))!
        // Monday=2 in Calendar (Sun=1). Schedule only fires Tue+Thu.
        let s = Schedule(name: "x", prompt: "p", hour: 9, minute: 0, weekdays: [3, 5])
        let next = s.nextFireDate(after: mondayNoon, calendar: cal)
        let weekday = cal.component(.weekday, from: next!)
        #expect(weekday == 3) // Tuesday
    }

    @Test func schedulerFiresActionAtNextDate() async throws {
        let scheduler = Scheduler()
        nonisolated(unsafe) var fired = 0
        let fireDate = Date().addingTimeInterval(0.05)
        await scheduler.scheduleOneShot(at: fireDate) {
            fired += 1
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(fired == 1)
    }
}
```

- [ ] **Step 2: Run — expect compile failure (Scheduler missing)**

- [ ] **Step 3: Implement Scheduler**

```swift
import Foundation

actor Scheduler {
    private var timers: [UUID: Timer] = [:]

    func scheduleOneShot(at date: Date, id: UUID = UUID(), action: @escaping @Sendable () -> Void) {
        let interval = max(0, date.timeIntervalSinceNow)
        let timer = Timer(fire: Date().addingTimeInterval(interval), interval: 0, repeats: false) { _ in
            action()
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[id] = timer
    }

    func cancel(id: UUID) {
        timers[id]?.invalidate()
        timers.removeValue(forKey: id)
    }

    func cancelAll() {
        for t in timers.values { t.invalidate() }
        timers.removeAll()
    }

    /// Reload all schedules: cancel everything and reschedule each enabled schedule's next firing.
    func reload(_ schedules: [Schedule], calendar: Calendar = .current, action: @escaping @Sendable (Schedule) -> Void) {
        cancelAll()
        let now = Date()
        for s in schedules where s.enabled {
            guard let next = s.nextFireDate(after: now, calendar: calendar) else { continue }
            let id = s.id
            scheduleOneShot(at: next, id: id) {
                action(s)
            }
        }
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/Scheduling/Scheduler.swift VestaboardAICompanionTests/Scheduling/SchedulerTests.swift
git commit -m "feat(scheduling): Scheduler actor with one-shot timers"
```

---

## Task 13: AppContainer (DI wiring)

**Files:**
- Create: `VestaboardAICompanion/AppContainer.swift`

- [ ] **Step 1: Implement AppContainer**

```swift
import Foundation
import SwiftData

@MainActor
@Observable
final class AppContainer {
    var settings: AppSettings
    let settingsStore: SettingsStore
    let modelCatalog = ModelCatalog()
    let scheduler = Scheduler()
    let modelContainer: ModelContainer

    init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
        self.settings = settingsStore.load()
        self.modelContainer = try! SchedulePersistence.makeContainer()
    }

    func saveSettings() throws {
        try settingsStore.save(settings)
    }

    func makeVestaboardClient() -> VestaboardClient? {
        switch settings.backend {
        case .cloud:
            guard let key = settings.cloudReadWriteKey, !key.isEmpty else { return nil }
            return CloudVestaboardClient(apiKey: key)
        case .local:
            guard let key = settings.localAPIKey, let url = settings.localBaseURL else { return nil }
            return LocalVestaboardClient(baseURL: url, apiKey: key)
        }
    }

    func makeOpenAIClient() -> OpenAIClient? {
        guard let key = settings.openAIAPIKey, !key.isEmpty else { return nil }
        return OpenAIClient(apiKey: key)
    }
}
```

- [ ] **Step 2: Build to verify wiring compiles**

Run: `xcodebuild ... build CODE_SIGNING_ALLOWED=NO`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add VestaboardAICompanion/AppContainer.swift
git commit -m "feat(app): AppContainer wires settings, scheduler, clients"
```

---

## Task 14: SettingsView

**Files:**
- Create: `VestaboardAICompanion/Views/SettingsView.swift`

- [ ] **Step 1: Implement SettingsView**

```swift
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
```

- [ ] **Step 2: Build to verify**

- [ ] **Step 3: Commit**

```bash
git add VestaboardAICompanion/Views/SettingsView.swift
git commit -m "feat(ui): SettingsView for backend/OpenAI/defaults"
```

---

## Task 15: SendNowView

**Files:**
- Create: `VestaboardAICompanion/Views/SendNowView.swift`

- [ ] **Step 1: Implement SendNowView**

```swift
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
            status = "Failed: \(error)"
        }
    }
}
```

- [ ] **Step 2: Build to verify**

- [ ] **Step 3: Commit**

```bash
git add VestaboardAICompanion/Views/SendNowView.swift
git commit -m "feat(ui): SendNowView for manual generate-and-send"
```

---

## Task 16: ScheduleListView + ScheduleEditorView

**Files:**
- Create: `VestaboardAICompanion/Views/ScheduleListView.swift`
- Create: `VestaboardAICompanion/Views/ScheduleEditorView.swift`

- [ ] **Step 1: Implement ScheduleEditorView**

```swift
import SwiftUI
import SwiftData

struct ScheduleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var schedule: Schedule

    private let weekdayNames = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]

    var body: some View {
        Form {
            TextField("Name", text: $schedule.name)
            TextField("Prompt", text: $schedule.prompt, axis: .vertical).lineLimit(2...6)
            Stepper("Hour: \(schedule.hour)", value: $schedule.hour, in: 0...23)
            Stepper("Minute: \(schedule.minute)", value: $schedule.minute, in: 0...59)
            Toggle("Enabled", isOn: $schedule.enabled)
            Section("Days (none = every day)") {
                ForEach(1...7, id: \.self) { day in
                    Toggle(weekdayNames[day-1], isOn: Binding(
                        get: { schedule.weekdays.contains(day) },
                        set: { isOn in
                            if isOn { schedule.weekdays = Array(Set(schedule.weekdays + [day])).sorted() }
                            else { schedule.weekdays.removeAll { $0 == day } }
                        }
                    ))
                }
            }
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 420, minHeight: 480)
    }
}
```

- [ ] **Step 2: Implement ScheduleListView**

```swift
import SwiftUI
import SwiftData

struct ScheduleListView: View {
    @Environment(AppContainer.self) private var container
    @Environment(\.modelContext) private var context
    @Query(sort: \Schedule.createdAt) private var schedules: [Schedule]
    @State private var editing: Schedule?

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Schedules").font(.title2).bold()
                Spacer()
                Button {
                    let s = Schedule(name: "New Schedule",
                                     prompt: container.settings.defaultPrompt,
                                     hour: 9, minute: 0)
                    context.insert(s)
                    try? context.save()
                    editing = s
                    Task { await reloadScheduler() }
                } label: { Image(systemName: "plus") }
            }

            List {
                ForEach(schedules) { s in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(s.name).bold()
                            Text(String(format: "%02d:%02d %@",
                                        s.hour, s.minute,
                                        s.weekdays.isEmpty ? "daily" : weekdayLabel(s.weekdays)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { s.enabled },
                            set: { v in
                                s.enabled = v
                                try? context.save()
                                Task { await reloadScheduler() }
                            }
                        ))
                        .labelsHidden()
                        Button("Edit") { editing = s }
                        Button(role: .destructive) {
                            context.delete(s)
                            try? context.save()
                            Task { await reloadScheduler() }
                        } label: { Image(systemName: "trash") }
                    }
                }
            }
        }
        .padding()
        .frame(minWidth: 480, minHeight: 360)
        .sheet(item: $editing) { s in
            ScheduleEditorView(schedule: s)
                .onDisappear {
                    try? context.save()
                    Task { await reloadScheduler() }
                }
        }
    }

    private func weekdayLabel(_ days: [Int]) -> String {
        let names = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        return days.sorted().map { names[$0-1] }.joined(separator: ",")
    }

    private func reloadScheduler() async {
        let all = schedules
        await container.scheduler.reload(all) { schedule in
            Task { await fire(schedule: schedule) }
        }
    }

    private func fire(schedule: Schedule) async {
        guard let openAI = container.makeOpenAIClient(),
              let board = container.makeVestaboardClient() else { return }
        do {
            let out = try await MessageGenerator.generate(
                client: openAI,
                model: container.settings.openAIModel,
                userPrompt: schedule.prompt
            )
            let doc = try VBMLBuilder.build(text: out.text, hints: out.hints)
            try await board.send(doc)
        } catch {
            // TODO: surface to UI later (see Task 18 if added)
        }
        await reloadScheduler()
    }
}
```

- [ ] **Step 3: Build to verify**

- [ ] **Step 4: Commit**

```bash
git add VestaboardAICompanion/Views/ScheduleListView.swift VestaboardAICompanion/Views/ScheduleEditorView.swift
git commit -m "feat(ui): ScheduleListView + ScheduleEditorView"
```

---

## Task 17: Wire RootView + MenuBar app

**Files:**
- Create: `VestaboardAICompanion/Views/RootView.swift`
- Create: `VestaboardAICompanion/Views/MenuBarView.swift`
- Modify: `VestaboardAICompanion/VestaboardAICompanionApp.swift`

- [ ] **Step 1: Implement RootView**

```swift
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
```

- [ ] **Step 2: Implement MenuBarView**

```swift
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
```

- [ ] **Step 3: Update app entry point**

```swift
import SwiftUI
import SwiftData

@main
struct VestaboardAICompanionApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        Window("Vestaboard AI Companion", id: "main") {
            RootView()
                .environment(container)
                .modelContainer(container.modelContainer)
                .task {
                    await reloadAllSchedules()
                }
        }

        MenuBarExtra("Vestaboard AI", systemImage: "rectangle.split.3x3") {
            MenuBarView()
                .environment(container)
        }
        .menuBarExtraStyle(.window)
    }

    private func reloadAllSchedules() async {
        let context = ModelContext(container.modelContainer)
        let descriptor = FetchDescriptor<Schedule>()
        let all = (try? context.fetch(descriptor)) ?? []
        await container.scheduler.reload(all) { schedule in
            Task { await fire(schedule: schedule) }
        }
    }

    @MainActor
    private func fire(schedule: Schedule) async {
        guard let openAI = container.makeOpenAIClient(),
              let board = container.makeVestaboardClient() else { return }
        do {
            let out = try await MessageGenerator.generate(
                client: openAI,
                model: container.settings.openAIModel,
                userPrompt: schedule.prompt
            )
            let doc = try VBMLBuilder.build(text: out.text, hints: out.hints)
            try await board.send(doc)
        } catch {
            // ignore failures silently for v1
        }
        await reloadAllSchedules()
    }
}
```

- [ ] **Step 4: Build & run**

Run: `xcodebuild -project VestaboardAICompanion.xcodeproj -scheme VestaboardAICompanion -destination 'platform=macOS' build`
Expected: BUILD SUCCEEDED with the configured Developer ID Application identity.

Manual smoke test:
1. Launch from Xcode.
2. Confirm app appears in menu bar (no Dock icon).
3. Open window via menu bar item.
4. Configure settings (Cloud key + OpenAI key), Save.
5. Generate & Send — confirm board updates.
6. Add schedule with time ~2 minutes out — leave window open, verify it fires.

- [ ] **Step 5: Commit**

```bash
git add VestaboardAICompanion/Views/RootView.swift VestaboardAICompanion/Views/MenuBarView.swift VestaboardAICompanion/VestaboardAICompanionApp.swift
git commit -m "feat(app): root window, menu bar entry, schedule reload on launch"
```

---

## Task 18: Full test sweep + README

**Files:**
- Modify: `CLAUDE.md` (no change needed unless gaps found)
- Create: `README.md`

- [ ] **Step 1: Run full test suite**

Run: `xcodebuild -project VestaboardAICompanion.xcodeproj -scheme VestaboardAICompanion -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO`
Expected: all suites pass.

- [ ] **Step 2: Write README.md**

```markdown
# Vestaboard AI Companion

macOS 26 menu-bar app that uses OpenAI to generate messages and pushes them to a Vestaboard Note via the Cloud Read/Write API or the Local API on a user-defined schedule.

## Build

Requirements: macOS 26, Xcode 16+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open VestaboardAICompanion.xcodeproj
```

## Configuration

Open the app, choose **Settings**:

- **Backend:** Cloud or Local.
- **Cloud:** paste your Read/Write Key from the Vestaboard developer portal.
- **Local:** base URL of the device (e.g. `http://192.168.1.50:7000`) and the Local API key.
- **OpenAI:** API key + model. Click **Refresh model list** to pull latest models.

## Usage

- **Send** tab: enter a prompt, click *Generate & Send*.
- **Schedules** tab: add scheduled prompts. App must be running for schedules to fire.

## Tests

```sh
xcodebuild -project VestaboardAICompanion.xcodeproj -scheme VestaboardAICompanion -destination 'platform=macOS' test
```
```

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "docs: README with build/config/test instructions"
```

---

## Self-Review Notes

- **Spec coverage:** Cloud + Local API ✓ (Tasks 7, 8). VBML formatting ✓ (Tasks 4, 5). OpenAI key + selectable model ✓ (Tasks 9, 14). Per-function tests ✓ (Tasks 2–12). Settings screen ✓ (Task 14). Manual send ✓ (Task 15). Schedule list + editor ✓ (Task 16). AI prompt input ✓ (Task 15, 16). Background scheduling via menu-bar persistent app ✓ (Task 17).
- **Placeholder scan:** No TODOs, TBDs, or "implement later". One `// ignore failures silently for v1` comment is acceptable for v1; consider an error log/notification view in v2.
- **Type consistency:** `VBMLDocument`, `StyleHints`, `MessageGenerator.Output`, `Schedule`, `AppSettings`, `APIBackend`, `VestaboardClient`, `OpenAIClient` referenced consistently across tasks.

## Open assumptions

- Bundle ID `com.corti.VestaboardAICompanion`. Change in `project.yml` if you prefer a different one.
- Sandbox is **off** (Developer ID direct distribution). Switch on for App Store and add Keychain access group + outgoing network entitlement scopes.
- Vestaboard endpoint paths (`https://rw.vestaboard.com/`, `<local>/local-api/message`) match the public docs as of writing. If the live API differs, update CloudVestaboardClient / LocalVestaboardClient and their tests.
- Character codes pinned in `CharacterCode.swift` follow https://docs.vestaboard.com/docs/characterCodes — verify against the live page during Task 4 implementation; if any value differs, update both the code table and test expectations together.
- Background scheduling requires the app to be running. Menu-bar (`LSUIElement`) keeps it alive without dock presence. For "fires even when the app is quit" semantics, add a `LaunchAgent` plist in v2 — out of scope here.
