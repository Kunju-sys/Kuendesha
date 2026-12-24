# Kuendesha

A driving theory and booking app for Tanzania, Class B (private car), in Kiswahili and English.
One Flutter codebase builds the Android app (APK) and the Windows app (installer).

## What it does

**Learners (Mwanafunzi)**
- The 16 modules of *Kitabu cha Wanafunzi* (220-hour curriculum), each topic in Kiswahili and English, plus the matching chapters of *Kanuni za Udereva V.2* (Kiswahili).
- **Road laws (Sheria za barabarani):** 36 plain-language lessons in both languages from the Road Traffic Act Cap. 168 (R.E. 2023), the Roads Act 2007, and three EAC vehicle load laws (2016 and 2018), in a library and inside the matching modules.
- Practice by module with instant feedback, explanation and book reference; a 5-question quick quiz.
- Mock tests in the official format: 50 items (20 multiple choice, 10 true/false, 10 matching, 10 short answer), 2 hours, pass mark 70% (35/50). Short answers are marked by key words, then the model answer is shown.
- **Road signs (Alama):** all 194 official signs from *A Guide to Traffic Signing* (Ministry of Infrastructure Development, 2009), with their real pictures, name and meaning in both languages, grouped as regulatory, warning, guidance/information and roadworks; a flashcard quiz; and 11 lessons on sign shapes and colours, road markings, roadstuds, traffic signals and roadworks, also shown inside the matching modules.
- Results history, weak modules to practise.
- Book a driving lesson or mock test session with a school's instructor, reschedule or cancel.
- Learner licence number and expiry reminder.

**Instructors (Mkufunzi):** today's lessons, accept/decline requests, weekly availability and days off, learner progress (mock scores, practical hours for modules 8 and 15), record practical lessons with skills covered.

**School admin / reviewer:** question review queue (approve, reject, back to draft), school details and prices, add/remove instructors, all school bookings.

Only **approved** questions reach learners. The owner approved all 173 questions of bank v1 on 2026-12-12. The 60 law questions added in 1.1.0 (MC077-MC106, TF046-TF063, MT009-MT011, SA045-SA053) are drafts until a reviewer approves them. The 49 sign questions added in 1.2.0 (MC107-MC134, TF064-TF075, MT012-MT014, SA054-SA059) are also drafts; 27 of them show a sign picture. The mock test needs at least 20 MCQ, 10 T/F, 2 matching sets and 10 short answers approved. Reviewers can switch on "preview questions not yet approved" in Profile to try tests on their own device.

## Two ways to run

1. **On-device (default).** Without server settings everything is stored on the device: accounts, bookings, results, reviews. Good for trying the app and for a single school PC. A demo school with two instructors (Juma, Neema) is created on first start; sign in as an instructor by picking the name.
2. **Online with Supabase.** Bookings, results and reviews are shared between phones and PCs, and sign-in uses an SMS code.
   1. Create a Supabase project, open the SQL editor and run `supabase/migrations/20261212000000_init.sql`.
   2. Authentication → Providers → Phone: turn on and connect an SMS provider (e.g. Twilio supports Tanzanian numbers).
   3. Sign in once with the owner's phone, then in SQL: `update profiles set role = 'school_admin' where phone = '+2557...';` (or `'reviewer'`). Admins then add instructors by phone inside the app.
   4. In GitHub → Settings → Secrets and variables → Actions add `SUPABASE_URL` and `SUPABASE_ANON_KEY` (the publishable key). The next build uses them.

## Builds

GitHub Actions (`.github/workflows/build.yml`) runs analysis and tests, then builds:
- `Kuendesha.apk` (Android, install directly). It is signed with the Kuendesha key from the `ANDROID_SIGNING` secret (keystore password, a colon, then the base64 of the keystore; alias `kuendesha`), so updates install over the previous version. Without the secret the build falls back to a temporary debug key and warns. Keep a safe copy of the keystore: if it is lost, installed apps can't be updated. Builds before 1.2.1 used a temporary key, so phones with those must uninstall once.
- `Kuendesha-Setup.exe` (Windows installer) and `Kuendesha-windows-portable.zip`

Download them from the run's **Artifacts**. Pushing a tag like `v1.0.0` also attaches them to a GitHub Release.

Local: `flutter pub get`, `flutter test`, `flutter run -d windows` (or an Android device).
Online build: `flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`

## Content

`assets/content/` is generated from the source books and the question bank:

```
python3 tool/build_content.py <curriculum folder> <questions_tz_classB_v1.json>
python3 tool/import_review.py Question_bank_review_v1.xlsx   # apply approvals from the review sheet
```

`signs.json` and the pictures in `assets/signs/` come from *A Guide to Traffic Signing* (2009): each sign has its code, group, picture and text in both languages, and the file also holds the sign lessons. A question can show a sign by adding `"sign": "R201"`. The sign questions have `"added": "signs-2026-12"`.

`laws.json` is edited by hand: each section has a reference, the modules it supports, and text in both languages. The law questions are in `assets/content/questions.json` with `"added": "laws-2026-12"`; running `build_content.py` with the old bank would remove them, so pass it the current `questions.json`.

English topic text lives in `tool/kitabu_en.json`. Mock test rules follow `mock_test_generator.py` from the question bank (ported to `lib/logic/mock_test.dart`).

Sources: *Kitabu cha Wanafunzi: Mafunzo ya Udereva wa Awali* and *Kanuni za Udereva V.2*, used with the owner's permission.

## Not in version 1 yet
- SMS booking reminders (needs a Tanzanian SMS provider and a scheduled function).
- Mobile money payments.
- Motorcycle / boda boda (Class A) content.
