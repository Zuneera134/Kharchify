# Kharchify (Firebase Edition)

A compact personal-finance app for students, built from scratch with **Flutter + Provider + Firebase**.
It tracks expenses, monthly budgets, extra income, savings goals and category analytics, with a polished Material 3 UI in a **green + light-lime** look (light/dark), local demo mode and optional Firebase cloud sync.

- **Dart code:** 6,758 lines total (`lib/` 6,193 + `test/` 565, 50 files) — after adding the lend/borrow ledger and voice entry.
- **Quality gates:** `flutter analyze` → 0 issues; `flutter test` → 23/23 passing; `flutter build web` → builds cleanly.
- **Runs immediately:** without Firebase keys the app automatically uses a fully working **local demo mode** (SharedPreferences), so you can try every screen before creating a Firebase project.

---

## Features

| Area | What it does |
| --- | --- |
| **Auth** | Email + password sign in / register, Google sign in, forgot-password reset, friendly error messages. |
| **Dashboard** | Greeting header, monthly budget hero card, quick actions (Income, Budget, Goals, Analytics), top category insight, 7-day spending chart, top categories, recent transactions, unread notification badge. |
| **Expenses** | Search by title/note, category filter chips, swipe-to-delete with confirmation, add/edit form with validation, unsaved-changes guard. |
| **Analytics** | Week / Month / Year segmented view, total & daily average stats, donut chart by category with legend, trend bar chart, highest spending day, top category breakdown. |
| **Budget** | Auto budget (`salary + extra earnings − monthly savings`) or manual monthly limit, savings target, budget alerts toggle, live category spending breakdown. |
| **Income** | Occupation + monthly salary, extra earnings list (freelance, gifts, etc.) with add/delete, monthly income summary. |
| **Lend & borrow** | Ledger of money you gave or took: outstanding totals + net position, open/settled entries, mark settled (reopen), delete, All/Lent/Borrowed filter. |
| **Voice entry** | Tap the mic (form AppBar or the mic FAB) and say e.g. *"500 on lunch"* — the amount, title and category are filled in automatically. |
| **Goals** | Create savings goals with emoji + target, bottom sheet with quick-add amounts, progress tracking, completion celebration + notification, delete goal. |
| **Notifications** | Generated for budget thresholds (50% / 80% / 100%) and completed goals; mark one/all read. |
| **Profile & More** | Edit name, theme mode (Light/Dark), display currency (PKR/USD/EUR), cloud/local mode badge, sign out. |
| **UX** | Material 3 theme with bundled Plus Jakarta Sans font, brand gradient, responsive phone-to-desktop frame, empty states, snackbars, confirm dialogs, keyboard-safe bottom sheets. |

> Not in scope: onboarding flow, OCR bill scan, bill splitting, biometrics, split-bill settlement, multi-device real-time collaboration beyond Firestore sync.

---

## Tech stack

- Flutter 3.47 / Dart 3.13, Material 3
- `provider` for state management (`AuthProvider`, `SettingsProvider`, generic `CollectionProvider` + Expense/Goal/Income/Lend/Notification providers)
- `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`
- `fl_chart` for donut/bar charts, `intl` for formatting, `speech_to_text` for voice entry, `shared_preferences` for local mode & settings injection

---

## Firebase connection (done)

- **Project:** `myflutterapp-2bad8` (display name: MyFlutterApp) · **Web app:** Kharchify Web · **Android app:** `com.spendsmart.spendsmart_firebase`
- **Auth:** Email/Password ✅ · Google sign-in ✅ (auto-provisioned web OAuth client, `localhost` + `firebaseapp.com` authorized)
- **Firestore:** `(default)` database in `nam5`, rules from `firestore.rules` deployed (each user only touches `users/{uid}/**`)
- **Storage:** not used — profile photo upload was removed, so no Blaze upgrade is needed.
- **Test account:** `kharchify.demo@gmail.com` / `Kharchify123!` (delete it anytime from Authentication → Users).

## Run it now (local demo mode — no Firebase needed)

```powershell
cd C:\Users\BILAL.COM\Desktop\SpendSmart-Firebase
flutter pub get
flutter run -d chrome            # or: flutter run -d <android-device-id>
```

Because `lib/firebase_options.dart` holds **real** keys for `myflutterapp-2bad8`, the app starts in **cloud mode** (Auth + Firestore). If Firebase init ever fails (bad keys, no network), it falls back to this local demo mode:

