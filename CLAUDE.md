# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MailFilterWithOllama is a macOS Mail.app extension that uses Ollama (local LLM) to classify and filter emails based on user-defined rules. The project consists of two main targets:

1. **MailFilterWithOllama** (main app) - SwiftUI settings interface for configuration and testing
2. **MailExtension** - Mail.app extension that processes incoming emails

## Build Commands

```bash
# Build the project
xcodebuild -scheme MailFilterWithOllama -configuration Debug build

# Clean build
xcodebuild clean -scheme MailFilterWithOllama

# Build and run (use Xcode GUI for running Mail extensions)
# Mail extensions require Mail.app to be running and the extension enabled in Mail preferences
```

Note: There are no automated tests currently in the project.

## Architecture

### Two-Target Architecture

The app uses **App Groups** (`group.com.thgeorgiou.mailfilterwithollama`) to share data between the main app and Mail extension:

- Main app: Configuration UI and testing interface
- Mail extension: Hooks into Mail.app to classify and act on incoming emails

### Data Layer - SharedStore

Location: `MailFilterWithOllama/Shared/SharedStore.swift` (copied to `MailExtension/`)

Singleton class using `UserDefaults(suiteName: "group.com.thgeorgiou.mailfilterwithollama")` for IPC:

- `rules: [String]` - User-defined filtering rules (freeform text)
- `actionLog: [LogEntry]` - Last 100 classification actions (capped)
- `ollamaBaseURL: String` - Ollama server endpoint
- `ollamaModel: String` - Model name (e.g., "llama3.2")
- `dryRunEnabled: Bool` - When true, actions are logged but not applied

