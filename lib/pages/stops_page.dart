import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/data/favorites.dart';
import 'package:warsaw_public_transport/data/recent_stops.dart';
import 'package:warsaw_public_transport/pages/nearby_stops_page.dart';
import 'package:warsaw_public_transport/pages/stop_departures_page.dart';
import 'package:warsaw_public_transport/utils/greeting.dart';

class StopsPage extends StatefulWidget {
  const StopsPage({super.key});

  @override
  State<StopsPage> createState() => _StopsPageState();
}

class _StopsPageState extends State<StopsPage> {
  late final Future<BusstopsInfo> _stopsFuture;
  String _query = '';
  List<String> _favoriteIds = [];
  List<String> _recentIds = [];

  @override
  void initState() {
    super.initState();
    _stopsFuture = loadStops();
    _loadSavedStops();
    // gwiazdka moze byc kliknieta tez z mapy, wtedy tez trzeba odswiezyc
    Favorites.changed.addListener(_loadSavedStops);
    RecentStops.changed.addListener(_loadSavedStops);
  }

  @override
  void dispose() {
    Favorites.changed.removeListener(_loadSavedStops);
    RecentStops.changed.removeListener(_loadSavedStops);
    super.dispose();
  }

  Future<void> _loadSavedStops() async {
    List<String> favorites = await Favorites.getIds();
    List<String> recent = await RecentStops.getIds();
    if (mounted) {
      setState(() {
        _favoriteIds = favorites;
        _recentIds = recent;
      });
    }
  }

  // jak nic nie wpisano: najpierw ulubione, potem ostatnio ogladane, potem reszta
  List<StopGroup> _getGroups(BusstopsInfo info) {
    List<StopGroup> groups = info.getStopGroupsByName(_query);
    if (_query.trim().isNotEmpty) {
      return groups;
    }

    List<String> topIds = [];
    topIds.addAll(_favoriteIds);
    for (final id in _recentIds) {
      if (!topIds.contains(id)) {
        topIds.add(id);
      }
    }
    if (topIds.isEmpty) {
      return groups;
    }

    List<StopGroup> top = [];
    for (final id in topIds) {
      final group = info.getGroupById(id);
      if (group != null) {
        top.add(group);
      }
    }
    List<StopGroup> rest = groups.where((g) => !topIds.contains(g.id)).toList();
    return top + rest;
  }

  Widget _buildLeadingIcon(StopGroup group) {
    if (_favoriteIds.contains(group.id)) {
      return const Icon(Icons.star, color: Colors.amber);
    }
    if (_recentIds.contains(group.id)) {
      return const Icon(Icons.history);
    }
    return const Icon(Icons.signpost_outlined);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(getGreeting(DateTime.now())),
        actions: [
          IconButton(
            icon: const Icon(Icons.near_me),
            tooltip: 'W pobliżu',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NearbyStopsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Szukaj przystanku',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() => _query = value);
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<BusstopsInfo>(
                future: _stopsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Błąd: ${snapshot.error}'));
                  }
                  final groups = _getGroups(snapshot.data!);
                  if (groups.isEmpty) {
                    return const Center(child: Text('Nie ma takiego przystanku'));
                  }
                  return ListView.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, i) {
                        final g = groups[i];
                        return ListTile(
                          leading: _buildLeadingIcon(g),
                          title: Text(g.name),
                          subtitle: Text(
                            g.getDestinations().join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text('${g.posts.length} sł.'),
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      StopDeparturesPage(group: g),
                                ));
                          },
                        );
                      });
                }),
          )
        ],
      ),
    );
  }
}
