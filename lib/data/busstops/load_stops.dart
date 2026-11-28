import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:warsaw_public_transport/data/busstops/models/busstopsinfo.dart';

Future<BusstopsInfo>? _stopsFuture;

// lista przystankow i mapa korzystaja z tego samego, zeby nie parsowac 9 MB dwa razy
Future<BusstopsInfo> loadStops() {
  _stopsFuture ??= _readStops();
  return _stopsFuture!;
}

Future<BusstopsInfo> _readStops() async {
  final text = await rootBundle.loadString('assets/all_busstops_info.json');
  return compute(BusstopsInfo.fromJson, text);
}
