# Beba + Mo — simple iPhone widget

A native SwiftUI app with a medium WidgetKit widget. Arabic/English switch, soft cream colours, six moods and a message of up to 160 characters. Each phone displays the other person’s latest status. No subscriptions, external SDKs, AI service or separate backend.

## What has and has not been checked

The source, project references, property lists, entitlements, asset metadata and archive contents were checked in the creation environment. This environment has no Apple SDK, Swift compiler or Xcode, so the app has **not** been compiled, installed, signed, tested against iCloud or uploaded to TestFlight. The first Xcode build and two-device tests below are required. This is a source project, not an installable IPA or a live TestFlight invitation.

## 1. Open on your Mac

1. Extract the ZIP and open `BebaMo.xcodeproj`.
2. Use a current Xcode version that supports the iOS version on your phones. The source deployment target is iOS 17 or later.
3. Open Xcode → Settings → Accounts and sign in to the Apple account with your active Developer membership.
4. Select the blue project icon, then the **BebaMo** target → Signing & Capabilities. Enable automatic signing and select your paid team.
5. Repeat for the **BebaMoWidget** target. Both must use the same team.
6. The default app identifier is `com.mohamed.bebamo`. If it is unavailable, change `APP_IDENTIFIER` in `Config.xcconfig` to a unique reverse-domain identifier. The widget, iCloud container and App Group derive from it. Do this before creating your real board; changing it later creates a separate app/data space.

## 2. Register the shared capabilities

Both targets need the **same** iCloud container and App Group. Entitlements are included, but your Apple account must register these resources.

In Signing & Capabilities for both targets:

- **iCloud:** enable CloudKit and create/select `iCloud.com.mohamed.bebamo` (or your changed identifier).
- **App Groups:** create/select `group.com.mohamed.bebamo` (or your changed identifier).
- If Xcode offers to fix or register signing resources, allow it. Do not enable publicly readable CloudKit data.
- Keep both targets’ bundle identifiers distinct: app `com.mohamed.bebamo`, widget `com.mohamed.bebamo.widget`.
- Do not set the CloudKit environment to Development manually for a distribution build. Let Xcode signing select the appropriate environment.

## 3. First device run and iCloud schema

1. Connect your iPhone to the Mac and enable Developer Mode if iOS requests it.
2. Choose the **BebaMo** scheme and your iPhone, then press Run.
3. Make sure you are signed in to iCloud on the phone.
4. Select **Mo**, tap **Create our board**, choose a mood and save a message. Creating the board initializes all fields needed by both people.
5. Tap **Invite / manage partner** once. This creates the private CloudKit share. For testing invitations, send it only to the other person’s iCloud Apple account. Keep access invite-only, with editing permission.
6. Open https://icloud.developer.apple.com/ and select your container. In Development, confirm record type `CoupleBoard` has these fields:
   - `ownerPerson` (String)
   - `moMood`, `moMessage`, `bebaMood`, `bebaMessage` (String)
   - `moDate`, `bebaDate` (Date/Time)
7. Deploy the schema to **Production** before using TestFlight. TestFlight uses Production, while Xcode development runs normally use Development. Deploying the schema does not copy your messages or invitations.

## 4. Upload to TestFlight

1. At https://appstoreconnect.apple.com/ create a new iOS app, name **Beba + Mo** (or an available name), primary language English, choose your registered app bundle ID and a unique SKU such as `bebamo-private-01`.
2. In Xcode select the BebaMo scheme and **Any iOS Device (arm64)**, then Product → Archive.
3. Organizer → Validate App, then Distribute App → App Store Connect → Upload. Use a normal TestFlight-capable upload, not an internal-testing-only build if you want to invite Beba externally.
4. After processing, open the app’s TestFlight tab in App Store Connect. Complete any requested beta information, contact details and export-compliance questions accurately.
5. Add yourself as an internal tester if your App Store Connect role allows it.
6. Create an **external** tester group and invite Beba’s email. Apple may require beta review before the first external build can be used. Beba does not need a paid developer membership or access to your developer account.
7. Install Apple’s TestFlight app on both iPhones and accept the invitations.
8. Builds expire after 90 days. Increment `CURRENT_PROJECT_VERSION` in Config.xcconfig before uploading a replacement build. TestFlight is beta distribution, not a permanent release channel.

