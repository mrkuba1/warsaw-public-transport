import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/data/core/bus_client.dart';
import 'package:warsaw_public_transport/data/vehicles/models/vehicle.dart';
import 'package:warsaw_public_transport/data/vehicles/models/vehicles.dart';
import 'package:warsaw_public_transport/pages/stop_departures_page.dart';
import 'package:warsaw_public_transport/pages/stop_picker_page.dart';
import 'package:warsaw_public_transport/utils/line_type.dart';
import 'package:warsaw_public_transport/widgets/line_badge.dart';

class MapPage extends StatefulWidget {
  final bool isVisible;
  const MapPage({super.key, this.isVisible = true});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  BusstopsInfo? _stops;
  MapCamera? _camera;
  Timer? _cameraTimer;
  LatLng? _myPosition;

  final BusClient _client = BusClient();
  Timer? _vehiclesTimer;
  Vehicles? _vehicles;
  bool _showVehicles = true;
  bool _loadingVehicles = false;
  bool _vehiclesFailed = false;

  static const LatLng warsawCenter = LatLng(52.2297, 21.0122);
  static const double minZoomStops = 14;
  static const double minZoomPosts = 16;
  static const double minZoomVehicles = 13;
  static const int maxMarkers = 400;
  static const int maxVehicleMarkers = 300;

  @override
  void initState() {
    super.initState();
    loadStops().then((stops) {
      if (mounted) {
        setState(() => _stops = stops);
      }
    });
    _updateVehiclesTimer();
  }

  @override
  void didUpdateWidget(MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isVisible != widget.isVisible) {
      _updateVehiclesTimer();
    }
  }

  @override
  void dispose() {
    _cameraTimer?.cancel();
    _vehiclesTimer?.cancel();
    super.dispose();
  }

  // pojazdy co 15 s, ale tylko jak zakladka Mapa jest na ekranie
  void _updateVehiclesTimer() {
    _vehiclesTimer?.cancel();
    _vehiclesTimer = null;
    if (widget.isVisible && _showVehicles) {
      _loadVehicles();
      _vehiclesTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        _loadVehicles();
      });
    }
  }

  Future<void> _loadVehicles() async {
    if (_loadingVehicles) {
      return;
    }
    _loadingVehicles = true;
    try {
      final vehicles = await _client.getAllVehicles();
      if (mounted) {
        setState(() {
          _vehicles = vehicles;
          _vehiclesFailed = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _vehiclesFailed = true);
      }
    }
    _loadingVehicles = false;
  }

  void _toggleVehicles() {
    setState(() => _showVehicles = !_showVehicles);
    _updateVehiclesTimer();
  }
  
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
          if (!mounted) {
            return;
          }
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

  List<Marker> _buildVehicleMarkers() {
    final camera = _camera;
    final vehicles = _vehicles;
    if (!_showVehicles ||
        camera == null ||
        vehicles == null ||
        camera.zoom < minZoomVehicles) {
      return [];
    }

    List<Marker> markers = [];
    for (final v in vehicles.getFresh(DateTime.now())) {
      if (markers.length >= maxVehicleMarkers) {
        break;
      }
      if (camera.visibleBounds.contains(LatLng(v.latitude, v.longitude))) {
        markers.add(_buildVehicleMarker(v));
      }
    }
    return markers;
  }

  Marker _buildVehicleMarker(Vehicle v) {
    return Marker(
      point: LatLng(v.latitude, v.longitude),
      width: 44,
      height: 24,
      child: GestureDetector(
        onTap: () => _showVehicleSheet(v),
        child: _buildVehicleBadge(v),
      ),
    );
  }

  void _showVehicleSheet(Vehicle v) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LineBadge(line: v.line),
                    const SizedBox(width: 12),
                    Text(
                      v.isTram ? 'Tramwaj' : 'Autobus',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Brygada ${v.brigade}'),
                Text('Numer taborowy ${v.vehicleNumber}'),
                Text('Ostatnia pozycja: ${v.getAgeText(DateTime.now())}'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVehicleBadge(Vehicle v) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: getLineColor(v.line),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        v.line,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getZoomHint(double zoom) {
    if (_showVehicles && zoom < minZoomVehicles) {
      return 'Przybliż, żeby zobaczyć przystanki i pojazdy';
    }
    return 'Przybliż, żeby zobaczyć przystanki';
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
              MarkerLayer(markers: _buildVehicleMarkers()),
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
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Chip(label: Text(_getZoomHint(zoom))),
                    ),
                  if (_showVehicles && _vehiclesFailed)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Chip(
                        avatar: Icon(Icons.error_outline, color: Colors.red),
                        label: Text('Nie udało się pobrać pojazdów'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'pojazdy',
            tooltip: _showVehicles ? 'Ukryj pojazdy' : 'Pokaż pojazdy',
            onPressed: _toggleVehicles,
            child: Icon(_showVehicles
                ? Icons.directions_bus
                : Icons.directions_bus_outlined),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'lokalizacja',
            onPressed: _showMyLocation,
            child: const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }
}
