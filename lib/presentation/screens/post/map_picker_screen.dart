import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_theme.dart';

class MapPickerScreen extends StatefulWidget {
  final LatLng? initial;
  const MapPickerScreen({super.key, this.initial});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _selected;
  final MapController _mapCtrl = MapController();

  @override
  void initState() {
    super.initState();
    _selected = widget.initial ?? const LatLng(20.5937, 78.9629); // India center
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _selected),
            child: const Text('DONE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _selected,
              initialZoom: widget.initial != null ? 14 : 5,
              onTap: (_, point) => setState(() => _selected = point),
            ),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
              MarkerLayer(markers: [
                Marker(
                  point: _selected,
                  width: 60, height: 60,
                  child: const Icon(Icons.location_pin, color: AppTheme.error, size: 50),
                ),
              ]),
            ],
          ),
          Positioned(
            top: 16, left: 16, right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.info_outline, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Tap anywhere on map to pin location')),
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: 16, left: 16, right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  Text('📍 Lat: ${_selected.latitude.toStringAsFixed(6)}'),
                  Text('📍 Lng: ${_selected.longitude.toStringAsFixed(6)}'),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
