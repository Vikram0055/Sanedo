import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

void main() => runApp(MaterialApp(
      title: 'Sanedo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF007C7C)),
      home: const Home(),
    ));

class Vehicle {
  const Vehicle(this.name, this.icon, this.base, this.perKm);
  final String name;
  final IconData icon;
  final int base, perKm;
}

// Demo rate, apne hisab se badlein
const vehicles = [
  Vehicle('Bike', Icons.two_wheeler, 20, 6),
  Vehicle('Auto', Icons.electric_rickshaw, 30, 10),
  Vehicle('Cab', Icons.local_taxi, 60, 16),
];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const sanchore = LatLng(24.75, 71.77); // andazan center
  final map = MapController();
  LatLng? pickup, drop;
  int selected = 0;

  void say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return say('Phone ki location (GPS) on karein');
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        return say('Location permission dein');
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => pickup = LatLng(pos.latitude, pos.longitude));
      map.move(pickup!, 16);
    } catch (e) {
      if (mounted) say('Location nahi mili, map par tap karein');
    }
  }

  // Seedhi doori, sadak ki doori isse zyada hogi
  double get km =>
      const Distance().as(LengthUnit.Meter, pickup!, drop!) / 1000;
  int fare(Vehicle v) => (v.base + v.perKm * km).round();

  Marker pin(LatLng at, Color color) => Marker(
        point: at,
        width: 40,
        height: 40,
        alignment: Alignment.topCenter,
        child: Icon(Icons.location_pin, color: color, size: 40),
      );

  @override
  Widget build(BuildContext context) {
    final ready = pickup != null && drop != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Sanedo')),
      body: Column(children: [
        Expanded(
          child: FlutterMap(
            mapController: map,
            options: MapOptions(
              initialCenter: sanchore,
              initialZoom: 14,
              onTap: (_, point) => setState(() {
                if (pickup == null) {
                  pickup = point;
                } else {
                  drop = point;
                }
              }),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sanedo.sanedo',
              ),
              if (ready)
                PolylineLayer(polylines: [
                  Polyline(points: [pickup!, drop!], strokeWidth: 4),
                ]),
              MarkerLayer(markers: [
                if (pickup != null) pin(pickup!, Colors.green),
                if (drop != null) pin(drop!, Colors.red),
              ]),
              const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors')),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(pickup == null
                  ? 'Pickup ke liye map par tap karein'
                  : drop == null
                      ? 'Ab drop jagah par tap karein'
                      : 'Doori lagbhag ${km.toStringAsFixed(1)} km'),
              if (ready)
                for (var i = 0; i < vehicles.length; i++)
                  ListTile(
                    selected: i == selected,
                    leading: Icon(vehicles[i].icon),
                    title: Text(vehicles[i].name),
                    trailing: Text('₹${fare(vehicles[i])}'),
                    onTap: () => setState(() => selected = i),
                  ),
              Row(children: [
                TextButton(
                  onPressed: () => setState(() => pickup = drop = null),
                  child: const Text('Reset'),
                ),
                IconButton(
                    onPressed: locate, icon: const Icon(Icons.my_location)),
                Expanded(
                  child: FilledButton(
                    onPressed: ready
                        ? () => say('Captain booking agle step mein judegi')
                        : null,
                    child: const Text('Book karein'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
