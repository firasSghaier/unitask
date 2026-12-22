# UniTask

## A. Author
- **Name:** Firas Sghaier
- **Matricola:** [351985]

## B. Project Title
UniTask — Flutter Student Task & Calendar Management App

## C. Overview & Main Features
UniTask is a Flutter/Dart mobile application for students to manage tasks, deadlines, and schedules:
- User authentication (login, account creation, password recovery).
- Task creation, management, and completion tracking.
- Calendar event scheduling and dashboard overview.
- Student profile and localization support (FR, AR, IT, including RTL for Arabic).

## D. User Experience Overview
- **Login:** ![Login](docs/login.png)
- **Create Account:** ![Create Account](docs/create_compt.png)
- **Forgot Password:** ![Forgot Password](docs/forget.png)
- **Dashboard:** ![Dashboard](docs/dashboard.png)
- **Add Task:** ![Add Task](docs/add_task.png)
- **Create Task:** ![Create Task](docs/create_task..png)
- **Calendar:** ![Calendar](docs/add_calandre.png)
- **Profile:** ![Profile](docs/profil.png)

## E. Technology & Implementation Notes
- **Packages:** [lister les packages de `pubspec.yaml`].
- **Storage & Networking:** Local persistence on device [adapter si Firebase/API est utilisé].
- **Notable Choices & Issues Solved:**
  - Fixed the `RenderFlex` right overflow (`54px`) on the weekly activity header using `Expanded`, `maxLines`, `overflow: TextOverflow.ellipsis`, and localized `weekly_activity_curve` keys across FR/AR/IT.
  - Installed directly via APK on Android to bypass ADB `device offline` errors during testing.

## Run Locally
```bash
flutter pub get
flutter run
