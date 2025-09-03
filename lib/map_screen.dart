import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'firebase_service.dart';

class MapScreen extends StatefulWidget {
  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final FirebaseService firebaseService = FirebaseService();
  final Set<Marker> _markers = {};
  GoogleMapController? _mapController;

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
        data.forEach((key, value) {
          _markers.add(Marker(
            markerId: MarkerId(key),
            position: LatLng(
              value['latitude'],
              value['longitude'],
            ),
            infoWindow: InfoWindow(title: value['timestamp']),
          ));
        });
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Location History Map")),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(0, 0),
          zoom: 2,
        ),
        markers: _markers,
        onMapCreated: (controller) => _mapController = controller,
      ),
    );
  }
}
