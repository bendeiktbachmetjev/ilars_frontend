# ilars_frontend — the iLARS patient app

> This is a public repo. Never put here: keys, passwords, internal service addresses, people's names, patient data,
> internal decisions.

## What this is

A mobile app for patients after rectal surgery. Flutter, iOS and Android.
The patient signs in with a code, fills in daily, weekly and monthly questionnaires, sees his own answers in a diary,
gets reminders and general recovery advice. Languages: Lithuanian (the default, whatever the phone's language is),
English and Russian (the patient's choice in the profile).

The data goes to the iLARS server (a separate private repo). The web version of the same patient flow and the doctor
portal are in another private repo. Project-wide docs live in the sibling private repo `ilars`. In the cloud, select it
together with this repo when you need them.

## Where things are

- `frontend/` — the app itself (package `lars_app`). Run every command from this folder.
  - `lib/main.dart` — entry point. `lib/config.dart` — the server address; set with `--dart-define=API_BASE_URL=…`.
  - `lib/screens/` — screens: dashboard, diary, questionnaires, recommendations, profile.
  - `lib/services/` — API, notifications, steps (package `health`).
  - `lib/l10n/` — texts: `app_en.arb` (the template), `app_lt.arb`, `app_ru.arb`. The `app_localizations*.dart` files
    are generated.
  - `lib/content/recommendations/` — advice texts. `lib/theme/`, `lib/widgets/`.
  - `test/` — tests. `tool/store_captures_test.dart` — store pictures drawn with invented data.
  - `tool/exercises/render.py` — makes the pictures of the exercise animations (Blender); never edit them by hand.
  - `store/`, `play_store/` — store material. `PLAY_STORE_PUBLISHING.md`, `APP_STORE_ROUTING.md`,
    `LOCALIZATION_SETUP.md` — notes.
- `codemagic.yaml` — the iOS App Store build in Codemagic (a cloud build service). Started by hand, not by a push.
- The root holds old notes from the project's start (`api_spec.md`, `flow.md`, `instructions.md`, `backend_steps.md`,
  `Dockerfile`). They are out of date; the code is the truth.

## How to run and test

```sh
cd frontend
flutter pub get
flutter gen-l10n       # after editing .arb files: regenerate app_localizations*.dart
flutter analyze
flutter test
flutter test tool/store_captures_test.dart   # store pictures
```

- Flutter 3.38 or newer (Codemagic builds with 3.41.2).
- A new text goes into `app_en.arb` first, then into `app_lt.arb` and `app_ru.arb`.
- Check animations without an iOS build. A throwaway test draws the frames into one PNG: the widget inside a
  `RepaintBoundary`, `tester.pump(step)`, each frame via `toImage` inside `tester.runAsync`, a grid of frames, one file
  in a temporary folder. Look at the PNG, then delete the test.
- The exercise figures move as long as their card is open, so `pumpAndSettle` never returns.
  Screen tests use the `settle()` helper (12 steps of 100 ms).

## Rules

- `dart format` only on files you created. The existing code is not in that style: formatting a whole folder adds noise
  to other files. In existing files, edit by hand in their style.
- Do not change the iOS project files (the Runner scheme in Release, `SUPPORTED_PLATFORMS = iphoneos`) without asking.
  A simulator build is made in a temporary copy of the project, not in the repo.
- Every store upload needs a new build number in `pubspec.yaml` (`version: x.y.z+N`).
- Signing keys, `key.properties` and certificates never go into git.
- The app gives no personal medical advice. Advice that is the same for everyone is fine. A feature that interprets one
  patient's scores or tells him what to do is not built or released without the owner's explicit decision. Ask before
  starting.
- Tests and pictures use fictional data only.
- A big feature: plan → shared base → several builders in parallel on separate files → independent review → the owner
  checks it in the simulator. Small things: just do them yourself.
- Git: one task = one branch = one PR. Merge into `main` after the owner's "yes". Git hygiene is your job.
- Files with " 2" or " 3" in the name are duplicate copies on the owner's Mac. Never commit them.
- README, code comments and commit messages: English.
- Nothing that costs money: no new cloud resources, paid services, subscriptions or sign-ups.

How to code (short):
- Think first. State your assumptions. If unclear, ask. If there is a simpler way, say so.
- Minimum code for the task. No extra features, abstractions or "future flexibility".
- Surgical changes: every changed line traces to the task. Do not touch nearby code or formatting. Mention others' dead
  code, do not delete it.
- The goal must be checkable. For a bug, first a test that catches it. Loop until the check passes.
- Saving effort is fine on mechanical work (translations, wording). Never on logic or data checks.

## In the cloud

Not available:
- iOS builds, Xcode and the simulator — they need a Mac;
- installing on the owner's phone, signing, store uploads, Codemagic;
- the Android store build — the signing key is only on the Mac;
- a server with real data.

Available:
- changing code on a branch;
- `flutter analyze`, `flutter test`, store pictures and animation checks through PNG — if the environment has Flutter;
- opening a PR that says what the owner should check on his phone.

## How to talk to the owner

These rules apply in the cloud too: the owner's personal settings on his Mac do not reach it.

- Reply to the owner in Russian, in plain everyday words. Short means few words, not rare words.
- Answer first, details after. Short sentences.
- Use a technical term only when it adds precision, with a one-line plain explanation on first use.
- Never build an explanation on jargon.
- When explaining: what it is (1–2 lines) → examples from his own work → what to do.
