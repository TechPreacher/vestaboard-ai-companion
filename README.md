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