`LogEntry` fields: `id`, `timestamp`, `emailSubject`, `matchedRuleSnippet`, `actionTaken`, `reasoning` (from the model's JSON response), `isDryRun`.

`reloadActionLog()` re-reads the log from UserDefaults — used by the main app to pick up entries written by the Mail extension (a separate process).

**Important:** This class uses `@Published` properties with `didSet` auto-save, so modifications automatically persist.

### Network Layer - OllamaService

Location: `MailFilterWithOllama/Services/OllamaService.swift` (copied to `MailExtension/`)

Global async function `classifyEmail()` that:
1. Builds a prompt with user rules
2. POSTs to `{baseURL}/api/generate` with `stream: false, format: "json"`
3. Parses Ollama's JSON response into `EmailAction` enum and extracts `reasoning`

Ollama API contract:
- Expected response: `{"action": "spam", "reasoning": "..."}` or `{"action": "none", "reasoning": "..."}`
- Uses URLSession (no third-party networking)

Returns `ClassificationResult` with `action: EmailAction`, `reasoning: String?`, `prompt: String`, and `rawResponse: String`. The `reasoning` is decoded via `ReasoningResponse` (defined in OllamaModels) and stored in `LogEntry`.

### EmailAction Enum

Available actions (constrained by MailKit API):
- `.spam` - Move to junk folder
- `.trash` - Move to trash
- `.read` - Mark as read
- `.flag` - Flag the message (red flag)
- `.none` - Take no action

**Note:** Moving to arbitrary IMAP folders is not supported by MailKit's MEMessageAction API.

### UI Architecture - SwiftUI

Location: `MailFilterWithOllama/Views/`

Main app uses TabView with two tabs:

1. **RulesAndFoldersView**:
   - Ollama settings (URL, model, dry-run toggle, test connection button)
   - Rules list (tap to open sheet with TextEditor for multi-line editing)
   - Test classification section (runs `classifyEmail()` with sample data)
   - All lists use `.indices` as ForEach ID to prevent crash on deletion

2. **ActionLogView**:
   - Displays `SharedStore.actionLog` in reverse chronological order
   - Shows model reasoning per entry when available
   - Refresh button + 5-second auto-refresh timer (calls `reloadActionLog()` to pick up entries from the extension process)
   - Clear log button with confirmation dialog

### Mail Extension Architecture

Location: `MailExtension/`

**Principal class:** `MailExtension.swift` implements `MEExtension` protocol

Declares one MailKit capability (see Info.plist):
- `MEMessageActionHandler` - Auto-actions on incoming messages

**MessageActionHandler** (`MessageActionHandler.swift`):
- Triggered when new emails arrive
- Reads rules from SharedStore
- Extracts email subject, sender, and body
- Calls `classifyEmail()` to get Ollama's decision
- Logs all actions (respects dry-run setting)
- Applies the action via MEMessageActionDecision

**Shared code:** The extension has its own copies of SharedStore, OllamaService, EmailAction, and OllamaModels in the MailExtension folder.

## Critical Configuration Details

### Entitlements

Both targets require:
- `com.apple.security.application-groups` with `group.com.thgeorgiou.mailfilterwithollama`
- `com.apple.security.network.client` for Ollama API calls

### App Transport Security

Main app's Info.plist (`MailFilterWithOllama/Info.plist`) includes:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

This allows HTTP connections to localhost Ollama instances.

**Important:** The project uses `GENERATE_INFOPLIST_FILE = NO` and `INFOPLIST_FILE = MailFilterWithOllama/Info.plist` to use the custom Info.plist. If editing project settings, ensure this remains intact.

### Bundle Identifiers

- Main app: `thgeorgiou.MailFilterWithOllama`
- Mail extension: `thgeorgiou.MailFilterWithOllama.MailExtension`
- App Group: `group.com.thgeorgiou.mailfilterwithollama`

When changing these, update in 3 places: project.pbxproj, both .entitlements files, and SharedStore.swift suite name.

## Common Pitfalls

1. **ForEach crashes on delete:** Always use `.indices` as ID, never `.enumerated()` with `.offset`. See RulesAndFoldersView for correct pattern.

2. **App Group not working:** Ensure both targets have the capability enabled in Xcode (Signing & Capabilities tab), not just the entitlements file.

3. **HTTP blocked:** Verify Info.plist has NSAppTransportSecurity and was actually compiled into the app bundle (check DerivedData after build).

4. **SharedStore changes not persisting:** The `@Published` properties auto-save on `didSet`. If adding new properties, follow the same pattern or they won't persist.

5. **Import Combine required:** SharedStore uses `@Published` and `ObservableObject` from Combine framework, not just SwiftUI.

6. **Shared code duplication:** The MailExtension has copies of shared Swift files. When modifying SharedStore, OllamaService, EmailAction, or OllamaModels, update both copies.

## File Organization

```
MailFilterWithOllama/
├── MailFilterWithOllama/          # Main app target
│   ├── Shared/                    # Data layer (SharedStore)
│   ├── Services/                  # Network layer (OllamaService)
│   ├── Models/                    # EmailAction, OllamaModels
│   ├── Views/                     # SwiftUI views
│   ├── Info.plist                 # Custom plist with ATS settings
│   └── MailFilterWithOllama.entitlements
│
└── MailExtension/                 # Mail extension target
    ├── MailExtension.swift        # Principal class (MEExtension)
    ├── MessageActionHandler.swift # Email classification handler
    ├── SharedStore.swift          # Copy of shared data layer
    ├── OllamaService.swift        # Copy of network layer
    ├── EmailAction.swift          # Copy of action enum
    ├── OllamaModels.swift         # Copy of API models
    ├── Info.plist                 # Extension metadata
    └── MailExtension.entitlements
```

## Testing Workflow

Since this is a Mail extension:
1. Build in Xcode
2. Run the main app to configure settings
3. Test Ollama connection with "Test Connection" button
4. Use "Evaluate Now" to test classification with sample emails
5. Check Action Log tab to verify results

Mail.app integration testing requires:
- Enabling the extension in Mail.app preferences (Mail > Settings > Extensions)
- Mail.app restart after installation
- Real emails in Mail.app to trigger handlers
- Enable dry-run mode first to test safely
