import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:warsaw_public_transport/data/core/bus_client.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroute.dart';
import 'package:warsaw_public_transport/data/vehicles/models/vehicle.dart';
import 'package:warsaw_public_transport/utils/line_type.dart';
import 'package:warsaw_public_transport/widgets/line_badge.dart';
import 'package:warsaw_public_transport/widgets/vehicle_badge.dart';

// pojazd, ktory zrobi ten kurs = ta sama linia i brygada co w rozkladzie
class VehiclePage extends StatefulWidget {
  final BusRoute departure;
  const VehiclePage({super.key, required this.departure});

  @override
  State<VehiclePage> createState() => _VehiclePageState();
}

class _VehiclePageState extends State<VehiclePage> {
  final BusClient _client = BusClient();
  final MapController _mapController = MapController();
  Timer? _timer;
  Vehicle? _vehicle;
  bool _loading = true;
  bool _failed = false;
  bool _mapReady = false;
  bool _centered = false;

  static const LatLng warsawCenter = LatLng(52.2297, 21.0122);

  String get _line => widget.departure.line?.number ?? '';

  bool get _hasPositions {
    LineType type = getLineType(_line);
    return type != LineType.metro && type != LineType.train;
  }

  @override
  void initState() {
    super.initState();
    if (_hasPositions) {
      _load();
      _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final vehicles = await _client.getVehicles(
          trams: getLineType(_line) == LineType.tram);
      final vehicle = vehicles.findByBrigade(
          _line, widget.departure.team, DateTime.now());
      if (!mounted) {
        return;
      }
      setState(() {
        _vehicle = vehicle;
        _loading = false;
        _failed = false;
      });
      if (!_centered) {
        _centerOnVehicle();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  void _centerOnVehicle() {
    final vehicle = _vehicle;
    if (vehicle == null || !_mapReady) {
      return;
    }
    _centered = true;
    _mapController.move(LatLng(vehicle.latitude, vehicle.longitude), 15);
  }

  LatLng? _getStopPoint() {
    final stop = widget.departure.stop;
    if (stop == null || !stop.hasPosition) {
      return null;
    }
    return LatLng(stop.latitude, stop.longitude);
  }

  String _getStatusText() {
    if (!_hasPositions) {
      return 'Metro i pociągi nie wysyłają pozycji.';
    }
    if (_loading) {
      return 'Szukam pojazdu...';
    }
    if (_failed) {
      return 'Nie udało się pobrać pozycji, spróbuję znowu za 15 s.';
    }
    final vehicle = _vehicle;
    if (vehicle == null) {
      return 'Nie widać tego kursu na mapie. Może jeszcze nie wyjechał '
          'z zajezdni albo nie wysyła pozycji.';
    }
    return 'Brygada ${vehicle.brigade} · pojazd ${vehicle.vehicleNumber} · '
        '${vehicle.getAgeText(DateTime.now())}';
  }

  List<Marker> _buildMarkers() {
    List<Marker> markers = [];
    final stopPoint = _getStopPoint();
    if (stopPoint != null) {
      markers.add(Marker(
        point: stopPoint,
        width: 22,
        height: 22,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.green.shade800, width: 4),
          ),
        ),
      ));
    }
    final vehicle = _vehicle;
    if (vehicle != null) {
      markers.add(Marker(
        point: LatLng(vehicle.latitude, vehicle.longitude),
        width: 44,
        height: 24,
        child: VehicleBadge(line: vehicle.line),
      ));
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.departure;
    return Scaffold(
      appBar: AppBar(title: Text('Linia $_line → ${d.destination}')),
      body: Column(
        children: [
          ListTile(
            leading: LineBadge(line: _line),
            title: Text(
                'Odjazd ${d.getTimeText()} (${d.getMinutesText(DateTime.now())})'),
            subtitle: Text(_getStatusText()),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _getStopPoint() ?? warsawCenter,
                initialZoom: 15,
                minZoom: 9,
                maxZoom: 19,
                onMapReady: () {
                  _mapReady = true;
                  _centerOnVehicle();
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
                MarkerLayer(markers: _buildMarkers()),
                const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _vehicle == null
          ? null
          : FloatingActionButton(
              tooltip: 'Pokaż pojazd',
              onPressed: () {
                _centered = false;
                _centerOnVehicle();
              },
              child: const Icon(Icons.center_focus_strong),
            ),
    );
  }
}
