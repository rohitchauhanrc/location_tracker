import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../viewmodels/location_viewmodel.dart';
import '../models/location_data.dart';

class LocationTrackerScreen extends StatefulWidget {
  final VoidCallback onThemeToggle;

  const LocationTrackerScreen({super.key, required this.onThemeToggle});

  @override
  State<LocationTrackerScreen> createState() => _LocationTrackerScreenState();
}

class _LocationTrackerScreenState extends State<LocationTrackerScreen> {
  GoogleMapController? _mapController;
  LocationData? _lastKnownLocation;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _checkLocationUpdate(LocationData? newLocation) {
    if (newLocation != null && _mapController != null) {
      final latLng = newLocation.toLatLng();

      if (_lastKnownLocation == null ||
          Geolocator.distanceBetween(
            _lastKnownLocation!.latitude,
            _lastKnownLocation!.longitude,
            newLocation.latitude,
            newLocation.longitude,
          ) > 5) {
        _mapController!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: latLng, zoom: 16.5),
          ),
        );
        _lastKnownLocation = newLocation;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Tracker'),
        elevation: 0,
        actions: [
          // Theme Toggle
          IconButton(
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: widget.onThemeToggle,
          ),
        ],
      ),
      body: Consumer<LocationViewModel>(
        builder: (context, viewModel, child) {
          return Selector<LocationViewModel, LocationData?>(
            selector: (_, vm) => vm.currentLocation,
            builder: (context, location, __) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _checkLocationUpdate(location);
              });

              return SingleChildScrollView(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0, bottom: 80.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Permission Status
                    _buildPermissionCard(context, viewModel.permissionStatus),
                    const SizedBox(height: 16),

                    // 2. Current Location Details
                    _buildCurrentLocationCard(context, viewModel.currentLocation),
                    const SizedBox(height: 16),

                    // 3. Live Map
                    if (viewModel.currentLocation != null &&
                        (viewModel.permissionStatus == LocationPermission.whileInUse ||
                            viewModel.permissionStatus == LocationPermission.always))
                      _buildMapView(
                        context,
                        viewModel.currentLocation!,
                        viewModel.locationHistory,
                      ),

                    const SizedBox(height: 24),

                    // 4. Location History
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        'Location History (${viewModel.locationHistory.length})',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    _buildHistoryList(context, viewModel.locationHistory),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }


  Widget _buildFAB() {
    final viewModel = Provider.of<LocationViewModel>(context);
    final isPermitted = viewModel.permissionStatus == LocationPermission.whileInUse ||
        viewModel.permissionStatus == LocationPermission.always;
    final isDeniedForever = viewModel.permissionStatus == LocationPermission.deniedForever;

    if (viewModel.isTracking) {
      return FloatingActionButton.extended(
        onPressed: viewModel.stopTracking,
        label: const Text('Stop Tracking'),
        icon: const Icon(Icons.pause),
        backgroundColor: Colors.red.shade600,
      );
    } else if (isPermitted) {
      return FloatingActionButton.extended(
        onPressed: viewModel.startTracking,
        label: const Text('Start Tracking'),
        icon: const Icon(Icons.play_arrow),
        backgroundColor: Colors.green.shade600,
      );
    } else if (isDeniedForever) {
      return FloatingActionButton.extended(
        onPressed: () {
          debugPrint('User must manually open app settings to change permissions.');
        },
        label: const Text('Open App Settings'),
        icon: const Icon(Icons.settings),
        backgroundColor: Colors.grey.shade600,
      );
    }
    else {
      return FloatingActionButton.extended(
        onPressed: viewModel.requestPermissions,
        label: const Text('Request Permissions'),
        icon: const Icon(Icons.my_location),
        backgroundColor: Theme.of(context).primaryColor,
      );
    }
  }

  Widget _buildPermissionCard(BuildContext context, LocationPermission status) {
    IconData icon;
    Color color;
    String statusText;

    switch (status) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        icon = Icons.check_circle_outline;
        color = Colors.green.shade700;
        statusText = 'Granted (${status.name})';
        break;
      case LocationPermission.denied:
        icon = Icons.warning_amber_rounded;
        color = Colors.orange.shade700;
        statusText = 'Denied';
        break;
      case LocationPermission.deniedForever:
        icon = Icons.error_outline;
        color = Colors.red.shade700;
        statusText = 'Permanently Denied';
        break;
      default:
        icon = Icons.help_outline;
        color = Colors.blueGrey;
        statusText = 'Checking...';
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Location Access',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(color: color, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLocationCard(BuildContext context, LocationData? location) {
    if (location == null) {
      return Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Text('Waiting for initial location data...', style: TextStyle(fontStyle: FontStyle.italic)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Location Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const Divider(height: 24),
            _buildDetailRow('Coordinates', location.formattedCoordinates, Icons.location_on_outlined),
            _buildDetailRow('City', location.city, Icons.location_city_outlined),
            _buildDetailRow('State', location.state, Icons.map_outlined),
            _buildDetailRow('Pincode', location.pincode, Icons.pin_drop_outlined),
            const Divider(height: 24),
            _buildDetailRow(
              'Updated',
              DateFormat('hh:mm:ss a, dd MMM').format(location.timestamp),
              Icons.access_time,
              isTimestamp: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String title, String value, IconData icon, {bool isTimestamp = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: isTimestamp ? Colors.blueGrey.shade400 : Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 12),
          SizedBox(
            width: 80,
            child: Text(
              title,
              style: TextStyle(
                fontWeight: isTimestamp ? FontWeight.normal : FontWeight.w600,
                color: isTimestamp ? Colors.blueGrey.shade400 : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: isTimestamp
                  ? TextStyle(fontStyle: FontStyle.italic, color: Colors.blueGrey.shade400)
                  : const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildMapView(BuildContext context, LocationData current, List<LocationData> history) {
    final Set<Marker> markers = {
      Marker(
        markerId: const MarkerId('current'),
        position: current.toLatLng(),
        infoWindow: InfoWindow(title: 'You are here', snippet: '${current.city}, ${current.state}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    };

    final List<LatLng> pathPoints = history.reversed.map((loc) => loc.toLatLng()).toList();

    final Set<Polyline> polylines = {
      if (pathPoints.length >= 2)
        Polyline(
          polylineId: const PolylineId('path'),
          points: pathPoints,
          color: Theme.of(context).colorScheme.error, // Use a themed color
          width: 5,
          patterns: [PatternItem.dash(20), PatternItem.gap(10)],
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(
            'Live Map • Tracked Path',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 350,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: GoogleMap(
                gestureRecognizers: {
                  Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                },
                mapType: MapType.normal,
                initialCameraPosition: CameraPosition(target: current.toLatLng(), zoom: 16),
                markers: markers,
                polylines: polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                zoomControlsEnabled: true,
                compassEnabled: true,
                mapToolbarEnabled: false,
                onMapCreated: (GoogleMapController controller) {
                  _mapController = controller;
                  _checkLocationUpdate(current);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildHistoryList(BuildContext context, List<LocationData> history) {
    if (history.isEmpty) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No history yet. Start tracking to record locations.')
          )
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final loc = history[index];
        final isCurrent = index == 0;
        final title = loc.city.isEmpty || loc.city == 'N/A'
            ? 'Location Record (Geocoding Unavailable)'
            : loc.city;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Container(
            decoration: BoxDecoration(
              color: isCurrent
                  ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5)
                  : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isCurrent ? [
                BoxShadow(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                )
              ] : null,
              border: isCurrent ? Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.4)) : null,
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Icon(
                isCurrent ? Icons.my_location : Icons.history,
                color: isCurrent ? Theme.of(context).colorScheme.primary : Colors.grey.shade600,
                size: 24,
              ),
              title: Text(
                title,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                loc.formattedCoordinates,
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: isCurrent ? Theme.of(context).colorScheme.primary : Colors.grey.shade500,
                ),
              ),
              trailing: Text(
                DateFormat('HH:mm:ss').format(loc.timestamp),
                style: TextStyle(
                  fontSize: 12,
                  color: isCurrent ? Theme.of(context).colorScheme.primary : Colors.blueGrey.shade400,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}