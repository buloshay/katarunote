# KataruNote（語るノート）— App Privacy, Export Compliance & App Review Notes

---

## 1. App Store Connect Privacy Nutrition Label

Because **KataruNote (`語るノート`)** is **100% offline**, includes **zero third-party SDKs**, makes **zero external network calls**, and requires **no user account or login**, configure App Store Connect → **App Privacy** as follows:

1. **Do you or your third-party partners collect data from this app?**
   → **No, we do not collect data from this app.**
2. **Resulting App Store Badge**: **データ収集なし / Data Not Collected**
3. **Tracking (`NSPrivacyTracking`)**: `false` — App Tracking Transparency (ATT) prompt is not required and not presented.

---

## 2. Privacy Manifest (`PrivacyInfo.xcprivacy`) & Entitlements Audit Matrix

Both shipped targets (`KataruNote` and `KataruNoteWidgets`) embed `Resources/PrivacyInfo.xcprivacy` (configured in `project.yml`) and declare matching App Group entitlements (`group.jp.katarunote.shared`).

| Target | Entitlements / Manifest | `NSPrivacyTracking` | Collected Data | Required Reason APIs | Code Verification |
|---|---|---|---|---|---|
| `KataruNote` (`jp.katarunote.app`) | `Config/KataruNote.entitlements` + `Resources/PrivacyInfo.xcprivacy` | `false` | `[]` | `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`, `1C8F.1`) | `SharedWidgetStore` (`Sources/Shared/SharedWidgetModels.swift`) reads/writes minimal daily study summary snapshots via `UserDefaults(suiteName: "group.jp.katarunote.shared")` (with `.standard` fallback). |
| `KataruNote` (`jp.katarunote.app`) | `Resources/PrivacyInfo.xcprivacy` | `false` | `[]` | `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`) | `PDFStudyDocumentEngine.swift` (`ensureCachedTextbookPDF`) inspects local app-cache textbook PDF attributes via `FileManager.default.attributesOfItem(atPath:)`. |
| `KataruNoteWidgets` (`jp.katarunote.app.widgets`) | `Config/KataruNoteWidgets.entitlements` + `Resources/PrivacyInfo.xcprivacy` | `false` | `[]` | `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`, `1C8F.1`) | `KataruTimelineProvider` (`WidgetExtension/KataruNoteWidgets.swift`) reads `SharedWidgetStore.load()` for Small / Medium / Large widgets. |

### Requested Permissions (`Config/KataruNote-Info.plist`)
- **`NSMicrophoneUsageDescription`**: Requested **only** when the user actively taps to start a 60-second Oral Teach-Back session (`OralTeachBackStudioView`).
- **`NSSpeechRecognitionUsageDescription`**: Requested **only** alongside microphone capture in the 60-second Oral Teach-Back session, prioritizing on-device speech recognition (`req.requiresOnDeviceRecognition = true` when supported in `SimulatorSafeSpeechCoachingService.swift`).
- **No other sensitive permissions**: No Camera, Photo Library, Location, Contacts, HealthKit, Bluetooth, or Push Notifications are requested.

---

## 3. Export Compliance (`ITSAppUsesNonExemptEncryption`)

- `Config/KataruNote-Info.plist` and `project.yml` set `ITSAppUsesNonExemptEncryption = false`.
- **Technical basis**: The app makes zero network connections and uses no custom encryption. JSON backup integrity verification uses a non-cryptographic **64-bit FNV-1a (`FNV-64`)** checksum (`DomainModelMappers.swift`) purely to detect accidental file truncation or corruption prior to local SwiftData restoration.

---

## 4. App Review Notes (Copy-Paste Ready — English + Concise Japanese)

```text
Thank you for reviewing KataruNote (語るノート).

1. Model & Content: 100% offline Paid Upfront (¥1,500) Japanese study app. No sign-in, no IAP/subscriptions, no ads, and zero data collection (all data stored locally in SwiftData). First-launch 3-step onboarding (tap "スキップ" to skip) opens directly to 6 preloaded disciplines and 24 concepts.
2. Microphone & Speech Recognition: Requested only when starting the 60s Oral Studio ("口述講義" / ⌘L -> "60秒口述を開始"). Prioritizes on-device recognition (requiresOnDeviceRecognition = true) and falls back gracefully to silent text practice if permissions are denied or unavailable on Simulator.
3. Core Features to Test: 2D concept graph & PencilKit ink (plus iPad 3-pane workbench "統合盤" with ⌘1-⌘5, ⌘L, ⌘Z shortcuts), Home Screen widgets (deep links katarunote://recall & katarunote://review), Siri AppIntents, MD/HTML/PDF/Anki/JSON export, FNV-64 JSON backup/restore, and legal/support sheets in Settings ("設定").

【日本語補足】買い切り（¥1,500）・完全オフライン・登録不要の学習支援アプリです。初回ガイド（「スキップ」可）後、6分野・24概念を即利用可能。マイク・音声認識は「60秒口述を開始」押下時にのみ要求し（端末内認識優先）、拒否時やシミュレータでもテキスト練習モードへ自動切替します。
```

---

## 5. App Store Connect Submission Contact Fields

- **Sign-In Required**: **Unchecked** *(No account or login exists in KataruNote)*
- **Demo Account**: **Not Applicable** *(All 6 disciplines / 24 seed concepts are immediately available locally)*
- **Review Contact**: Fill in developer legal contact name, telephone number, and active email (`support@katarunote.jp` or developer account contact) before submitting for review.
