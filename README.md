# TimeOS - Personal Operating System for a Freelancing Student

A fully standalone Android app: dashboard, class timetable, projects with
manual milestones, tasks with alarms, a fullscreen Pomodoro timer with
do-not-disturb integration, and freelance earnings tracking. Own SQLite on
the phone, no server needed.

## Stack

- Flutter, Dart
- `sqflite` for local storage, `provider` for state management
- `flutter_local_notifications` + `timezone` for exact-time task alarms
- `flutter_overlay_window` + `wakelock_plus` for the fullscreen Pomodoro screen
- `fl_chart` / `percent_indicator` for progress and summary visuals

## Project structure

```
lib/
├── main.dart
├── db/database_helper.dart        SQLite schema and queries
├── models/models.dart               Task, Project, Milestone, Lecture, Payment, etc.
├── services/
│   ├── notification_service.dart      Schedules exact-time alarms for tasks/lectures
│   └── dnd_service.dart                 Toggles do-not-disturb during Pomodoro sessions
├── screens/
│   ├── dashboard_screen.dart
│   ├── timetable_screen.dart
│   ├── projects_screen.dart
│   ├── tasks_screen.dart
│   └── earnings_screen.dart
└── theme.dart
```

## Setup and run

```bash
# 1. Install the Flutter SDK: https://docs.flutter.dev/get-started/install
# 2. Enter the folder
cd timeos

# 3. Get packages
flutter pub get

# 4. Connect a phone (USB debugging on) or launch an emulator

# 5. Run in debug
flutter run

# 6. Build a release APK
flutter build apk --release
# APK at build/app/outputs/flutter-apk/app-release.apk
```

Send the APK to your phone via WhatsApp/Drive/USB and install it. If blocked:
**Settings -> Security -> Install unknown apps**.

## Permissions required (auto-prompted on first run)

| Permission | Why |
|---|---|
| POST_NOTIFICATIONS | Task and lecture alarms |
| SCHEDULE_EXACT_ALARM | Precise alarm timing |
| ACCESS_NOTIFICATION_POLICY | Enable DND during Pomodoro |
| WAKE_LOCK | Keep the screen on during Pomodoro |

## Features

### Dashboard
- Quick-add a daily task without leaving the dashboard (due date, time, priority)
- Two-column layout: lectures and tasks due today
- Overdue alert banner, project summary cards

### Timetable
- Per-lecture reminders (5 to 60 minutes before), plus a bulk "set for all" option
- Reminder badge shown on a lecture card when active

### Projects (manual milestones)
- No auto-generated milestones, you add your own and attach tasks to each
- Edit or delete milestones from the menu

### Tasks
- Due date and time on every task; the alarm fires even when the app is closed
- Swipe left to delete

### Pomodoro (fullscreen)
- True fullscreen (hides status/nav bars), screen stays on via wakelock
- DND turns on automatically when the timer starts, and restores itself when
  you pause, skip, or leave (first run prompts for notification policy access)
- Pulse animation on the countdown, session dots fill up as sessions complete
- Auto-marks the task done after all sessions finish, or mark it complete manually

### Earnings
- Per-client cards with full payment history
- Add a payment (amount, date, note); delete any payment and the balance auto-adjusts

## Data

SQLite lives in the app's private storage on the device. Uninstalling the
app deletes all data, there's no cloud backup.
