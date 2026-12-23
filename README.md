# Kharchify

A lightweight personal finance app for students — track expenses, monthly budgets, income, savings goals and a lend/borrow ledger in one place. Built with Flutter, Provider and Firebase.

- Email/password and Google sign-in
- Cloud sync through Firestore, with offline support
- Light & dark mode, green + lime Material 3 design
- Falls back to a local demo mode when Firebase isn't configured

## Features

**Dashboard** — greeting header, monthly budget hero card with progress bar, quick actions, top category insight, 7-day spending chart, recent transactions and an unread notification badge.

**Expenses** — add, edit and delete with category chips, search and filter, swipe-to-delete. There's also voice entry: tap the mic and say *"500 on lunch"* — amount, title and category get filled in automatically.

**Budget** — auto budget (salary + extra earnings − savings) or a fixed monthly limit, with alerts at 50% / 80% / 100% of the limit.

**Income** — occupation and monthly salary, plus a list of extra earnings like freelance work or gifts.

**Goals** — savings goals with emoji, target amount and progress bar; completing one raises a notification.

**Lend & borrow** — a small ledger for money you gave or took: outstanding totals, net position, mark entries as settled or reopen them.

**Analytics** — week / month / year views, donut chart by category, trend bars, top categories, highest spending day and daily averages.

**Notifications** — budget alerts and goal milestones, with mark-as-read.

**Profile** — edit name, switch theme, pick display currency (PKR / USD / EUR), sign out.

## Tech stack

- Flutter, Material 3, Plus Jakarta Sans
- `provider` — `AuthProvider`, `SettingsProvider`, a generic `CollectionProvider` backing the expense/goal/income/lend/notification providers
- `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`
- `speech_to_text` for voice entry, `fl_chart` for charts, `intl` for formatting, `shared_preferences` for local mode

## Getting started

```powershell
git clone https://github.com/Zuneera134/Kharchify.git
cd Kharchify
flutter pub get
flutter run -d chrome          # web
flutter run -d <device-id>     # android
```

The repo ships with working `lib/firebase_options.dart` for the Firebase project `myflutterapp-2bad8`, so it starts straight in cloud mode. If Firebase ever fails to initialize (no network, bad keys), the app quietly switches to local demo mode — accounts and data stay on the device in `SharedPreferences`. In that mode "Continue with Google" signs in a built-in demo account.

Test account for cloud mode: `kharchify.demo@gmail.com` / `Kharchify123!`

## Firebase setup

Firebase is already connected:

- Project `myflutterapp-2bad8`, apps registered for web and Android (`com.spendsmart.spendsmart_firebase`)
- Email/Password and Google sign-in enabled (Google works out of the box on `localhost`)
- Firestore `(default)` database with the rules from [`firestore.rules`](firestore.rules) — each user can only read and write their own `users/{uid}/**`

If you ever want to recreate the connection: `firebase login`, then `flutterfire configure` from the project root to regenerate `lib/firebase_options.dart` and `google-services.json`. For Google sign-in on Android, add your app's SHA-1/SHA-256 fingerprints in the Firebase console (`cd android && ./gradlew signingReport`).

Firebase Storage is not used — profile photo upload was removed, so the project stays on the free Spark plan.

## Firestore data model

```
users/{uid}                            settings document (created on first save)
  name, email, currency, themeMode,
  monthlyBudget, monthlySavings, autoBudget,
  jobTitle, salary, budgetAlerts

users/{uid}/expenses/{id}
  title, categoryId, amount, date, note, createdAt

users/{uid}/goals/{id}
  name, emoji, target, saved, createdAt

users/{uid}/incomes/{id}
  title, amount, date, createdAt

users/{uid}/lends/{id}
  type (lend | borrow), person, amount, note, date, settled, createdAt

users/{uid}/notifications/{id}
  title, body, type, read, createdAt
```

Dates are ISO-8601 strings. `lib/data/backend.dart` defines a small `Backend` interface with two implementations — `FirestoreBackend` and `LocalBackend` — so the providers work identically in cloud and demo mode.

Budget formula:

```
autoBudget ? max(0, salary + extraIncomeThisMonth − monthlySavings) : monthlyBudget
```

Budget alerts fire once per month at 50%, 80% and 100% of the limit; the first evaluation only records a baseline so existing data doesn't spam alerts on startup.

## Project structure

```
lib/
  main.dart                 entry point (bootstrap → runApp)
  app.dart                  MultiProvider, auth binding, MaterialApp, desktop frame
  firebase_options.dart     Firebase keys for myflutterapp-2bad8
  models/                   Category, AppUser, Expense, Goal, IncomeEntry, LendEntry,
                            AppNotification, AppSettings, finance helpers
  data/                     backend.dart (Firestore + Local), auth_service.dart
                            (Firebase + Local), bootstrap.dart
  providers/                CollectionProvider base + auth/settings/expense/goal/
                            income/lend/notification providers
  core/                     app_theme.dart, formatters.dart, voice_parser.dart,
                            voice_input.dart, widgets/ (common, charts, tile)
  screens/
    auth_gate.dart          splash / login / shell switch
    auth/                   login, register, forgot password, shared widgets
    shell/main_shell.dart   5-tab NavigationBar + Expense FAB + voice FAB
    home/                   dashboard
    expenses/               list + add/edit form (with mic input)
    analytics/              charts & breakdowns
    goals/                  goals list + create/add-money sheets
    income/                 salary + extra earnings
    lend/                   lend & borrow ledger
    budget/                 budget settings & category spending
    more/                   profile, theme, currency, sign out
    notifications/          alerts list
test/                      widget + unit tests (23 passing)
assets/fonts/               Plus Jakarta Sans
firestore.rules             per-user security rules
```

## Voice entry notes

- On web it uses the browser's Web Speech API (Chrome/Edge); on Android the microphone permission is declared in the manifest.
- The parser handles phrases like `500 on lunch`, `spent 1,250 for bus fare` or `bus ticket 250` and maps keywords to categories.

## Limitations

- Local demo mode stores passwords unencrypted — for demos and tests only, not production.
- Display currency changes the symbol/formatting only; amounts are not converted.
- Only Android and Web are configured.

## Development

```powershell
flutter analyze
flutter test
dart format -l 120 lib test
```
