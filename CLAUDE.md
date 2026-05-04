# Vestaboard AI Companion

A Swift companion app for the **Vestaboard Note** that uses OpenAI to generate messages based on user prompts and pushes them to the board on a schedule.

## Project Overview

This app sends AI-generated messages to a Vestaboard Note. Users provide a prompt, OpenAI generates a message that fits the Note's constraints, the message is formatted using VBML, and it is delivered to the board via the Vestaboard API. Updates can be scheduled at specific times of day.

## The Vestaboard Note

The Vestaboard Note is the smaller, lower-cost variant of Vestaboard's flagship split-flap mechanical messaging display.

- **Grid:** 6 rows × 22 columns = 132 character cells, but the device renders messages of **up to 45 characters** total content area (letters, numbers, symbols, colors, ❤️).
- **Mechanism:** 2,880 mechanically spinning flaps (vs. 8,448 on the Flagship). No LCD/OLED — fully electromechanical.
- **Power:** Comparable to an LCD TV only during flap actuation; drops 90%+ when idle.
- **Networking:** Wi-Fi and Ethernet. Initial provisioning is done via the official iOS/Android app.
- **Cloud:** Once provisioned, the device receives messages from Vestaboard's cloud, controlled by the same mobile and web apps as the Flagship.
- **Character set:** Includes regional currency symbols beyond the Flagship's set.

## APIs Used

The app must use either the **local API** or the **cloud (Read/Write) API**. Both must be supported as configurable options.

| Resource | URL |
|----------|-----|
| Cloud Read/Write API | https://docs.vestaboard.com/docs/read-write-api/introduction/ |
| Character Codes | https://docs.vestaboard.com/docs/characterCodes |
| VBML (Vestaboard Markup Language) | https://docs.vestaboard.com/docs/vbml |

Messages must be formatted using **VBML** so layout, alignment, and color are expressed correctly for the Note's grid.

## OpenAI Integration

- The app uses an **OpenAI API key** (configured by the user) to generate messages.
- Generation is driven by a **user-supplied prompt**.
- Output must fit the Note's constraints (45-character message limit, supported character set, VBML-friendly).
- Prompts and responses should account for VBML formatting — the model should produce VBML-ready output, or the app must post-process plain text into VBML.

## Configuration

All required credentials and settings are configurable in-app:

- Vestaboard API key (cloud) and/or local API endpoint + key
- OpenAI API key
- Default prompt(s)
- Scheduled update times (per day / per slot)
- Optional: model selection, tone/style presets, fallback messages

Persist secrets securely (Keychain). Never log API keys.

## Scheduling

The app must support **scheduled updates** at specific times during the day. Each schedule entry pairs a time with a prompt (or prompt template) so the board updates automatically.

## Tech Stack & Standards

- **Language:** Swift (latest stable).
- **Platform:** Apple platforms — follow current Apple best practices (Swift Concurrency `async`/`await`, structured concurrency, `Sendable`, `Observation` framework where applicable, SwiftUI for UI unless a strong reason exists otherwise).
- **Architecture:** Clear separation between networking, domain logic, formatting (VBML), scheduling, and UI.
- **Secrets:** Keychain for API keys. No secrets in source, plists, or UserDefaults.
- **Networking:** `URLSession` with `async`/`await`. Typed errors. Retries with backoff for transient failures.
- **Concurrency:** No blocking calls on the main actor. Use actors for shared mutable state.
- **Style:** Follow Swift API Design Guidelines. Use `swift-format` or equivalent.

## Testing

**Every function must have tests.**

- Use **XCTest** (or Swift Testing framework if adopted project-wide).
- Unit tests cover: VBML formatting, character-set validation, API request/response parsing, prompt-to-message pipeline, scheduling logic.
- Network code tested via injected `URLProtocol` stubs or a protocol-based HTTP client — no live network in unit tests.
- Integration tests for API clients gated behind a flag and run with real credentials only on demand.
- Aim for high coverage on pure logic (formatting, validation, scheduling).

## Module Layout (initial proposal)

```
Sources/
  VestaboardAPI/        # Cloud + Local API clients
  VBML/                 # VBML model, parser, encoder
  OpenAIClient/         # Prompt → message generation
  Scheduling/           # Time-based update engine
  Configuration/        # Settings, Keychain access
  App/                  # SwiftUI app + views
Tests/
  VestaboardAPITests/
  VBMLTests/
  OpenAIClientTests/
  SchedulingTests/
  ConfigurationTests/
```

## Constraints & Validation Rules

- Reject or truncate messages exceeding the Note's 45-character content limit before sending.
- Validate generated text against the Note's supported character set (use the Character Codes reference).
- Surface clear errors to the user when OpenAI output cannot be rendered on the Note.
- Local API and Cloud API must be selectable; the rest of the app should not care which is in use.

## Out of Scope (for now)

- Flagship Vestaboard (8,448 flaps) — focus is the Note.
- Provisioning the device — that is handled by Vestaboard's official app.
