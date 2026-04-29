# 🚑 Lifesaver — Emergency Response Flutter App

A complete Flutter mobile application for ambulance drivers with smart traffic signal automation, live trip tracking, and emergency corridor management.

---

## 📁 Project Structure

```
lifesaver/
├── main.dart                        ← App entry + AppColors theme
├── pubspec.yaml                     ← Dependencies
│
└── screens/
    ├── splash_screen.dart           ← Animated splash with logo
    ├── login_screen.dart            ← TN vehicle validation + auth
    ├── home_screen.dart             ← Bottom nav shell (4 tabs)
    ├── dashboard_tab.dart           ← Home: stats, emergency button, tasks
    ├── active_trip_screen.dart      ← Live emergency mode with siren UI
    ├── trips_tab.dart               ← Active + history trip list
    ├── map_tab.dart                 ← Signal grid + map overview
    └── profile_tab.dart             ← Driver profile, stats, settings, logout
```

---

## 🚀 Setup

```bash
# 1. Create Flutter project
flutter create lifesaver
cd lifesaver

# 2. Replace the generated files with these files

# 3. Install dependencies
flutter pub get

# 4. Run
flutter run
```

---

## ✨ Features

### Screens & Features

| Screen | Features |
|--------|----------|
| **Splash** | Animated logo, fade transition |
| **Login** | TN vehicle regex validation, password toggle, loading state |
| **Dashboard** | On-duty toggle, 3 stat cards, pulsing emergency button, task list with priority |
| **Active Trip** | Siren animation, live elapsed timer, route step tracker, signal override status |
| **Trips** | Active trip card, completed history, time-saved metric |
| **Signal Map** | 3×3 signal grid with live state (green/red/amber/override), map painter |
| **Profile** | Driver stats, vehicle info, settings list, logout with confirm |

---

## 🗺️ Adding Real Maps

1. Uncomment `google_maps_flutter` in `pubspec.yaml`
2. Add your API key to `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <meta-data android:name="com.google.android.geo.API_KEY"
              android:value="YOUR_API_KEY"/>
   ```
3. Replace the `CustomPaint` map placeholders with `GoogleMap` widgets in:
   - `active_trip_screen.dart`
   - `map_tab.dart`

---

## 🎨 Design System

All colors defined in `AppColors` (main.dart):

| Token | Color | Usage |
|-------|-------|-------|
| `primary` | `#003366` | Headers, buttons |
| `secondary` | `#0F52BA` | Accents, icons |
| `accent` | `#00C9FF` | Override/active state |
| `emergency` | `#E53935` | Emergency buttons, alerts |
| `success` | `#00C853` | Completed, on-duty |
| `warning` | `#FF6D00` | Pending, yield |
| `surface` | `#F4F7FF` | Background |

---

## 📡 Extending the App

**Backend integration**: Replace `Future.delayed` stubs in `login_screen.dart` with real API calls using `http` or `dio`.

**Real-time signals**: Connect `map_tab.dart` signal grid to a WebSocket or Firebase stream.

**Push notifications**: Add `firebase_messaging` for trip alerts and signal override notifications.

**GPS tracking**: Use `geolocator` in `active_trip_screen.dart` to track real vehicle position.

**Authentication**: Swap the mock login with Firebase Auth or a custom JWT backend.
