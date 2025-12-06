import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class LocationData {
  final double latitude;
  final double longitude;
  final String city;
  final String state;
  final String pincode;
  final DateTime timestamp;

  LocationData({
    required this.latitude,
    required this.longitude,
    this.city = 'Unknown',
    this.state = 'Unknown',
    this.pincode = 'Unknown',
    required this.timestamp,
  });

  LatLng toLatLng() => LatLng(latitude, longitude);

  String get formattedCoordinates =>
      'Lat: ${latitude.toStringAsFixed(6)}, Lon: ${longitude.toStringAsFixed(6)}';

  factory LocationData.fromPosition(Position position, {String city = 'N/A', String state = 'N/A', String pincode = 'N/A'}) {
    return LocationData(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
      state: state,
      pincode: pincode,
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'lat': latitude,
    'lon': longitude,
    'city': city,
    'state': state,
    'pincode': pincode,
    'timestamp': timestamp.toIso8601String(),
  };

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      latitude: json['lat'] as double,
      longitude: json['lon'] as double,
      city: json['city'] as String,
      state: json['state'] as String,
      pincode: json['pincode'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

extension LocationDataX on LocationData {
  String get latLngString =>
      "Lat: ${latitude.toStringAsFixed(6)}, Lon: ${longitude.toStringAsFixed(6)}";

  String get formattedTime =>
      "${timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12}:${timestamp.minute.toString().padLeft(2, '0')} ${timestamp.hour >= 12 ? 'PM' : 'AM'}, ${timestamp.day} ${_monthName(timestamp.month)}";

  String get formattedTimeOnly =>
      "${timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12}:${timestamp.minute.toString().padLeft(2, '0')} ${timestamp.hour >= 12 ? 'PM' : 'AM'}";

  String get formattedDateTime =>
      "${timestamp.day}/${timestamp.month}/${timestamp.year} ${formattedTimeOnly}";

  String _monthName(int month) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return months[month - 1];
  }
}