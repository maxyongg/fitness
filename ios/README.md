# Matchday for iPhone

The phone page as an app: its own icon, full screen, opens with no signal, and no Safari
storage to lose. GitHub's Mac builds it and sends it to TestFlight, so no Mac is needed
after the one-off setup below.

## How it works

- The app shows the live page (https://maxyongg.github.io/fitness/) in a web view. It
  saves a copy each time, so it opens instantly and offline; when you come back to it, it
  checks for a newer page (a re-prescription) and swaps it in. It waits if you are
  typing, and sets you have typed survive anyway (the page keeps a draft).
- **Page changes need no new build.** Re-prescriptions, page fixes and new tabs arrive
  in the app like in Safari. A new build is only for changes in this folder.
- Links that leave the page (GitHub, Shortcuts) open in their own app.
- "Send watch data" comes back to Matchday by itself when the shortcut finishes (in
  Safari you had to tap ◀).
- The page sees `window.matchdayApp` (`{ version }`) when it runs in the app.

Files: `project.yml` (XcodeGen spec; the `.xcodeproj` is generated, not committed),
`Info.plist`, `Matchday/` (Swift, icon, colours, privacy manifest), `make_icon.py`
(draws the icon), `ci/ios.yml` (the workflow, staged here).

## Status

- **Build 1 (2026-12-16): written, not compiled yet.** Claude's cloud sessions have no
  Mac, so the first compile is the workflow's, once step 1 below is done.
- The TestFlight upload (step 6) is the part that can only be tried once the Apple
  account exists. If it fails, the log says why (it contains no secrets).

## Setup (Max)

1. **Add the workflow now** (it compiles the app without an Apple account, so mistakes
   show up while Apple reviews the enrolment): open `ios/ci/ios.yml` on github.com,
   tap **Raw**, copy everything; then
   https://github.com/maxyongg/fitness/new/main?filename=.github/workflows/ios.yml,
   paste, **Commit changes** to `main`. Actions → **ios** shows the compile (~5 min).
2. **Enrol** in the Apple Developer Program: Apple Developer app → Account → Enroll
   (individual, US$99 a year, charged in local currency). Approval can take up to 48 h.
3. **Register the app's ID**: developer.apple.com → Account → Certificates, Identifiers &
   Profiles → Identifiers → **+** → App IDs → App. Description `Matchday`, Bundle ID
   **Explicit** `com.maxyongg.matchday`, no capabilities → Register. While there, note
   your **Team ID** (Account → Membership details, 10 characters).
4. **Create the app in App Store Connect**: appstoreconnect.apple.com → Apps → **+** →
   New App. iOS; Name: anything unused on the App Store (`Matchday` is likely taken; try
   `Matchday Training`; the Home Screen still says Matchday); English; Bundle ID
   `com.maxyongg.matchday`; SKU `matchday`; Full access.
5. **Make an API key** for GitHub: App Store Connect → Users and Access → Integrations →
   App Store Connect API → Team Keys (Request Access the first time) → **+**. Name
   `GitHub`, Access **Admin** (needed to sign with Apple's cloud-managed certificate).
   Download the `.p8` (only possible once) and note the **Key ID** and the **Issuer ID**
   above the list.
6. **Give GitHub the four secrets**: github.com/maxyongg/fitness → Settings → Secrets and
   variables → Actions → New repository secret:

   | Name | Value |
   |---|---|
   | `ASC_KEY_ID` | the Key ID |
   | `ASC_ISSUER_ID` | the Issuer ID |
   | `ASC_KEY_P8` | the whole `.p8` text, `-----BEGIN PRIVATE KEY-----` to `-----END PRIVATE KEY-----` (on iPhone: rename it to `.txt` in Files to open and copy it) |
   | `APPLE_TEAM_ID` | the Team ID |

   Only ever paste these into GitHub's secret form, never into a chat.
7. **Build**: Actions → ios → Run workflow. About 10 minutes, then Apple processes the
   build (10–30 min).
8. **Install**: App Store Connect → your app → TestFlight → Internal Testing → **+** →
   a group with yourself in it, automatic distribution on. Install TestFlight from the
   App Store, then Matchday from it.
9. **First open**: the app has its own storage, so enter the GitHub token and the PIN
   again (Settings, the cog). Finish any half-logged session in Safari first. Then the
   Home Screen web app can go.

The workflow also builds on every push to `ios/` and on the 2nd of each month, because
a TestFlight build stops opening after 90 days. Turn on automatic updates for Matchday in
the TestFlight app.

**With a Mac instead** (e.g. to try a change before pushing): `brew install xcodegen`,
then in this folder `xcodegen generate && open Matchday.xcodeproj`, choose your team under
Signing & Capabilities, and Product → Archive → Distribute App.

## Next builds

- The GitHub token in the Keychain instead of the page's localStorage.
- HealthKit: read the watch's workouts, heart rate and sleep directly, replacing the
  upload shortcut. (The App ID then needs the HealthKit capability, and the archive
  must carry its entitlement.)
- A rest timer as a Live Activity (Lock Screen and Dynamic Island).
- Native widgets, App Intents and a Watch app (step 3 of the plan).
