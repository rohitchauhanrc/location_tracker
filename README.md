# 🗺️ Flutter Location Tracker Application

This is a modern, performant Flutter application designed to continuously track and visualize a user's geographical location, maintaining a persistent history of movement. It is built using the **Model-View-ViewModel (MVVM)** architectural pattern for clean separation of concerns and uses a suite of mobile-focused packages.

## 🚀 Key Features

* **Real-time Tracking:** Uses `geolocator` streams with a distance filter for efficient, low-power location updates.
* **Live Map Visualization:** Displays the current location and the historical path on a `GoogleMap`.
* **Persistent History:** Stores location data locally using `shared_preferences`.
* **Robust Geocoding:** Handles network timeouts during address lookup to prevent application stalling.
* **Dynamic Permissions:** Manages all location permission states, including Denied and Permanently Denied.

## 🛠️ Core Technology Stack

The application relies on the following major packages:

| Package | Purpose | Role in Architecture |
| :--- | :--- | :--- |
| **`Maps_flutter`** | Displays map markers and polylines. | **View** layer dependency. |
| **`geolocator`** | Handles GPS acquisition and location stream management. | **ViewModel** core dependency. |
| **`geocoding`** | Converts Lat/Lon coordinates into address components (city, state). | **ViewModel** utility. |
| **`shared_preferences`** | Simple, persistent local storage for history. | **ViewModel** persistence. |
| **`provider`** | State management to connect ViewModel to the View. | **View** dependency for reactive updates. |

## 🏗️ Project Structure

The code is organized into three logical layers, reflecting the MVVM pattern:

### 1. Model (`location_data.dart`)
* **`LocationData` Class:** Defines the core data structure (latitude, longitude, city, state, pincode, timestamp).
* **Serialization:** Includes `toJson()` and `fromJson` for saving/loading data to local storage.
* **Convenience:** Contains utility methods like `toLatLng()` for easy integration with `Maps_flutter`.

### 2. ViewModel (`location_viewmodel.dart`)
* **`LocationViewModel` (ChangeNotifier):** The single source of truth for the app state.
* **Logic:** Manages location stream (`_positionSubscription`), permission requests, and the complex logic for **history aggregation** (only recording a new point if the user moves > 50 meters).
* **Resilience:** Implements a **timeout** mechanism on the `geocoding` request to ensure tracking continues even if network connectivity is poor.

### 3. View (`location_tracker_screen.dart`)
* **`LocationTrackerScreen` (StatefulWidget):** The UI layer responsible for displaying the state provided by the ViewModel.
* **Efficiency:** Uses **`Selector`** to ensure that map camera movements are only triggered when the `currentLocation` explicitly changes, minimizing unnecessary UI rebuilds.
* **Modern UI:** Features a dynamic Floating Action Button (FAB) that adapts its action based on the current tracking and permission status, providing clear user feedback.

## ⚙️ Key Architectural Decisions

1.  **Optimized Tracking:** The `geolocator` stream is set with a **10-meter distance filter**. This significantly reduces the frequency of system wake-ups and saves battery life compared to simple time-based polling.
2.  **Decoupled Map Updates:** The map camera logic (`_checkLocationUpdate`) is separate from the main state listening. It uses `Geolocator.distanceBetween` locally to only animate the map if the new position is more than **5 meters** away from the last known map position, creating a smooth visual experience.
3.  **Error Handling:** The ViewModel explicitly handles `TimeoutException` during geocoding. This ensures the application prioritizes recording the fundamental coordinate data over blocking the tracking stream to wait for an address lookup.