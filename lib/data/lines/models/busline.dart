class BusLine {
  final String number;

  BusLine({required this.number});

  BusLine copyWith({
    String? number,
  }) {
    return BusLine(number: number ?? this.number);
  }

  factory BusLine.fromMap(dynamic map) {
    final pairs = map is Map ? map['values'] : map;
    final m = <String, String>{};
    for (final p in pairs) {
      m[p['key']] = p['value']?.toString() ?? '';
    }
    return BusLine(
      number: m['linia'] ?? (m.isNotEmpty ? m.values.first : ''),
    );
  }

  @override
  String toString() {
    return 'BusLine(numer: $number)';
  }
}
