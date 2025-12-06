import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/location_data.dart';

const String _historyKey = 'locationHistory';

class LocationViewModel extends ChangeNotifier {
  LocationPermission _permissionStatus = LocationPermission.denied;
  LocationPermission get permissionStatus => _permissionStatus;

  LocationData? _currentLocation;
  LocationData? get currentLocation => _currentLocation;

  final List<LocationData> _locationHistory = [];
  List<LocationData> get locationHistory => List.unmodifiable(_locationHistory);

  bool _isTracking = false;
  bool get isTracking => _isTracking;

  StreamSubscription<Position>? _positionSubscription;

  LocationViewModel() {
    _loadLocationHistory();
    _requestLocationPermission();
  }

  void startTracking() {
    _toggleTracking(true);
  }

  void stopTracking() {
    _toggleTracking(false);
  }

  Future<void> requestPermissions() async {
    await _requestLocationPermission(recheck: true);
  }

  Future<void> _loadLocationHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStrings = prefs.getStringList(_historyKey);

      if (historyStrings != null && historyStrings.isNotEmpty) {
        _locationHistory.clear();
        for (var jsonString in historyStrings) {
          final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
          _locationHistory.add(LocationData.fromJson(jsonMap));
        }
        _currentLocation = _locationHistory.isNotEmpty ? _locationHistory.first : null;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading location history: $e');
    }
  }

  Future<void> _saveLocationHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStrings = _locationHistory
          .take(50)
          .map((loc) => jsonEncode(loc.toJson()))
          .toList();

      await prefs.setStringList(_historyKey, historyStrings);
    } catch (e) {
      debugPrint('Error saving location history: $e');
    }
  }

  Future<void> _requestLocationPermission({bool recheck = false}) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _permissionStatus = LocationPermission.denied;
      notifyListeners();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied || recheck) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) {
        _permissionStatus = permission;
        notifyListeners();
        return;
      }
    }

    _permissionStatus = permission;
    notifyListeners();

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      if (recheck || _isTracking) {
        _toggleTracking(true);
      } else if (_currentLocation == null) {
        await _fetchInitialLocation();
      }
    }
  }

  Future<void> _fetchInitialLocation() async {
    if (_permissionStatus == LocationPermission.denied ||
        _permissionStatus == LocationPermission.deniedForever) {
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      await _processNewLocation(position);
    } catch (e) {
      debugPrint('Error fetching initial location: $e');
    }
  }

  Future<void> _processNewLocation(Position position) async {
    String city = 'N/A', state = 'N/A', pincode = 'N/A';

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 5));

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        city = place.locality ?? place.subAdministrativeArea ?? 'N/A';
        state = place.administrativeArea ?? 'N/A';
        pincode = place.postalCode ?? 'N/A';
      }
    } on TimeoutException {
      debugPrint('Geocoding failed due to timeout. Storing coordinates only.');
    } catch (e) {
      debugPrint('Geocoding failed: $e. Storing coordinates only.');
    }

    final newLocation = LocationData.fromPosition(
      position,
      city: city,
      state: state,
      pincode: pincode,
    );

    _currentLocation = newLocation;

    if (_locationHistory.isEmpty ||
        Geolocator.distanceBetween(
          _locationHistory.first.latitude,
          _locationHistory.first.longitude,
          newLocation.latitude,
          newLocation.longitude,
        ) > 50) {
      _locationHistory.insert(0, newLocation);
    } else {
      if (_locationHistory.isNotEmpty) {
        _locationHistory[0] = newLocation;
      }
    }

    await _saveLocationHistory();
    notifyListeners();
  }

  void _toggleTracking(bool start) {
    if (start) {
      if (_isTracking) return;

      if (_permissionStatus != LocationPermission.whileInUse &&
          _permissionStatus != LocationPermission.always) {
        _requestLocationPermission(recheck: true);
        return;
      }

      _isTracking = true;
      notifyListeners();

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
            (Position position) {
          unawaited(_processNewLocation(position));
        },
        onError: (error) {
          debugPrint('Location stream error: $error');
          _toggleTracking(false);
        },
      );
    } else {
      _positionSubscription?.cancel();
      _positionSubscription = null;
      _isTracking = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }
}