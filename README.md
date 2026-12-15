# Week 3: Skyline Weather

Flutter learning project covering Firebase Authentication, Firestore, an HTTP API, dynamic UI, loading/error handling, and local preferences.

## Open and run in VS Code

Open this `week3_weather_app` folder. In VS Code's terminal:

```sh
flutter pub get
flutter run
```

The Flutter SDK must be installed and a simulator, emulator, or browser device selected. The first dependency download needs internet access.

## One-time service setup

1. Create a Firebase project at [Firebase Console](https://console.firebase.google.com/), add your target app, and enable **Authentication → Email/Password** and **Cloud Firestore**.
2. Install/configure FlutterFire CLI, then run `flutterfire configure` from this folder. This creates `lib/firebase_options.dart` and native platform configuration.
3. In `lib/main.dart`, import `firebase_options.dart` and initialize with `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` (instead of the no-options call).
4. Create an OpenWeather account/API key. Keep the key out of source control and run:

```sh
flutter run --dart-define=OPENWEATHER_API_KEY=YOUR_KEY
```

Without Firebase configuration, the app opens the setup guide. Without a weather key, the forecast screen shows an actionable error. The saved city list uses SharedPreferences; the cloud save button stores a city under the signed-in user's Firestore collection.

## Features

- Email/password sign up, sign in, and sign out
- Current weather by city with temperature, feels-like temperature, humidity, and condition icon
- Loading, network, missing-key, and API error states with retry
- Recent city chips persisted locally
- Save a city to Firestore for the current Firebase user

Do not commit Firebase service-account credentials or private API keys. Firebase client configuration is app configuration; restrict the weather API key to the needed API where supported.
