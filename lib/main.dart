import 'dart:async';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:firebase_core/firebase_core.dart';
import 'location_service.dart';
import 'firebase_service.dart';
import 'firebase_options.dart';
import 'map_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await initializeService();
  runApp(MyApp());
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'my_channel_id',
      initialNotificationTitle: 'Location Tracking',
      initialNotificationContent: 'Tracking location in background',
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );

  service.startService();
}

bool onIosBackground(ServiceInstance service) {
  return true;
}

void onStart(ServiceInstance service) {
  final locationService = LocationService();
  final firebaseService = FirebaseService();

  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
  }

  Timer.periodic(Duration(seconds: 10), (timer) async {
    var position = await locationService.getCurrentLocation();
    await firebaseService.saveLocation(
        position.latitude, position.longitude, DateTime.now());
  });
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Location Tracker',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseService firebaseService = FirebaseService();
  final LocationService locationService = LocationService();
  bool isServiceRunning = false;
  String? lastLocation;

  @override
  void initState() {
    super.initState();
    checkServiceStatus();
    listenToLocationUpdates();
  }

  void checkServiceStatus() {
    FlutterBackgroundService().isRunning().then((running) {
      setState(() {
        isServiceRunning = running;
      });
    });
  }

  void listenToLocationUpdates() {
    firebaseService.getLocationHistory().limitToLast(1).onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        final latestLocation = data.values.first;
        setState(() {
          lastLocation = "${latestLocation['latitude'].toStringAsFixed(6)}, ${latestLocation['longitude'].toStringAsFixed(6)}";
        });
      }
    });
  }

  void toggleService() {
    if (isServiceRunning) {
      FlutterBackgroundService().invoke('stopService');
    } else {
      FlutterBackgroundService().startService();
    }
    setState(() {
      isServiceRunning = !isServiceRunning;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Location Tracker'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      isServiceRunning ? Icons.location_on : Icons.location_off,
                      size: 48,
                      color: isServiceRunning ? Colors.green : Colors.red,
                    ),
                    SizedBox(height: 8),
                    Text(
                      isServiceRunning ? 'Location Tracking Active' : 'Location Tracking Stopped',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      isServiceRunning ? 'App is tracking your location in the background' : 'Tap start to begin tracking',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            if (lastLocation != null) ..[
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Last Known Location:',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: 8),
                      Text(
                        lastLocation!,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
            ],
            ElevatedButton.icon(
              onPressed: toggleService,
              icon: Icon(isServiceRunning ? Icons.stop : Icons.play_arrow),
              label: Text(isServiceRunning ? 'Stop Tracking' : 'Start Tracking'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
                backgroundColor: isServiceRunning ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MapScreen()),
                );
              },
              icon: Icon(Icons.map),
              label: Text('View Location History'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            Spacer(),
            Text(
              'Location data is stored securely in Firebase',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
