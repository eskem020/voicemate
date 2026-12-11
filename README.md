# VoiceMate

VOICEMATE: A WEB-BASED USER-TRAINED SPEECH-TO-TEXT TRANSLATOR FOR CLEFT PALATE SPEECH

IT 415 - Application Development and Emerging Technologies
Davao del Norte State College, Institute of Computing

## Live websites

- Public product showcase: https://voicemate-showcase-it415.vercel.app/
- User application: https://voicemate-it415.vercel.app/
- Administrator dashboard: https://voicemate-admin-it415.vercel.app/

These websites are deployed in Acido's Vercel team (`eskem`) and connected to this repository. Administrator credentials are provided privately.

## Source layout

- `apps/user`: Flutter user application, including speech recognition, user-trained corrections, training and progress screens.
- `apps/admin`: Flutter administrator dashboard for user records, feedback and badges.
- `apps/showcase`: responsive static product showcase, screenshots, walkthrough and download links.

This repository contains Acido's separate IT415 copy. Both web clients use Firebase project `voicemate-c74ef`. The original capstone project and hosting remain separate.

## Run locally

Install a Flutter SDK with Dart 3.11.5 or later, then run the following from either `apps/user` or `apps/admin`:

```sh
flutter pub get
flutter run -d chrome
```

Build each web application separately with `flutter build web --release`; its output is in that app's `build/web` directory. Deploy the two outputs to separate web sites and add their domains to Firebase Authentication's authorized domains. Google sign-in requires the Google provider to be enabled.

## Firebase and administrator access

Collection paths, field types, ownership, index references and setup steps are documented in [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md).

Web Firebase options are in each app's `lib/firebase_options.dart`. Client Firebase configuration identifies the project; access is enforced by Firebase Authentication and Firestore rules. Administrator credentials are handed over privately and are not included here. The admin login uses the dedicated IT415 administrator email; it can be overridden at build time with `--dart-define=VOICEMATE_ADMIN_EMAIL=...`.

Review Firestore rules before deployment. The IT415 database and authentication accounts have been copied to the separate project. Private exports, password hashes, OAuth credentials and migration backups are excluded from this repository.

## Current limitations

Both Flutter web applications are deployed. Tested core workflows include actual registration and email verification, password recovery and new-password sign-in, microphone/training on Android, learned corrections, saved History, Cloud, Progress, notifications and administrator navigation/search. The separate product showcase passed 24 live interaction/responsive checks and 19 live download/media checks, including real video playback and chapter seeking.

The user Android app targets the separate IT415 Firebase project and uses a registered release signing certificate. iOS and administrator native targets are not configured for IT415. Optional Claude cloud correction and Azure pronunciation assessment are not configured; learned word replacements and estimated practice feedback are documented separately. Destructive account/data actions were not performed for the showcase capture.

## Source provenance

Adapted from the existing project sources, preserving their supplied files:

- https://github.com/Cluelssly/CleftTune-Flutter-app (commit d5c99c9b73fcc4e9cc918034c2bf284ac310ba38)
- https://github.com/Cluelssly/clefttune_admin-main (commit d37a693b0a9781e6ed34089d7545425711627bb5)

The repository account identifies this IT415 copy?s maintainer; it does not replace the original contributors? authorship.

## Verification (10 December 2026)

Run `flutter test` from each application folder. The suites cover responsive layouts and navigation, speech-text comparison, local corrections, cloud counts, training progress, email-verification access, audit search and administrator validation. The latest targeted email-validation regression run passed both plus-alias acceptance and malformed-address rejection checks.

Separate live Firebase REST checks passed 25 checks for user/admin password sign-in, owner/admin record access, correction and notification persistence, translation/training records, feedback and temporary-record cleanup. These checks do not measure speech recognition accuracy.

The live user website was checked in Chrome with a designated test account. Translation, training, history, cloud, notifications, progress and rating pages rendered. A correction was saved through the UI and remained visible after a page reload; sign-in also persisted. Actual microphone input and training were verified on Android. The live administrator website was also inspected in Chrome: all seven management modules rendered, user search and profile details worked, ranking tabs switched, and audit search/module filters returned the saved phone events. The badge form and notifications drawer were inspected without submitting a badge or deleting records. Claude cloud correction and Azure pronunciation assessment are not configured; local learned corrections are tested separately.

## Registration email verification

