import 'package:firebase_database/firebase_database.dart';

class FirebaseService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref("locations");

  Future<void> saveLocation(double lat, double lng, DateTime timestamp) async {
    await _db.push().set({
      "latitude": lat,
      "longitude": lng,
      "timestamp": timestamp.toIso8601String(),
    });
  }

  Query getLocationHistory() {
    return _db.orderByKey();
  }
}
