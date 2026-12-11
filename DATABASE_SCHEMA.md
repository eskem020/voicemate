# VoiceMate database schema and setup

VoiceMate uses Firebase Authentication for identities and Cloud Firestore for application records. Firestore is a document database: the collections below describe the data used by the deployed Flutter clients, rather than SQL tables. A document can contain only the fields needed for its workflow; older imported records may omit newer fields.

This document contains field names and types, not user records, password hashes, credentials or a database export.

## Identity and ownership

- Authentication identities have a Firebase UID, email, provider information and an email-verification state managed by Firebase Authentication.
- `users/{uid}` uses the same UID as Authentication. Top-level speech and feedback records refer to this UID through `userId`; training records use `user_id`.
- The IT415 administrator is identified by the dedicated administrator UID in the rules and audit helpers. The administrator sign-in email is configurable with `VOICEMATE_ADMIN_EMAIL`.
- New regular users register themselves through email/password or Google sign-in. Email accounts verify their address before full account access. Password recovery is handled by Firebase Authentication.

## Top-level collections

| Path | Important fields and types | Purpose |
| --- | --- | --- |
| `users/{uid}` | `name`, `email`: string; `createdAt`, `lastTrainedAt`, `lastSynced`: timestamp; `sessionCount`, `patternCount`, `wordsAdded`, `level`, `trainingStreak`, `streak`, `longestStreak`, `translationCount`, `correctionCount`: number; `trainingProgress`, `trainedHours`, storage-size fields: number; `lastTrainingDay`: `YYYY-MM-DD` string; `training`, `badgeProgress`: map | User profile, cached counts and practice summaries. `trainedHours` is a session-based practice estimate. |
| `translations/{id}` | `userId`, `text`: string; `time`: timestamp; additional recognition/source fields where supplied | Saved recognized speech segments shown in History. |
| `training_sessions/{id}` | `session_id`, `user_id`: string; `training_level`: number; `accuracy_level`: number; `createdAt`: timestamp | Saved practice sessions. `accuracy_level` stores the session's estimated speech-clarity feedback, separately from progress. |
| `progress/{uid}` | `progress_id`, `user_id`: string; `current_level`, `total_points`, `completed_tasks`, `streak_days`: number; `last_activity`: timestamp | Practice summary maintained by the training screen. Badge progression also uses the profile and records described below. |
| `feedback/{id}` | `userId`: string; `rating`: integer 0-5; `message`: string; `createdAt`: timestamp | User ratings/comments reviewed by administrators. Older imports may use the UID as document ID. |
| `badges/{id}` | `badge_id`, `badge_name`, `badge_description`, `emoji`: string; `min_level`, `required_taskcount`, `color`: number; `tasks`: string array; `task_defs`: map array; `created_at`: timestamp | Administrator-managed tiers and machine-checkable practice tasks. |
| `notifications/{id}` | title/body/message and type: string; `userId`, `userName`, `userEmail`: string when relevant; `isRead`, `read`: boolean; timestamp fields; `details`: map; `auditLogId`: string for linked events | Administrator notification feed. |
| `admin_meta/notifications` | Notification bookkeeping fields maintained by the administrator client | Supports administrator notification initialization/tracking. |
| `activity_logs/{eventId}` | `userId`, `userName`, `userEmail`, `userRole`, `action`, `module`, `description`, `recordId`, `status`, `notificationId`: string; `createdAt`: timestamp; `searchTokens`: string array | Read-only activity/event records. `status` is `success`, `failure` or `info`. |

## User subcollections

| Path | Important fields and types | Purpose |
| --- | --- | --- |
| `users/{uid}/corrections/{heardWord}` | `wrong`, `correct`, `source`: string; `updatedAt`: timestamp | User-taught whole-word replacements. Current writes use `source: user`. |
| `users/{uid}/notifications/{id}` | `title`, `body`, `type` and optional category fields: string; `timestamp`, `createdAt`, `time`: timestamp; `isRead`, `read`: boolean; `auditLogId`: string when linked | Role-specific user activity alerts and unread badges. |
| `users/{uid}/devices/{deviceId}` | `name`, `platform`, `deviceId`: string; `lastSeen`: timestamp; `isActive`: boolean | Browser/device session information displayed in Cloud. |
| `users/{uid}/badgeRecords/{badgeId}` | `badgeId`, `badgeName`, `emoji`: string; `minLevel`, `totalTasks`, `levelAtUpdate`, `streakAtUpdate`: number; `completedTasks`: integer array; `isEarned`: boolean; update timestamps | Per-badge task and earned-state records. |
| `users/{uid}/records/progress` | Current/highest level, current/longest streak, earned-badge summaries and update timestamps | Automatically maintained progress summary. |
| `users/{uid}/userdata/{id}` | Optional legacy/imported user-owned fields | Included in the Cloud client's additional-data accounting. The current core workflows use the explicit paths above. |

## Rules, indexes and event integration

- Authoritative deployed rules source: [`apps/user/firestore.rules`](apps/user/firestore.rules). The administrator project contains the matching rules copy.
- Index configuration: [`apps/user/firestore.indexes.json`](apps/user/firestore.indexes.json), with the matching administrator copy.
- Verified regular users access their own records. The dedicated administrator can review the records permitted by the rules. Badge management is restricted to the administrator.
- Activity-log creation validates the actor and supported event fields. Log updates and deletion are denied through client rules. Administrators have log read access.
- Client instrumentation appends events. Relevant notifications can share the event ID and contain `auditLogId`; the log's `notificationId` points to that notification. Where a batch is supplied, the related writes commit together. Some post-action logging uses a best-effort path, as documented in the audit helper.
- Timestamps written by current workflows use Firestore server timestamps. Displayed audit times and training-day boundaries use Manila time.

## Initialize a separate Firebase deployment

1. Create a Firebase project and the default Cloud Firestore database. Enable Email/Password and Google providers in Authentication.
2. Register the web and Android clients. Generate project-specific Firebase options and the Android `google-services.json`; register the release certificate fingerprints for native Google sign-in. Add the hosted web domains to Authentication's authorized domains.
3. Provision the dedicated administrator identity using owner-controlled Firebase tools. Match that identity's UID in both rule files and audit helpers, and set the administrator sign-in email for the administrator build. Supply its password separately.
4. From `apps/user`, deploy the checked-in rules/index configuration to your intended project: `firebase deploy --only firestore:rules,firestore:indexes --project YOUR_PROJECT_ID`. Review the existing `firebase.json` and `.firebaserc` before choosing a project.
5. Wait for indexes to become ready. Open the administrator site and configure the badge tiers and task definitions through Badges. Regular users then register and verify email through the user app.
6. Exercise real workflows to create profiles, corrections, speech captures, sessions, notifications and activity logs. Collections are created as records are written; an empty SQL import is unnecessary.

The current IT415 deployment is already configured. Its private migration backups are separate from this public repository. The original capstone Firebase project remains separate.

## Implementation references

- Profiles/authentication: `apps/user/lib/premium.dart`, `email_verification.dart`, `profile.dart`.
- Corrections and counts: `apps/user/lib/progress_metrics.dart`, `nlp_service.dart`, `cloud.dart`.
- Speech and training: `apps/user/lib/main.dart`, `phonetic.dart`.
- Notifications/audit: both clients' `audit_service.dart` and `notifications.dart`; administrator `activity_logs.dart`.
- Badge configuration and administration: `apps/admin/lib/main.dart`.
