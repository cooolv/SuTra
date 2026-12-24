import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme.dart';
import '../products/feed.dart';
export 'package:latlong2/latlong.dart' show LatLng;

const cairo = LatLng(30.0444, 31.2357);
final tiles = TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'app.sutra.modest_market');
const credit = SimpleAttributionWidget(source: Text('OpenStreetMap contributors'));

class PickLocation extends StatelessWidget {
  const PickLocation({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اضغط على موقع المتجر')),
        body: FlutterMap(
          options: MapOptions(initialCenter: cairo, initialZoom: 7, onTap: (_, p) => Navigator.pop(context, p)),
          children: [tiles, credit],
        ),
      );
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late final result = FirebaseFirestore.instance.collection('stores').where('status', isEqualTo: 'approved').limit(100).get();
  final controller = MapController();
  LatLng? me;

  Future<void> locate() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw StateError('denied');
    final p = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    setState(() => me = LatLng(p.latitude, p.longitude));
    controller.move(me!, 11);
  }

  void show(String id, Map<String, dynamic> d) {
    final km = me == null ? null : const Distance().as(LengthUnit.Meter, me!, LatLng(d['lat'], d['lng'])) / 1000;
    showModalBottomSheet(
      context: context,
      builder: (c) => ListTile(
        leading: d['logo'] == null ? const Icon(Icons.storefront) : SizedBox(width: 48, child: photo(d['logo'], height: 48)),
        title: Text(d['name']),
        subtitle: Text('${d['address'] ?? d['city']}${km == null ? '' : '\nعلى بعد ${km.toStringAsFixed(1)} كم'}'),
        trailing: FilledButton(onPressed: () => openPage(context, Feed(storeId: id)), child: const Text('فتح')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('خريطة المتاجر')),
        floatingActionButton: FloatingActionButton(tooltip: 'موقعي', onPressed: () => guard(context, locate), child: const Icon(Icons.my_location)),
        body: FutureBuilder(
          future: result,
          builder: (context, s) => FlutterMap(
            mapController: controller,
            options: const MapOptions(initialCenter: cairo, initialZoom: 6),
            children: [
              tiles,
              MarkerLayer(markers: [
                for (final d in s.data?.docs ?? [])
                  if (d.data()['lat'] != null)
                    Marker(point: LatLng(d.data()['lat'], d.data()['lng']), child: IconButton(icon: const Icon(Icons.location_pin, color: Colors.red), onPressed: () => show(d.id, d.data()))),
                if (me != null) Marker(point: me!, child: const Icon(Icons.my_location, color: Colors.blue)),
              ]),
              credit,
            ],
          ),
        ),
      );
}

