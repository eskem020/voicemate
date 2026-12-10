# VoiceMate

VOICEMATE: A WEB-BASED USER-TRAINED SPEECH-TO-TEXT TRANSLATOR FOR CLEFT PALATE SPEECH

IT 415 ? Application Development and Emerging Technologies
Davao del Norte State College, Institute of Computing

## Live websites

- User application: https://voicemate-it415.vercel.app/
- Administrator dashboard: https://voicemate-admin-it415.vercel.app/

Both are deployed in Acido's Vercel team (`eskem`) and connected to this repository. Administrator credentials are provided privately.

## Source layout

- `apps/user`: Flutter user application, including speech recognition, user-trained corrections, training and progress screens.
- `apps/admin`: Flutter administrator dashboard for user records, feedback and badges.

This repository contains Acido?s separate IT415 copy. Both web clients use Firebase project `voicemate-c74ef`. The original capstone project and hosting remain separate.

## Run locally

Install a Flutter SDK with Dart 3.11.5 or later, then run the following from either `apps/user` or `apps/admin`:

```sh
flutter pub get
flutter run -d chrome
```

Build each web application separately with `flutter build web --release`; its output is in that app?s `build/web` directory. Deploy the two outputs to separate web sites and add their domains to Firebase Authentication?s authorized domains. Google sign-in requires the Google provider to be enabled.

## Firebase and administrator access

Web Firebase options are in each app?s `lib/firebase_options.dart`. Client Firebase configuration identifies the project; access is enforced by Firebase Authentication and Firestore rules. Administrator credentials are handed over privately and are not included here. The admin login uses the dedicated IT415 administrator email; it can be overridden at build time with `--dart-define=VOICEMATE_ADMIN_EMAIL=...`.

Review Firestore rules before deployment. The IT415 database and authentication accounts have been copied to the separate project. Private exports, password hashes, OAuth credentials and migration backups are excluded from this repository.

## Current limitations

Both Flutter web release builds passed on Vercel using Flutter 3.50.2. Both production URLs return HTTP 200. Initial page rendering is checked separately from authenticated feature testing; a complete feature regression test remains pending. Android/native Firebase options and platform files still refer to the upstream project and require separate registration before producing an IT415 native build. The optional Claude integration currently has an unimplemented API-key resolver; no AI service key is included. Local corrections and other features require runtime verification.

## Source provenance

Adapted from the existing project sources, preserving their supplied files:

- https://github.com/Cluelssly/CleftTune-Flutter-app (commit d5c99c9b73fcc4e9cc918034c2bf284ac310ba38)
- https://github.com/Cluelssly/clefttune_admin-main (commit d37a693b0a9781e6ed34089d7545425711627bb5)

The repository account identifies this IT415 copy?s maintainer; it does not replace the original contributors? authorship.

## Verification (10 December 2026)

Run `flutter test` from each application folder. The current suite has six user tests and one administrator test, covering responsive landing content, navigation into sign-in, recognition-confidence filtering, text similarity, preserving text when cloud correction is unavailable, learning/removing whole-word corrections, and administrator empty-password validation. All seven passed locally.

Separate live Firebase REST checks passed 25 checks for user/admin password sign-in, owner/admin record access, correction and notification persistence, translation/training records, feedback and temporary-record cleanup. These checks do not measure speech recognition accuracy.

The live user website was checked in Chrome with a designated test account. Translation, training, history, cloud, notifications, progress and rating pages rendered. A correction was saved through the UI and remained visible after a page reload; sign-in also persisted. Live microphone recognition, a recorded training session and administrator dashboard browser checks remain pending. Claude cloud correction and Azure pronunciation assessment are not configured; local learned corrections are tested separately.
