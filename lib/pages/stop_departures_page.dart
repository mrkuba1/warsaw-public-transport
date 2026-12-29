import 'dart:async';

import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/data/core/bus_client.dart';
import 'package:warsaw_public_transport/data/favorites.dart';
import 'package:warsaw_public_transport/data/recent_stops.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroute.dart';
import 'package:warsaw_public_transport/pages/vehicle_page.dart';
import 'package:warsaw_public_transport/utils/line_type.dart';
import 'package:warsaw_public_transport/widgets/line_badge.dart';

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
  String? _selectedLine;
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
    }
  }

  List<BusRoute> _getVisible(List<BusRoute> departures) {
    final from = _now.subtract(const Duration(minutes: 1));
    return departures
        .where((d) => d.time.isAfter(from))
        .where((d) => _selectedPost == null || d.stop?.smallid == _selectedPost)
        .where((d) => _selectedLine == null || d.line?.number == _selectedLine)
        .toList();
  }

  // linie, ktore odjezdzaja z wybranego slupka (albo z calego zespolu)
  List<String> _getLines(List<BusRoute> departures) {
    List<String> lines = [];
    for (final d in departures) {
      final number = d.line?.number;
      if (number == null) {
        continue;
      }
      if (_selectedPost != null && d.stop?.smallid != _selectedPost) {
        continue;
      }
      if (!lines.contains(number)) {
        lines.add(number);
      }
    }
    lines.sort(compareLines);
    return lines;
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
          FutureBuilder<List<BusRoute>>(
            future: _departuresFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }
              return _buildLineChips(snapshot.data!);
            },
          ),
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
                    if (_selectedLine != null) {
                      return _buildMessage(
                          'Linia $_selectedLine nie ma odjazdów w najbliższych 3 godzinach');
                    }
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
                        leading: LineBadge(line: d.line?.number ?? '?'),
                        title: Text('→ ${d.destination}'),
                        subtitle: Text(
                            'słupek ${d.stop?.smallid ?? '?'} · ${d.getTimeText()}'),
                        trailing: Text(d.getMinutesText(_now),
                            style: const TextStyle(fontSize: 16)),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VehiclePage(departure: d),
                            ),
                          );
                        },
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
        onSelected: (_) => setState(() {
          _selectedPost = post.smallid;
          // na innym slupku moze nie byc tej linii
          _selectedLine = null;
        }),
      ));
    }
    return _buildChipRow(chips);
  }

  Widget _buildLineChips(List<BusRoute> departures) {
    List<String> lines = _getLines(departures);
    // jedna linia = nie ma czego filtrowac (chyba ze filtr jest juz wlaczony)
    if (lines.length < 2 && _selectedLine == null) {
      return const SizedBox.shrink();
    }

    List<Widget> chips = [
      ChoiceChip(
        label: const Text('Wszystkie linie'),
        selected: _selectedLine == null,
        onSelected: (_) => setState(() => _selectedLine = null),
      ),
    ];
    for (final line in lines) {
      chips.add(ChoiceChip(
        avatar: CircleAvatar(backgroundColor: getLineColor(line), radius: 6),
        label: Text(line),
        selected: _selectedLine == line,
        onSelected: (_) => setState(() => _selectedLine = line),
      ));
    }
    return _buildChipRow(chips);
  }

  // jeden rzad chipow przewijany w bok (slupki i linie)
  Widget _buildChipRow(List<Widget> chips) {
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
