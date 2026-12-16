# Guided Activity 2 - Firebase Integration in Flutter

Student Records app backed by **Cloud Firestore** through the local
**Cloud Firestore Emulator** (no cloud database is used).

Course: Elective 2 - Intermediate Mobile App Development
Student: Aaron Jacob B. Capulong - BSCS3A

## Features

- Fields: Student ID, Student Name, Course
- Save / Search / Edit / Delete against the `students` collection
- One document per Student ID, path `students/<studentId>`
- Live list kept in sync with a `snapshots()` listener
- Screen always shows the `LOCAL EMULATOR` chip and the
  `Project: capulong-act1-firebase` label
- Course validation accepts only `BSCS` / `BSIT` (case-insensitive) and stores
  the uppercase value; the same `validateStudentDetails` function is used by
  Save and Edit, so the rule cannot drift apart

## Project layout

```
lib/main.dart                app UI + Firestore CRUD (Save/Search/Edit/Delete)
lib/student_validation.dart  field + course validation (BSCS/BSIT only)
lib/firebase_options.dart    FlutterFire options for capulong-act1-firebase
test/student_validation_test.dart  12 tests (fields, IDs, course rules)
firestore.rules              local security rules
firebase.emulator.json       emulator ports (Firestore 8080, UI 4000)
emulator-data/               exported emulator state (2 records after T11)
wait_for_stop.ps1            keeps emulators running until stop.flag exists
```

## Running the backend (Terminal 1)

```bat
set JAVA_HOME=C:\Program Files\Android\Android Studio\jbr
firebase emulators:exec --ui --config firebase.emulator.json ^
  --project capulong-act1-firebase --export-on-exit=./emulator-data ^
  "powershell -NoProfile -ExecutionPolicy Bypass -File .\wait_for_stop.ps1"
```

Emulator Suite UI: <http://127.0.0.1:4000> - Firestore: `127.0.0.1:8080`.
Create a `stop.flag` file in the project root to stop the emulators; the data
is exported to `emulator-data/` on exit.

To restore that state on the next run, add `--import=./emulator-data`.

## Running the app (Terminal 2)

```bat
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8090
```

(Android emulator licences were unavailable on the machine used for the
activity, so the Chrome/web target was used instead.)

## Checks

```bat
flutter analyze   -> No issues found
flutter test      -> 12 of 12 tests passed
```

## Sample records

| Student ID | Name        | Course |
|------------|-------------|--------|
| 2026-001   | Ana Reyes   | BSCS   |
| 2026-002   | Luis Santos | BSIT   |
| 2026-003   | Mia Cruz    | BSCS   |

`emulator-data/` is the export taken after test T11: 2026-001 and 2026-002 are
restored, the deleted 2026-003 stays absent.
