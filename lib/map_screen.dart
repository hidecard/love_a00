import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'firebase_service.dart';
import 'location_service.dart';

class MapScreen extends StatefulWidget {
  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final FirebaseService firebaseService = FirebaseService();
  final LocationService locationService = LocationService();
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  GoogleMapController? _mapController;
  bool isLoading = true;
  int totalLocations = 0;

  @override
  void initState() {
    super.initState();
    loadLocationHistory();
  }

  void loadLocationHistory() {
    firebaseService.getLocationHistory().onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        _markers.clear();
        _polylines.clear();

        List<LatLng> polylinePoints = [];
        List<MapEntry> sortedEntries = data.entries.toList()
          ..sort((a, b) => a.value['timestamp'].compareTo(b.value['timestamp']));

        for (int i = 0; i < sortedEntries.length; i++) {
          final entry = sortedEntries[i];
          final location = entry.value;
          final position = LatLng(location['latitude'], location['longitude']);

          polylinePoints.add(position);

          _markers.add(Marker(
            markerId: MarkerId(entry.key),
            position: position,
            infoWindow: InfoWindow(
              title: 'Location ${i + 1}',
              snippet: DateTime.parse(location['timestamp']).toString().substring(0, 16),
            ),
            icon: i == sortedEntries.length - 1
                ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen)
                : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ));
        }

        if (polylinePoints.length > 1) {
          _polylines.add(Polyline(
            polylineId: PolylineId('location_path'),
            points: polylinePoints,
            color: Colors.blue,
            width: 3,
          ));
        }

        setState(() {
          totalLocations = sortedEntries.length;
          isLoading = false;
        });

        // Move camera to the latest location
        if (polylinePoints.isNotEmpty && _mapController != null) {
          _mapController!.animateCamera(
            CameraUpdate.newLatLngZoom(polylinePoints.last, 15),
          );
        }
      } else {
        setState(() {
          isLoading = false;
        });
      }
    });
  }

  void _goToCurrentLocation() async {
    try {
      Position position = await locationService.getCurrentLocation();
      if (_mapController != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            15,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get current location: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Location History"),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (totalLocations > 0)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '$totalLocations points',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          if (isLoading)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading location history...'),
                ],
              ),
            )
          else
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(16.8661, 96.1951), // Yangon, Myanmar
                zoom: 10,
              ),
              markers: _markers,
              polylines: _polylines,
              onMapCreated: (controller) => _mapController = controller,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              mapType: MapType.normal,
            ),
          if (!isLoading && totalLocations == 0)
            Center(
              child: Card(
                margin: EdgeInsets.all(16),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_off, size: 48, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No location history found',
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Start tracking from the home screen to see your location history here',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _goToCurrentLocation,
        child: Icon(Icons.my_location),
        tooltip: 'Go to current location',
      ),
    );
  }
}
