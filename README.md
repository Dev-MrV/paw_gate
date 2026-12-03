# Paws Gate

[![Flutter](https://img.shields.io/badge/Flutter-3.38%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10.4-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
[![TensorFlow Lite](https://img.shields.io/badge/TensorFlow%20Lite-On--Device%20AI-FF6F00?logo=tensorflow&logoColor=white)](#ai-breed-model--how-it-works-on-mobile)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.136.3-009688?logo=fastapi&logoColor=white)](dog_model/app.py)
[![Repo Size](https://img.shields.io/github/repo-size/Dev-MrV/paw_gate)](https://github.com/Dev-MrV/paw_gate)
[![Last Commit](https://img.shields.io/github/last-commit/Dev-MrV/paw_gate)](https://github.com/Dev-MrV/paw_gate/commits/main)

All-in-one Flutter companion app for dog shopping, Tele-Vet consultations, pet health & vaccination tracking, nearby pet-care discovery, community advice, and offline AI dog breed scanning.

---

## Features

* **PawMart Pet Shop**: 30-item pet supply catalog with search, category pills, brand/price/rating filters, wishlist, multi-step cart checkout, and automated order status progression (`processing` → `confirmed` → `shipping` → `delivered`).
* **Tele-Vet & Health Diary**: Book veterinary consultations, chat in an interactive consultation cabin, monitor core vaccinations (`Rabies`, `DHPP`, `Bordetella`), and persist vaccine, weight, and medication logs locally via `SharedPreferences`.
* **Companion Radar Map**: OpenStreetMap integration (`flutter_map`) with live GPS (`geolocator`), Overpass API search for nearby vets, pet stores, groomers, boarding, and dog parks, plus Nominatim forward search and tap-to-reverse-geocoding.
* **Care Advice Community Forum**: Searchable, category-filtered posts with likes, reply threads, and post creation.
* **AI Dog Breed Scanner**: Classifies 120 dog breeds (`EfficientNetB0`) **100% offline on-device** on Android & iOS via `tflite_flutter` (`assets/model/dog_breed_detector.tflite`), with an optional FastAPI HTTP backend (`dog_model/app.py`) for Flutter Web and Desktop.
* **Phone Notification Alerts**: Native device notifications (`flutter_local_notifications`) across four channels—order confirmations/arrival/delivery, vaccination reminders & health logs, Tele-Vet bookings/reminders/replies, and general alerts—with tap-to-open tab navigation.
* **In-App & System Back Navigation**: Coordinated `PopScope` tab history and UI back buttons across tabs and sub-views, with double-back-to-exit confirmation on the Shop home tab.

---

## Project Structure

```text
lib/
├── main.dart                         # App entry, MainShell, PopScope & notification tap routing
├── core/
│   ├── config/api_config.dart        # OpenStreetMap, Overpass & Nominatim endpoints
│   ├── data/                         # Catalog, mock vets/forum/services & bundled pet photos
│   ├── models/                       # Product, CartItem, Order, Appointment, HealthRecord, etc.
│   ├── providers/                    # AppProvider (state/persistence/alerts) & MapProvider
│   ├── services/                     # NotificationService, PlacesService & NominatimService
│   ├── theme/app_theme.dart          # Colors, Material 3 theme & Google Fonts styles
│   └── widgets/                      # AppBackScope, AppPhoto & GlassCard
└── features/
    ├── shop/presentation/            # Catalog, filters, wishlist, product details & checkout
    ├── vet/presentation/             # Tele-Vet clinic, booking sheet, chat & health diary
    ├── maps/presentation/            # Radar map, search bar, chips & nearby service panels
    ├── forum/presentation/           # Community advice feed & replies
    ├── profile/presentation/         # Pet profile, offline/sync toggle & notification center
    └── skin_care/                    # BreedClassifier (TFLite native + HTTP web) & scanner UI

assets/
├── model/
│   ├── dog_breed_detector.tflite     # Float16 TFLite model (~8.0 MB, 224x224x3 -> 120 classes)
│   └── classes.txt                   # 120 Stanford Dogs breed labels
└── catalog/                          # Product category illustrations

dog_model/                            # Optional FastAPI backend (for Web/Desktop)
├── app.py                            # FastAPI inference server (GET /, POST /predict)
├── dog_breed_detector.keras          # Keras EfficientNetB0 model
├── classes.txt
└── requirements.txt
```

---

## Prerequisites

* **Flutter SDK** `3.38+` / **Dart** `^3.10.4`
* **Java 17** for Android Gradle builds (`flutter config --jdk-dir="<path-to-jdk-17>"`; Gradle 8.14 does not support JDK 25)
* **Android SDK** (`minSdk 24`, `compileSdk 36`)
* **Python 3.12** *(only required if running the FastAPI breed server for Web or Desktop)*

---

## Running the App

### 1. Mobile (Android / iOS) — Offline On-Device AI

On Android and iOS, the breed scanner runs directly on the phone using `assets/model/dog_breed_detector.tflite`—no backend server is required.

```powershell
flutter pub get
flutter run
```

> **Note:** On Android 13+, grant notification permission when prompted on first launch to receive order, vaccination, and Tele-Vet alerts in your phone's notification tray.

### 2. Web / Desktop — With Local FastAPI Backend

Flutter Web and Desktop default to the HTTP `/predict` endpoint (`http://localhost:8000`).

1. Set up and launch the Python backend:

   ```powershell
   python -m venv .venv
   .\.venv\Scripts\python.exe -m pip install -r dog_model/requirements.txt
   .\run_server.ps1
   ```

2. In a second terminal, launch Flutter:

   ```powershell
   flutter pub get
   flutter run -d chrome
   ```

3. Open **AI Scan** and tap **Try the example photo** (top match: `Golden Retriever`).

To point Web, Desktop, or Mobile to a custom hosted backend instead, pass:

```powershell
flutter run --dart-define=BREED_API_URL=https://your-backend.example
```

---

## Building APK & Running Tests

```powershell
# Static analysis & unit/widget tests
flutter analyze
flutter test

# On-device TFLite integration test (with Android device connected)
flutter test integration_test/breed_scan_test.dart -d <device_id>

# Build standalone release APK (output: build/app/outputs/flutter-apk/app-release.apk)
flutter build apk --release
```

---

## AI Breed Model & How It Works on Mobile

### Model Specifications

| Property | Details |
| :--- | :--- |
| **Backbone & Architecture** | `EfficientNetB0` + `GlobalAveragePooling2D` + `Dropout` + `Dense(120)` (`4,203,291` parameters) |
| **Dataset & Classes** | 120 dog breeds from the Stanford Dogs dataset (`assets/model/classes.txt`) |
| **Mobile Model File** | `assets/model/dog_breed_detector.tflite` — Float16 quantized TFLite (`8,432,872` bytes / ~8.0 MB, exported from `dog_model/dog_breed_detector.keras`) |
| **Input Tensor** | `(1, 224, 224, 3)` `float32` RGB in `[0..255]` (rescaling is built into the `EfficientNetB0` graph) |
| **Output Tensor** | `(1, 120)` `float32` probability scores across the 120 breeds |

### Mobile On-Device Pipeline (100% Offline)

On **Android and iOS**, the scanner runs entirely on the phone with **no internet connection or backend server required** (unless overridden with `--dart-define=BREED_API_URL=...`):

1. **Photo Selection (`BreedScannerScreen`)**: Pick an image from the gallery, take a photo with the camera (`image_picker`), or load the bundled sample Golden Retriever photo.
2. **Platform Routing (`lib/features/skin_care/data/breed_classifier.dart`)**: Conditional imports select `breed_classifier_native.dart` on native mobile/desktop targets (`dart:ffi`) and `breed_classifier_web.dart` on Web. On Android/iOS without `BREED_API_URL`, `_TfliteBreedClassifier` handles inference locally.
3. **Lazy Model Initialization**: On the first scan, `tflite_flutter` loads `assets/model/dog_breed_detector.tflite` (`4` CPU threads) and `assets/model/classes.txt` from app assets and attaches an `IsolateInterpreter`.
4. **Background Image Preprocessing (`Isolate.run`)**: Using `package:image`, a background isolate decodes the image bytes, applies EXIF orientation (`bakeOrientation`), converts to 3-channel 8-bit RGB, resizes linearly to `224×224`, and packs a `Float32List` (`[0..255]`) so the UI thread stays responsive.
5. **Background Inference & Top-3 Ranking**: `IsolateInterpreter` executes the model in its worker isolate, and `topBreedMatches` (`breed_match.dart`) formats Stanford Dogs labels (e.g., `n02099601-golden_retriever` → `Golden Retriever`) and displays the top 3 matches rounded to one decimal place.

### Web & Desktop Behavior

On **Flutter Web and Desktop** (or when `BREED_API_URL` is explicitly set), `BreedClassifierHttp` uploads the photo via multipart `POST /predict` to the FastAPI server (`dog_model/app.py`), which runs the Keras model on the server and returns the same top-3 ranked breeds.

> **Scope Note:** Confidence scores reflect how the model ranked the 120 breeds it knows; mixed breeds or photos without a dog will still return the closest ranked matches.
