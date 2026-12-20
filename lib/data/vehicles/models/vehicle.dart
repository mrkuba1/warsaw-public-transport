class Vehicle {
  final String line;
  final String brigade;
  final String vehicleNumber;
  final double latitude;
  final double longitude;
  final DateTime? time;
  final bool isTram;

  Vehicle({
    required this.line,
    required this.brigade,
    required this.vehicleNumber,
    required this.latitude,
    required this.longitude,
    required this.time,
    this.isTram = false,
  });

  factory Vehicle.fromMap(Map<String, dynamic> map, {bool isTram = false}) {
    return Vehicle(
      line: map['Lines']?.toString().trim() ?? '',
      brigade: map['Brigade']?.toString().trim() ?? '',
      vehicleNumber: map['VehicleNumber']?.toString() ?? '',
      latitude: _toDouble(map['Lat']),
      longitude: _toDouble(map['Lon']),
      time: DateTime.tryParse(map['Time']?.toString() ?? ''),
      isTram: isTram,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  bool get hasPosition => latitude != 0 && longitude != 0;

  bool isFresh(DateTime now) {
    final t = time;
    if (t == null) {
      return false;
    }
    return now.difference(t).inMinutes < 5;
  }

  String getAgeText(DateTime now) {
    final t = time;
    if (t == null) {
      return '';
    }
    int seconds = now.difference(t).inSeconds;
    if (seconds < 0) {
      seconds = 0;
    }
    if (seconds < 60) {
      return '$seconds s temu';
    }
    return '${seconds ~/ 60} min temu';
  }

  @override
  String toString() {
    return 'Vehicle(line: $line, brigade: $brigade, nr: $vehicleNumber, lat: $latitude, lon: $longitude, time: $time)';
  }
}
