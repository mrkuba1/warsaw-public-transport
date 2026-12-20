import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/pages/stop_departures_page.dart';
import 'package:warsaw_public_transport/utils/geo.dart';
import 'package:warsaw_public_transport/utils/location.dart';

// przystanki do 1,5 km od miejsca, w ktorym jestem
class NearbyStopsPage extends StatefulWidget {
  const NearbyStopsPage({super.key});

  @override
  State<NearbyStopsPage> createState() => _NearbyStopsPageState();
}

class _NearbyStopsPageState extends State<NearbyStopsPage> {
  late Future<List<StopGroup>> _nearbyFuture;
  Position? _position;

  @override
  void initState() {
    super.initState();
    _nearbyFuture = _loadNearby();
  }

  Future<List<StopGroup>> _loadNearby() async {
    final position = await getMyPosition();
    final stops = await loadStops();
    _position = position;
    return stops.getNearestGroups(position.latitude, position.longitude);
  }

  void _retry() {
    setState(() {
      _nearbyFuture = _loadNearby();
    });
  }

  String _getDistanceText(StopGroup group) {
    final position = _position;
    if (position == null) {
      return '';
    }
    double meters = distanceInMeters(position.latitude, position.longitude,
        group.latitude, group.longitude);
    return formatDistance(meters);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('W pobliżu')),
      body: FutureBuilder<List<StopGroup>>(
        future: _nearbyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString()),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: const Text('Spróbuj ponownie'),
                  ),
                ],
              ),
            );
          }
          final groups = snapshot.data!;
          if (groups.isEmpty) {
            return const Center(
                child: Text('Brak przystanków w promieniu 1,5 km'));
          }
          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, i) {
              final g = groups[i];
              return ListTile(
                leading: const Icon(Icons.near_me),
                title: Text(g.name),
                subtitle: Text(
                  g.getDestinations().join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(_getDistanceText(g)),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StopDeparturesPage(group: g),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