Regular users must verify their Firebase Authentication email before accessing the main application. New registrations and returning unverified accounts see the verification screen, which automatically sends an email, offers a resend after a 60-second cooldown and refreshes the user and ID token after verification. Profiles are initialized after verification; existing profiles are preserved. Google users whose provider has already verified their email can proceed.

Deploy the matching `firestore.rules` file to `voicemate-c74ef`: protected account records require the trusted `email_verified` token claim. The dedicated administrator UID retains admin-site access. Do not use a Firestore profile field to grant verification. Both app folders contain the same rules for this shared project.

The action link uses Firebase Authentication's hosted handler and returns to the user website. Firebase validates action codes and rejects invalid, expired or consumed codes. Actual email receipt and verification must be checked with an accessible test mailbox; `.example` accounts cannot complete the email flow. Existing unverified test accounts will now be blocked intentionally.

The Firebase configuration API currently rejects verification-template changes with `EMAIL_TEMPLATE_UPDATE_NOT_ALLOWED`. The standard Firebase verification-email template remains in use; a custom logo/HTML email is not claimed as complete. The application verification screen uses VoiceMate branding.

Verification regression tests cover unverified access blocking, one initial send, persisted resend cooldown, refusal to unlock before confirmation, retry after a failed send, verified completion and narrow-screen sign-out. These extend the user suite to twelve passing tests.


## Activity logs (11 December 2026)

The administrator sidebar includes **Activity Logs**. Events show the actor, role, module, action, status and server time in Manila. Search uses case-insensitive word/phrase prefixes of 2?48 characters; combine it with module, role and status filters. Results update live and paginate in groups of 50. Open a row for details. Earlier activity is not backfilled.

User hooks cover registration/sign-in/sign-out, verification requests/confirmation, translation saves and history deletion, learned corrections/reset, training notifications, profile changes, account-deletion requests, feedback, progress events and cloud synchronization. Admin hooks cover sign-in, badge changes and user-data deletion. Account-deletion requests are logged before deleting the identity; they do not assert that deletion completed. Signed-out failed logins are not recorded as authenticated user events.

Deploy both the shared `firestore.rules` and `firestore.indexes.json`. Only the designated administrator can read `activity_logs`. Rules validate the authenticated actor, role, action/module and server timestamp; all application updates/deletes of existing logs are denied, including admin requests. Relevant notifications share an atomic batch and event ID with their log. Admin badge changes, audit events and notifications also commit atomically.

This is application instrumentation, not an independent server trigger or blockchain. Most user actions and bulk user-data deletion record the event after the business operation; network loss between them can leave an event missing. Privileged Firebase/IAM operations and older clients bypass these hooks. Rules prevent app-level editing but do not remove project owners' administrative powers. Logs contain action labels and record IDs rather than copies of speech, passwords or feedback content.

Audit search and responsive admin-screen tests supplement the existing verification tests. Live Firebase checks exercise actor/role/timestamp forgery, admin-only reads, append-only writes, notification linking and every search/filter combination. The Firebase verification email was received and its link successfully verified an actual test mailbox; the standard email-template branding limitation above remains.


## Consistent progress and cloud counts

Saving a learned correction from Translate or Training now uses the same Firestore transaction: it saves the correction, counts a newly taught word once and records that day's practice. Editing an existing correction does not award another word. Repeated deletion is safe and cannot make the correction counter negative. Words Added is a lifetime teaching counter; deleting a correction does not remove that historical achievement. Existing older counters are preserved without inventing past practice days.

Training streaks use Manila calendar days across devices. Multiple practices on one day count once; practicing the next day extends the streak, while a gap starts a new streak. The current streak expires after a missed day; the longest streak remains. Profile displays the shared persisted badge-task level used by Progress, instead of a separate XP formula. Progress calculates and publishes that task level when its badge catalog loads.

Cloud reloads actual account records on every entry and listens for later translation/correction changes. It no longer treats a device's old synced flag as permanently current. Counts include only the signed-in user's records. Browser devices are identified as web browsers.

Regression tests cover Manila midnight, repeated same-day practice, consecutive days, missed days, correction create/edit/delete, preserving lifetime achievements, and live Cloud additions/deletions with an old cached synced flag.


## Android application

`apps/user` is also the Flutter Android client. Its package/application ID is `app.voicemate.it415`, its label is VoiceMate, and both `lib/firebase_options.dart` and `android/app/google-services.json` target `voicemate-c74ef`. The web client continues using that project's existing web registration. The Android ID is separate from the upstream application.

