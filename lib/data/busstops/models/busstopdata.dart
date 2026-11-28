import 'dart:convert';

class BusstopInfo {
  final String id;
  final String smallid;
  final String name;
  final String streetid;
  final double latitude;
  final double longitude;
  final String destination;
  final String validFrom;

  BusstopInfo({
    required this.id,
    required this.smallid,
    required this.name,
    required this.streetid,
    required this.latitude,
    required this.longitude,
    required this.destination,
    this.validFrom = '',
  });

  BusstopInfo copyWith(
      {String? id,
      String? smallid,
      String? name,
      String? streetid,
      double? latitude,
      double? longitude,
      String? destination,
      String? validFrom}) {
    return BusstopInfo(
      id: id ?? this.id,
      smallid: smallid ?? this.smallid,
      name: name ?? this.name,
      streetid: streetid ?? this.streetid,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      destination: destination ?? this.destination,
      validFrom: validFrom ?? this.validFrom,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'smallid': smallid,
      'name': name,
      'streetid': streetid,
      'latitude': latitude,
      'longitude': longitude,
      'destination': destination,
      'validFrom': validFrom,
    };
  }

  factory BusstopInfo.fromMap(Map<String, dynamic> map) {
    final m = <String, String>{};
    for (final p in map['values']) {
      m[p['key']] = p['value']?.toString() ?? '';
    }
    return BusstopInfo(
      id: m['zespol'] ?? '',
      smallid: m['slupek'] ?? '',
      name: m['nazwa_zespolu'] ?? '',
      streetid: m['id_ulicy'] ?? '',
      latitude: double.tryParse(m['szer_geo'] ?? '') ?? 0,
      longitude: double.tryParse(m['dlug_geo'] ?? '') ?? 0,
      destination: m['kierunek'] ?? '',
      validFrom: m['obowiazuje_od'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory BusstopInfo.fromJson(String source) =>
      BusstopInfo.fromMap(json.decode(source));

  String get key => '$id-$smallid';

  bool get hasPosition => latitude != 0 && longitude != 0;

  @override
  String toString() {
    return 'BusstopInfo(id: $id, smallid: $smallid, name: $name, streetid: $streetid, latitude: $latitude, longitude: $longitude, destination: $destination)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is BusstopInfo && other.id == id && other.smallid == smallid;
  }

  @override
  int get hashCode {
    return id.hashCode ^ smallid.hashCode;
  }
}
