# VoiceMate Admin - Acido IT415 copy

Flutter admin dashboard connected to the `voicemate-c74ef` Firebase project.
The web and Android Firebase options are configured in `lib/firebase_options.dart`.

## Firestore data

- `users` is read in real time. Supported fields include `name` or
  `displayName`, `email`, `level` or `userLevel`, `streak` or `currentStreak`,
  and `createdAt` or `joinedDate`.
- `feedback` is read in real time. Supported fields include `userId`,
  `userName` or `name`, `rating`, `comment`, `feedback`, or `message`, and
  `createdAt` or `date`.
- `badges` is loaded from Firestore and managed from the Badges screen.
  Documents use `badge_name`, `emoji`, `min_level`, and optional `tasks`,
  `badge_description`, and numeric `color`.

The app displays Firestore records; it does not seed demo users, feedback, or
badge tiers. Ensure the deployed Firestore security rules grant the appropriate
read access and authorized badge writes for the admin app.

## Run

```sh
flutter pub get
flutter run -d chrome
```

For Android, run `flutter run` with an Android device or emulator.

## IT415 administrator

The IT415 web build uses Acido's dedicated Firebase project and administrator account. The default login email is Acido's institutional address; it can be overridden with `--dart-define=VOICEMATE_ADMIN_EMAIL=...`. No password is stored in source. Credentials are delivered separately in the local protected handoff file.

IT415 web dashboard: https://voicemate-admin-it415.vercel.app/ . Its release build passed on Vercel. The original/main capstone hosting and Firebase project are unchanged. Native Android Firebase configuration remains from the upstream source and must be separately registered/reconfigured before producing an IT415 Android build; the current IT415 target is web.
