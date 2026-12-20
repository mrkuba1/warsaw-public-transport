import 'dart:async';

import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/data/core/bus_client.dart';
import 'package:warsaw_public_transport/data/favorites.dart';
import 'package:warsaw_public_transport/data/recent_stops.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroute.dart';

class StopDeparturesPage extends StatefulWidget {
  final StopGroup group;
  final String? initialPost;
  const StopDeparturesPage({super.key, required this.group, this.initialPost});

  @override
  State<StopDeparturesPage> createState() => _StopDeparturesPageState();
}

class _StopDeparturesPageState extends State<StopDeparturesPage> {
  final _client = BusClient();
  late Future<List<BusRoute>> _departuresFuture;
  Timer? _timer;
  DateTime _now = DateTime.now();
  String? _selectedPost;
  int _failed = 0;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _selectedPost = widget.initialPost;
    _departuresFuture = _loadDepartures();
    _loadFavorite();
    RecentStops.add(widget.group.id);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadFavorite() async {
    bool fav = await Favorites.isFavorite(widget.group.id);
    if (mounted) {
      setState(() => _isFavorite = fav);
    }
  }

  Future<void> _toggleFavorite() async {
    bool fav = await Favorites.toggle(widget.group.id);
    if (!mounted) {
      return;
    }
    setState(() => _isFavorite = fav);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(fav ? 'Dodano do ulubionych' : 'Usunięto z ulubionych'),
      duration: const Duration(seconds: 1),
    ));
  }

  Future<List<BusRoute>> _loadDepartures() async {
    _failed = 0;
    List<BusRoute> all = [];

    for (final post in widget.group.posts) {
      try {
        final busstopLines =
            await _client.getBusstopLines(post.id, post.smallid);

        // po 4 naraz, bo przy duzym zespole API odrzuca czesc zapytan
        final lines = busstopLines.lines;
        for (var i = 0; i < lines.length; i += 4) {
          final batch = lines.skip(i).take(4).toList();
          await Future.wait(batch.map((line) async {
            try {
              final busroutes =
                  await _client.getBusRoutes(post.id, post.smallid, line.number);
              for (final route in busroutes.routes) {
                route.setBusLine(line);
                route.setBusstop(post);
                all.add(route);
              }
            } catch (e) {
              _failed++;
            }
          }));
        }
      } catch (e) {
        _failed++;
      }
    }

    if (all.isEmpty && _failed > 0) {
      throw Exception('Nie udało się pobrać odjazdów');
    }

    final limit = DateTime.now().add(const Duration(hours: 3));
    return BusRoute.sortBusRoutesByTime(all)
        .where((route) => route.time.isBefore(limit))
        .toList();
  }

  Future<void> _refresh() async {
    final future = _loadDepartures();
    setState(() {
      _departuresFuture = future;
      _now = DateTime.now();
    });
    try {
      await future;
    } catch (e) {
      // blad i tak pokazuje FutureBuilder, tu tylko zeby nie bylo "Unhandled Exception"
    }
  }

  List<BusRoute> _getVisible(List<BusRoute> departures) {
    final from = _now.subtract(const Duration(minutes: 1));
    return departures
        .where((d) => d.time.isAfter(from))
        .where((d) => _selectedPost == null || d.stop?.smallid == _selectedPost)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group.name),
        actions: [
          IconButton(
            icon: Icon(_isFavorite ? Icons.star : Icons.star_border),
            tooltip: 'Ulubione',
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.group.posts.length > 1) _buildPostChips(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<BusRoute>>(
                future: _departuresFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _buildMessage('Błąd: ${snapshot.error}');
                  }
                  final departures = _getVisible(snapshot.data!);
                  if (departures.isEmpty) {
                    return _buildMessage(
                        'Brak odjazdów w najbliższych 3 godzinach');
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: departures.length + (_failed > 0 ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == departures.length) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Nie wczytało się $_failed rozkładów, lista może być niepełna',
                            style: const TextStyle(color: Colors.red),
                          ),
                        );
                      }
                      final d = departures[i];
                      return ListTile(
                        leading: Text(d.line?.number ?? '?',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        title: Text('→ ${d.destination}'),
                        subtitle: Text(
                            'słupek ${d.stop?.smallid ?? '?'} · ${d.getTimeText()}'),
                        trailing: Text(d.getMinutesText(_now),
                            style: const TextStyle(fontSize: 16)),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostChips() {
    List<Widget> chips = [
      ChoiceChip(
        label: const Text('Wszystkie'),
        selected: _selectedPost == null,
        onSelected: (_) => setState(() => _selectedPost = null),
      ),
    ];
    for (final BusstopInfo post in widget.group.posts) {
      chips.add(ChoiceChip(
        label: Text('${post.smallid} → ${post.destination}'),
        selected: _selectedPost == post.smallid,
        onSelected: (_) => setState(() => _selectedPost = post.smallid),
      ));
    }

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: chips.length,
        separatorBuilder: (context, i) => const SizedBox(width: 8),
        itemBuilder: (context, i) => chips[i],
      ),
    );
  }

  Widget _buildMessage(String text) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