Suggested beta description:
“Beba + Mo is a private two-person mood and short-message board with an iPhone Home Screen widget. Uses iCloud sharing. Select Mo or Beba, create a board on one iCloud account, and invite the other account with edit access. The invitee opens the private iCloud invitation. No separate app login or purchased features.”

## 5. Connect the TestFlight versions

1. Both phones must run the same TestFlight version and use **different iCloud accounts**.
2. Mo creates the Production board and sends a **new** iCloud invitation to Beba. Debug and Release builds use separate local board/status caches so the development invitation is not reused. An existing home-screen widget may need removing and adding again after reinstall.
3. Beba opens the invitation after installing the app. If it does not hand off to the app, paste the invitation URL in the app’s Join field. The app assigns the invitee the name opposite the creator automatically.
4. Beba should **join**, not create a second board.
5. Each sends a mood/message once and pulls down in the other app to refresh.
6. On each Home Screen: long press → Edit → Add Widget → Beba + Mo → choose medium → Add Widget.

The widget requests a refresh after about 30 minutes. **iOS may refresh it later.** App saves and app refreshes request a local widget reload. There is no push-notification backend in this simple version; remote updates are not instant. Open the app and pull down to fetch the latest status. The timestamp always describes the status date, not a guaranteed live connection. An iCloud-slash icon means a widget fetch failed and cached content may be showing.

## 6. Two-phone checks before relying on it

- Mo sends each mood and a message; Beba refreshes and sees them. Repeat Beba → Mo.
- Send on both phones almost simultaneously. Confirm both people's fields survive: writes use changed-keys saving.
- Check a 160-character Arabic message, mixed Arabic/English and emoji. The app shows the full message; the widget displays up to two lines.
- Switch Arabic/English on each phone and confirm right-to-left layout and widget labels.
- Test the invitation while the other app is closed and while it is already open.
- Confirm the widget opens the app when tapped, and updates eventually while the app is not foregrounded.
- Turn on airplane mode. A failed send must show an error, not “saved.” Draft text should remain in the current open app. Drafts are not guaranteed to survive closing/restarting the app.
- Check creation without an iCloud sign-in produces a useful error.
- Verify invite-only sharing; an unrelated account without an invitation should not be able to access the board.

## Data and privacy

Messages/moods are stored in the owner’s private CloudKit record and shared with the invited partner. A local cache lives in the app’s shared container so the widget can display it. There are no analytics, advertisements, public database queries or third-party network SDKs. Both invited participants have edit permission over the shared board; the app interface separates their fields, not a server-side per-field permission policy. Invite only your partner.

Full message text is visible on the Home Screen. The owner can manage/revoke sharing through “Invite / manage partner.” Revocation cannot retract content already cached on the partner’s phone. Delete the app and widget to remove local data; delete the owner’s board/zone using CloudKit Console to remove the cloud copy. Local app deletion alone does not delete CloudKit data. No account-deletion UI is included because there are no app accounts beyond iCloud; this private beta does not yet implement an in-app cloud-data deletion flow.

The privacy manifest declares App Group UserDefaults access. Its empty collection list reflects that this project has no developer-operated collection or analytics; review Apple’s privacy disclosures for your distribution and any future backend changes.

## Files

- `App/`: app interface, model, CloudKit invitation handling.
- `Shared/`: moods, cache, translations, CloudKit access, privacy manifest.
- `Widget/`: medium widget, timeline provider and widget entitlements.
- `Config.xcconfig`: identifiers and version numbers.
- `scripts/check_project.py`: portable project structure check (not a Swift compiler).
- `scripts/check_on_mac.sh`: runs Xcode project listing and a simulator build without signing.

No package manager is required. Build and link frameworks are supplied by Apple’s SDK.

## Official references

- Widget refresh: https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date
- CloudKit sharing: https://developer.apple.com/documentation/cloudkit/sharing-cloudkit-data-with-other-icloud-users
- Production schema: https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema
- TestFlight: https://developer.apple.com/testflight/