- Accounts are stored on-device in `SharedPreferences` (passwords in plain text — demo only).
- "Continue with Google" signs in a built-in demo account: `demo.student@gmail.com` / "Demo Student".
- Expenses, goals, incomes, notifications, lend entries and settings are saved locally under `ss_local_data:<uid>:<path>`.
- A banner on the auth screens and a badge on the Profile screen make the mode obvious.

Everything below is only needed when you want real cloud sync and real Google sign-in.

---

## Firebase setup guide

> **Status: Firebase is already connected.** The app is wired to the live project **`myflutterapp-2bad8`** (web + Android apps registered, Email/Password **and** Google sign-in enabled, Firestore database created, per-user security rules deployed). `lib/firebase_options.dart` holds the real keys, so the app starts straight in **cloud mode**. The steps below are kept as a reference if you ever want to recreate the connection.

### 1. Create the Firebase project

1. Open <https://console.firebase.google.com> → **Add project** (e.g. `spendsmart-app`). Google Analytics is optional.
2. In **Project settings → Your apps**, register two apps (same project):
   - **Android** — package name: `com.spendsmart.spendsmart_firebase`
   - **Web** — nickname e.g. `Kharchify Web`
3. You do **not** need to download `google-services.json` manually if you use `flutterfire configure` (step 5) — it generates and places native config for you.

### 2. Enable Authentication providers

1. **Build → Authentication → Get started**.
2. **Sign-in method → Email/Password** → Enable.
3. **Sign-in method → Google** → Enable → pick a project support email → Save.
   - For Android Google sign-in, Firebase needs your app's **SHA-1 and SHA-256** fingerprints (see step 6).

### 3. Create Firestore and apply rules

1. **Build → Firestore Database → Create database** → choose a region → start in **Production mode**.
2. Open the **Rules** tab, paste the contents of [`firestore.rules`](firestore.rules) and **Publish**:

```
users/{uid}            → settings document (profile, theme, currency, salary, budgets)
users/{uid}/expenses   → expense documents
users/{uid}/goals      → savings goal documents
users/{uid}/incomes    → extra earnings documents
users/{uid}/lends      → lend / borrow ledger entries
users/{uid}/notifications → alerts
```

Every document is readable/writable only by the signed-in user whose `request.auth.uid == uid`.

### 4. Storage (not required)

Profile photo upload was removed from the app, so **Firebase Storage is not used** — the project stays on the Spark (free) plan. [`storage.rules`](storage.rules) is kept only as a reference if you re-add uploads later.

### 5. Connect Flutter with FlutterFire CLI

Install the CLIs (Node.js required for Firebase CLI):

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

Then from the project root (`C:\Users\BILAL.COM\Desktop\SpendSmart-Firebase`):

```powershell
flutterfire configure
```

- Select your Firebase project.
- Select platforms **android** and **web** (that is what this app targets).
- This **overwrites `lib/firebase_options.dart`** with real keys and writes `android/app/google-services.json` (plus Gradle wiring if needed) and `web` config.

> The placeholder file was written in the same shape as FlutterFire's output, so letting `flutterfire configure` replace it is expected and safe.

### 6. Android Google sign-in fingerprints

Google Sign-In on Android needs the app's signing fingerprints registered in Firebase:

```powershell
cd android
./gradlew signingReport
cd ..
```

Copy **SHA-1** and **SHA-256** from the debug (and later release) variant into
**Firebase Console → Project settings → Your apps → Android app → Add fingerprint**.
Also download the refreshed `google-services.json` if the console prompts you to (re-running `flutterfire configure` refreshes it).

### 7. Pass the Google server client ID

`google_sign_in` 7.x asks for the **Web client ID** (`serverClientId`) on Android:

1. In **Firebase Console → Authentication → Sign-in method → Google**, expand the provider — the **Web SDK configuration → Web client ID** looks like `1234567890-abc.apps.googleusercontent.com` (same value in Google Cloud Console → APIs & Services → Credentials → "Web client (auto created by Google Service)").
2. Run the app with it:

