import 'package:flutter/material.dart';

enum LineType { tram, bus, fastBus, nightBus, metro, train }

// rodzaj linii po numerze (tak numeruje ZTM):
// 1-99 tramwaje, 4xx i 5xx przyspieszone, E-1 ekspresowe, N.. nocne,
// M1 M2 metro, S.. SKM, R.. i WKD pociagi, reszta (100-399, L-1, Z-2...) autobusy
LineType getLineType(String line) {
  String l = line.trim().toUpperCase();
  if (l.startsWith('N')) {
    return LineType.nightBus;
  }
  if (l.startsWith('M')) {
    return LineType.metro;
  }
  if (l.startsWith('S') || l.startsWith('R') || l.startsWith('WKD')) {
    return LineType.train;
  }
  if (l.startsWith('E')) {
    return LineType.fastBus;
  }

  int? number = int.tryParse(l);
  if (number == null) {
    return LineType.bus;
  }
  if (number < 100) {
    return LineType.tram;
  }
  if (number >= 400 && number < 600) {
    return LineType.fastBus;
  }
  return LineType.bus;
}

Color getLineColor(String line) {
  switch (getLineType(line)) {
    case LineType.tram:
      return Colors.orange.shade800;
    case LineType.bus:
      return Colors.green.shade700;
    case LineType.fastBus:
      return Colors.red.shade700;
    case LineType.nightBus:
      return Colors.indigo.shade900;
    case LineType.metro:
      return Colors.blue.shade800;
    case LineType.train:
      return Colors.purple.shade700;
  }
}

// do sortowania: najpierw numery od najmniejszego (4, 17, 180), potem reszta (E-2, N25)
int compareLines(String a, String b) {
  int? numberA = int.tryParse(a);
  int? numberB = int.tryParse(b);
  if (numberA != null && numberB != null) {
    return numberA.compareTo(numberB);
  }
  if (numberA != null) {
    return -1;
  }
  if (numberB != null) {
    return 1;
  }
  return a.compareTo(b);
}
