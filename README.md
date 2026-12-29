# FST-BookIt

**A mobile app to book classrooms and equipment at the Faculty of Sciences of Tunis: teachers and clubs send a request, an administrator approves it, and everyone concerned is notified.**

![Flutter](https://img.shields.io/badge/Flutter-Android_and_iOS-0468D7?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-Express_5-5FA04E?logo=nodedotjs&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-Mongoose-47A248?logo=mongodb&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Authentication-DD2C00?logo=firebase&logoColor=white)
![OneSignal](https://img.shields.io/badge/OneSignal-push_notifications-E54B4D)

![Interface design: welcome screen, home, list of classrooms and reservation form](docs/images/app-design.png)

<p align="center"><em>The interface design</em></p>

## Highlights

- **No double bookings:** every request is checked against approved reservations, the weekly class schedule and closed periods.
- **Fair approval:** several people can request the same slot. When the administrator approves one, the competing requests are declined automatically.
- **Three roles:** teachers, clubs and administrators each get their own home screen and permissions.
- **Notifications:** push alerts for each decision, reminders 24 hours and 1 hour before, and emails to the students concerned.
- **Problem reports:** flag a broken projector or a damaged room, with up to 5 photos.
- **Full administration:** rooms, equipment, categories, schedules, reservations, reports, and student lists imported from a CSV file.
- **French and English**, with access limited to the faculty's email addresses.

## Architecture

![Architecture: a Flutter app calls a Node.js API connected to Firebase, MongoDB, OneSignal and Cloudinary](docs/images/architecture.svg)

The app follows the MVVM pattern: views, view models, repositories and services are separate, so the screens never talk to the network directly.

## How a reservation works

1. A teacher or a club chooses a room or a piece of equipment, then a date and an available session.
2. The API refuses the request if the slot is already taken, closed, or used by a class.
3. The administrator receives the request, then approves or declines it.
4. The person is notified, and the students concerned receive an email.
5. Reminders are sent before the reservation starts.

## Run it

Requires Node.js 18 or later, the Flutter SDK, MongoDB, and free accounts on Firebase, Cloudinary and OneSignal.

**1. Start the API**

```bash
cd backend
npm install
cp .env.example .env         # fill in your own values
npm run server
```

In the Firebase console, open *Project settings → Service accounts*, generate a private key, and save it as `backend/serviceAccountKey.json`. Never commit this file.

**2. Start the app**

```bash
cd app
flutter pub get
flutterfire configure        # connect your own Firebase project
cp env.example.json env.json # set API_BASE_URL to the address of your API, ending in /api
flutter run --dart-define-from-file=env.json
```

## Project structure

```
├── app/                 Flutter app
│   └── lib/
│       ├── ui/          screens and view models, one folder per feature
│       ├── data/        models, repositories and services
│       └── l10n/        French and English texts
└── backend/             Express API
    ├── controllers/     reservations, resources, issues, students, notifications
    ├── models/          MongoDB schemas
    ├── services/        email and push notifications
    └── jobs/            reservation reminders
```

## Team

Built by [Habib Amami](https://github.com/Habib-Amami), [Nada Benghozzi](https://github.com/nada-benghozzi), [Khalifa Ben Hassine](https://github.com/KhalifaBh03) and [Mohamed Said Chbinou](https://github.com/DivineSpeed).