The release signing certificate's SHA-1 and SHA-256 are registered with the destination Firebase Android app. Keep the corresponding keystore and its passwords privately: updates to this APK must use the same signing key. These files and `android/key.properties` are ignored by Git.

For a signed build, create `apps/user/android/key.properties` locally:

```properties
storeFile=/absolute/path/to/private-release.jks
storePassword=YOUR_PRIVATE_STORE_PASSWORD
keyAlias=YOUR_PRIVATE_KEY_ALIAS
keyPassword=YOUR_PRIVATE_KEY_PASSWORD
```

Use JDK 17, Gradle 9.3.1, Android Gradle Plugin 9.1.1, Android SDK 36 and NDK 28.2.13676358 with Flutter 3.50.2. These satisfy the [Flutter Android build-tool minimums](https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions); the Gradle wrapper includes the official distribution SHA-256 checksum. Configure the local SDK paths in `android/local.properties`, then run `flutter pub get` and `flutter build apk --release` from `apps/user`. The APK is produced at `build/app/outputs/flutter-apk/app-release.apk`. Release signing uses the private configuration rather than the debug key. Without private signing material, use a debug build for local development; do not distribute an unsigned release.

Android declares internet, microphone, speech-recognition service visibility and Bluetooth headset permissions. The user must grant applicable runtime permissions on the device. Use an available Android speech-recognition service; actual microphone behavior and Google sign-in were checked on the installed release app. Email/password verification uses the same accounts and server-side verified-email gate as the web client. A compiled APK alone does not prove those physical-device tests passed.


Android release verification: version 1.0.0+1 compiled successfully as a signed universal APK for ARMv7, ARM64 and x86-64. Static checks confirmed the application ID, VoiceMate label, microphone/internet permissions, packaged Flutter code/assets, non-debuggable release flag and the registered release certificate. Physical-device installation and speech/training checks subsequently passed as described below; native Google sign-in also passed.


## Physical Android checks

On the signed Android app, the verified test account signed in, actual spoken input appeared in History, a training session was saved, and a correction was taught through the UI. Firebase and the native screens agreed on two completed sessions, one learned correction, one word added, a one-day streak and four saved translation segments. Cloud refreshed the record counts and notifications could be marked read without restarting the app.

The phone test exposed a completion-message bug: training progress (0.3%) was labeled as accuracy. The notification now uses the completed session's estimated speech-clarity score and explicitly labels it as estimated clarity. Training progress, recognition similarity and clarity are separate metrics. These checks demonstrate application behavior, not clinical speech-assessment accuracy. Native Google sign-in passed: Firebase confirmed the Google provider and verified email, and the separate account did not expose the email test account's History.


Profile and Training summary percentages are labeled Progress to match their stored training-progress value. Their legacy time counter is labeled Est. time: it is a session-based estimate, not a measured recording duration. The analysis panel and completion notification separately identify estimated speech clarity.


## Latest account workflow verification

The live IT415 user app accepted an actual demo registration using a plus-addressed Gmail alias. The owner received and verified the email; Firebase confirmed `emailVerified`, and the same demo account signed in and reached Translate. The existing verified test account also completed password recovery: its owner changed the password privately, and the updated password passed Firebase and live web sign-in.

A real correction save (`watre` to `water`) changed the unread badge from zero to one while Translate remained open, without reload or navigation. Read all then cleared the unread count, and the Words filter displayed both learned-word events. The latest test account has four speech segments and two learned corrections; screenshots from earlier physical-device tests reflect their state at capture time.

Version 1.0.1+2 shares email validation between sign-up and recovery and accepts valid plus aliases. Both targeted validation regression tests passed. The signed universal Android APK was rebuilt, its release signature and package/assets checked, and version 1.0.1 installed on the Infinix test phone. The full native microphone/training and Google sign-in workflow tests were performed on version 1.0.0.


## Product showcase

The showcase is a static HTML/CSS/JavaScript site in `apps/showcase/public`, using local VoiceMate branding, fonts and real web/Android/admin screenshots. It includes a keyboard-accessible feature tour and screenshot viewer, chapter navigation for the English walkthrough, requirements, installation steps, team information and support links.

For a local preview with the same download redirects, run `python apps/showcase/serve.py --port 8000`. Vercel uses `apps/showcase` as the project root and `public` as its output, with no package installation or application build required. Download and video routes redirect to the public `it415-v1.0.1` GitHub release assets. No evaluator passwords, migration exports or signing keys are included.
