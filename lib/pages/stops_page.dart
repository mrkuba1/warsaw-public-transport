import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/data/favorites.dart';
import 'package:warsaw_public_transport/pages/stop_departures_page.dart';

class StopsPage extends StatefulWidget {
  const StopsPage({super.key});

  @override
  State<StopsPage> createState() => _StopsPageState();
}

class _StopsPageState extends State<StopsPage> {
  late final Future<BusstopsInfo> _stopsFuture;
  String _query = '';
  List<String> _favoriteIds = [];

  @override
  void initState() {
    super.initState();
    _stopsFuture = loadStops();
    _loadFavorites();
    // gwiazdka moze byc kliknieta tez z mapy, wtedy tez trzeba odswiezyc
    Favorites.changed.addListener(_loadFavorites);
  }

  @override
  void dispose() {
    Favorites.changed.removeListener(_loadFavorites);
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    List<String> ids = await Favorites.getIds();
    if (mounted) {
      setState(() => _favoriteIds = ids);
    }
  }

  // jak nic nie wpisano, ulubione ida na gore listy
  List<StopGroup> _getGroups(BusstopsInfo info) {
    List<StopGroup> groups = info.getStopGroupsByName(_query);
    if (_query.trim().isNotEmpty || _favoriteIds.isEmpty) {
      return groups;
    }

    List<StopGroup> favorites = [];
    for (final id in _favoriteIds) {
      final group = info.getGroupById(id);
      if (group != null) {
        favorites.add(group);
      }
    }
    List<StopGroup> rest =
        groups.where((g) => !_favoriteIds.contains(g.id)).toList();
    return favorites + rest;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Przystanki')),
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
                          leading: _favoriteIds.contains(g.id)
                              ? const Icon(Icons.star, color: Colors.amber)
                              : const Icon(Icons.signpost_outlined),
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
