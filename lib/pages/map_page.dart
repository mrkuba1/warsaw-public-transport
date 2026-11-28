import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/pages/stop_departures_page.dart';
import 'package:warsaw_public_transport/pages/stop_picker_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  BusstopsInfo? _stops;
  MapCamera? _camera;
  Timer? _cameraTimer;
  LatLng? _myPosition;

  static const LatLng warsawCenter = LatLng(52.2297, 21.0122);
  static const double minZoomStops = 14;
  static const double minZoomPosts = 16;
  static const int maxMarkers = 400;

  @override
  void initState() {
    super.initState();
    loadStops().then((stops) {
      if (mounted) {
        setState(() => _stops = stops);
      }
    });
  }

  @override
  void dispose() {
    _cameraTimer?.cancel();
    super.dispose();
  }

  // mapa wola to przy kazdym ruchu, wiec przeliczamy markery dopiero jak ruch sie zatrzyma
  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _cameraTimer?.cancel();
    _cameraTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() => _camera = camera);
      }
    });
  }

  Future<void> _showMyLocation() async {
    String? error;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        error = 'Lokalizacja jest wyłączona';
      } else {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          error = 'Brak zgody na lokalizację';
        } else {
          final position = await Geolocator.getCurrentPosition();
          final point = LatLng(position.latitude, position.longitude);
          setState(() => _myPosition = point);
          _mapController.move(point, 16);
        }
      }
    } catch (e) {
      error = 'Nie udało się ustalić lokalizacji';
    }

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _search() async {
    final group = await Navigator.push<StopGroup>(
      context,
      MaterialPageRoute(builder: (context) => const StopPickerPage()),
    );
    if (group == null || !mounted) {
      return;
    }
    if (group.hasPosition) {
      _mapController.move(LatLng(group.latitude, group.longitude), 17);
    }
    _showStopSheet(group);
  }

  void _openDepartures(StopGroup group, String? post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StopDeparturesPage(group: group, initialPost: post),
      ),
    );
  }

  void _showStopSheet(StopGroup group, {String? post}) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(group.name,
                    style: Theme.of(sheetContext).textTheme.titleLarge),
              ),
              for (final p in group.posts)
                ListTile(
                  leading: Icon(
                    Icons.signpost,
                    color: p.smallid == post ? Colors.green : null,
                  ),
                  title: Text('Słupek ${p.smallid}'),
                  subtitle: Text('→ ${p.destination}'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openDepartures(group, p.smallid);
                  },
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _openDepartures(group, null);
                    },
                    child: const Text('Wszystkie odjazdy'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Marker> _buildStopMarkers() {
    final camera = _camera;
    final stops = _stops;
    if (camera == null || stops == null || camera.zoom < minZoomStops) {
      return [];
    }

    final b = camera.visibleBounds;
    List<Marker> markers = [];

    if (camera.zoom >= minZoomPosts) {
      for (final post in stops.getStopsInBounds(b.south, b.west, b.north, b.east)) {
        if (markers.length >= maxMarkers) {
          break;
        }
        final group = stops.getGroupById(post.id);
        if (group == null) {
          continue;
        }
        markers.add(Marker(
          point: LatLng(post.latitude, post.longitude),
          width: 28,
          height: 28,
          child: GestureDetector(
            onTap: () => _showStopSheet(group, post: post.smallid),
            child: _buildDot(16),
          ),
        ));
      }
    } else {
      for (final group
          in stops.getGroupsInBounds(b.south, b.west, b.north, b.east)) {
        if (markers.length >= maxMarkers) {
          break;
        }
        markers.add(Marker(
          point: LatLng(group.latitude, group.longitude),
          width: 22,
          height: 22,
          child: GestureDetector(
            onTap: () => _showStopSheet(group),
            child: _buildDot(11),
          ),
        ));
      }
    }
    return markers;
  }

  Widget _buildDot(double size) {
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.green.shade800, width: 3),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zoom = _camera?.zoom ?? 0;
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: warsawCenter,
              initialZoom: 15,
              minZoom: 9,
              maxZoom: 19,
              onPositionChanged: _onPositionChanged,
              onMapReady: () {
                setState(() => _camera = _mapController.camera);
              },
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.warsaw_public_transport',
              ),
              MarkerLayer(markers: _buildStopMarkers()),
              if (_myPosition != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _myPosition!,
                    width: 22,
                    height: 22,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                ]),
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Material(
                    elevation: 3,
                    borderRadius: BorderRadius.circular(28),
                    child: ListTile(
                      leading: const Icon(Icons.search),
                      title: const Text('Szukaj przystanku'),
                      onTap: _search,
                    ),
                  ),
                  if (_camera != null && zoom < minZoomStops)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Chip(label: Text('Przybliż, żeby zobaczyć przystanki')),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showMyLocation,
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