```powershell
flutter run -d chrome --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
# or on Android:
flutter run -d <device-id> --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

On **web**, Google sign-in uses the Firebase popup (`signInWithPopup`), so no extra setup is needed beyond enabling the Google provider and serving the app from an authorized domain (`localhost` is authorized by default).
On **Android**, the app uses `GoogleSignIn.instance.initialize(serverClientId: ...)` + `authenticate()` + `FirebaseAuth.signInWithCredential(...)`.

### 8. Verify cloud mode

- Run `flutter run` (web or Android) — the auth screens no longer show the "Local demo mode" banner.
- Register an account → the Profile screen badge shows **Firebase cloud sync**.
- Add an expense → it appears in **Firestore → users/{uid}/expenses**.
- If Firebase init ever fails (bad keys, no network, missing config), the app logs the error and falls back to local demo mode with a small warning on the Profile screen instead of crashing.

---

## Firestore data model

```
users/{uid}                          (settings document, auto-created on first save)
  name, email, photoUrl,
  currency, themeMode,
  monthlyBudget, monthlySavings, autoBudget,
  jobTitle, salary, budgetAlerts

users/{uid}/expenses/{expenseId}
  title, categoryId, amount, date (ISO-8601), note, createdAt (ISO-8601)

users/{uid}/goals/{goalId}
  name, emoji, target, saved, createdAt (ISO-8601)

users/{uid}/incomes/{incomeId}
  title, amount, date (ISO-8601), createdAt (ISO-8601)

users/{uid}/lends/{lendId}
  type (lend | borrow), person, amount, note, date (ISO-8601),
  settled (bool), createdAt (ISO-8601)

users/{uid}/notifications/{notificationId}
  title, body, type (budget | goal | info), createdAt (ISO-8601), read
```

- All dates are stored as ISO-8601 strings.
- The backend interface (`lib/data/backend.dart`) has two implementations: `FirestoreBackend` and `LocalBackend`. Both expose `watchDoc`, `watchCollection`, `setDoc`, `addDoc`, `deleteDoc` so providers stay identical in both modes.

### Budget formula

```
budgetLimit = autoBudget
  ? max(0, salary + extraIncomeThisMonth − monthlySavings)
  : monthlyBudget
```

Budget alerts fire once per month when spending crosses **50%**, **80%** and **100%** of the limit; the first evaluation only records a baseline so existing data does not spam alerts on app start.

---

## Project structure

```
lib/
  main.dart                 app entry (bootstrap → runApp)
  app.dart                  MultiProvider + auth binding + MaterialApp + desktop frame
  firebase_options.dart     placeholder options (overwritten by flutterfire configure)
  models/                   Category, AppUser, Expense, Goal, IncomeEntry, LendEntry,
                            AppNotification, AppSettings, finance helpers (sameMonth,
                            incomeInMonth, budgetLimit)
  data/                     backend.dart (Firestore + Local), auth_service.dart
                            (Firebase + Local), bootstrap.dart (mode detection)
  providers/                CollectionProvider base + auth/settings/expense/goal/income/
                            lend/notification providers
  core/                     app_theme.dart, formatters.dart, voice_parser.dart,
                            voice_input.dart, widgets/ (common, charts, tile)
  screens/
    auth_gate.dart          splash / login / shell switch
    auth/                   login, register, forgot password, shared scaffold & widgets
    shell/main_shell.dart   5-tab NavigationBar + Expense FAB + voice FAB
    home/                   dashboard
    expenses/               list + add/edit form (mic voice input)
    analytics/              charts & breakdowns
    goals/                  goals list + create/add-money sheets
    income/                 salary + extra earnings
    lend/                   lend & borrow ledger
    budget/                 budget settings & category spending
    more/                   profile, theme, currency, sign out
    notifications/          alerts list
test/
  models_test.dart          finance helpers, settings mapping, formatters
  providers_test.dart       local auth + CRUD providers (incl. lend) + budget alerts
  voice_parser_test.dart    spoken-phrase parsing (amount/title/category)
  widget_test.dart          end-to-end local-mode flows (register, expense, goals,
                            income, budget, analytics, notifications, sign-out, login)
assets/fonts/               Plus Jakarta Sans (Regular + Italic)
firestore.rules             per-user Firestore security rules
storage.rules               optional Storage rules (unused — no photo upload)
```

---

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --no-pub
dart format -l 120 lib test     # formatting convention used (120-col)
```

## Known limitations (by design or environment)

- Local demo mode stores passwords unencrypted in SharedPreferences — for demos/tests only, not production.
- Display currency only changes the symbol/formatting; amounts are not converted (stated in the UI).
- Cloud mode and real Google sign-in require completing the Firebase setup above; that is the only untested path in this workspace (all local-mode logic, widgets and provider flows are covered by tests).
- Only Android and Web are configured (as requested); run `flutterfire configure` again if you add iOS/desktop targets.
