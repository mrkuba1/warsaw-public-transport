import 'dart:convert';

import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/utils/text_utils.dart';

class BusstopsInfo {
  List<BusstopInfo> stops;
  List<StopGroup> groups = [];

  BusstopsInfo({
    required this.stops,
  }) {
    stops = removeDuplicates(stops);
    groups = buildGroups(stops);
  }

  BusstopsInfo copyWith({
    List<BusstopInfo>? stops,
  }) {
    return BusstopsInfo(
      stops: stops ?? this.stops,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stops': stops.map((stop) => stop.toMap()).toList(),
    };
  }

  factory BusstopsInfo.fromMap(Map<String, dynamic> map) {
    return BusstopsInfo(
      stops: (map['result'] as List<dynamic>?)
              ?.map((x) => BusstopInfo.fromMap(x))
              .toList() ??
          [],
    );
  }

  factory BusstopsInfo.fromJson(String source) =>
      BusstopsInfo.fromMap(json.decode(source));

  @override
  String toString() {
    return 'BusstopsInfo(stops: ${stops.length}, groups: ${groups.length})';
  }

  // ten sam slupek bywa kilka razy z rozna data obowiazuje_od - zostaje najnowszy
  static List<BusstopInfo> removeDuplicates(List<BusstopInfo> stops) {
    Map<String, BusstopInfo> latest = {};
    for (final stop in stops) {
      final old = latest[stop.key];
      if (old == null || stop.validFrom.compareTo(old.validFrom) > 0) {
        latest[stop.key] = stop;
      }
    }
    return latest.values.toList();
  }

  static List<StopGroup> buildGroups(List<BusstopInfo> stops) {
    Map<String, List<BusstopInfo>> byId = {};
    for (final stop in stops) {
      byId.putIfAbsent(stop.id, () => []).add(stop);
    }

    List<StopGroup> result = [];
    byId.forEach((id, posts) {
      posts.sort((a, b) => a.smallid.compareTo(b.smallid));
      result.add(StopGroup(id: id, name: posts.first.name, posts: posts));
    });
    result.sort((a, b) => a.searchName.compareTo(b.searchName));
    return result;
  }

  BusstopInfo getBusstopInfoByIdAndIdSmall(String id, String idSmall) {
    return stops.firstWhere(
      (busstopInfo) => busstopInfo.id == id && busstopInfo.smallid == idSmall,
      orElse: () =>
          throw Exception('BusstopInfo not found for the given id and idSmall'),
    );
  }

  List<StopGroup> getStopGroupsByName(String name) {
    final query = normalizeText(name);
    if (query.isEmpty) {
      return groups;
    }

    List<StopGroup> startsWith = [];
    List<StopGroup> contains = [];
    for (final group in groups) {
      if (group.searchName.startsWith(query)) {
        startsWith.add(group);
      } else if (group.searchName.contains(query)) {
        contains.add(group);
      }
    }
    return startsWith + contains;
  }
}
