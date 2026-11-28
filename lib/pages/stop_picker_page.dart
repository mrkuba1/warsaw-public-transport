import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/data/busstops/load_stops.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';

// zwraca wybrany StopGroup przez Navigator.pop
class StopPickerPage extends StatefulWidget {
  final String hint;
  const StopPickerPage({super.key, this.hint = 'Szukaj przystanku'});

  @override
  State<StopPickerPage> createState() => _StopPickerPageState();
}

class _StopPickerPageState extends State<StopPickerPage> {
  late final Future<BusstopsInfo> _stopsFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _stopsFuture = loadStops();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: widget.hint,
            border: InputBorder.none,
          ),
          onChanged: (value) {
            setState(() => _query = value);
          },
        ),
      ),
      body: FutureBuilder<BusstopsInfo>(
        future: _stopsFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_query.trim().isEmpty) {
            return const Center(child: Text('Wpisz nazwę przystanku'));
          }
          final groups = snapshot.data!.getStopGroupsByName(_query);
          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, i) {
              final g = groups[i];
              return ListTile(
                title: Text(g.name),
                subtitle: Text(
                  g.getDestinations().join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  Navigator.pop(context, g);
                },
              );
            },
          );
        },
      ),
    );
  }
}
