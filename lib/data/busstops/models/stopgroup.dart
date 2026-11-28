import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/utils/text_utils.dart';

class StopGroup {
  final String id;
  final String name;
  final List<BusstopInfo> posts;
  final String searchName;

  StopGroup({
    required this.id,
    required this.name,
    required this.posts,
  }) : searchName = normalizeText(name);

  double get latitude {
    final located = posts.where((p) => p.hasPosition).toList();
    if (located.isEmpty) {
      return 0;
    }
    double sum = 0;
    for (final p in located) {
      sum += p.latitude;
    }
    return sum / located.length;
  }

  double get longitude {
    final located = posts.where((p) => p.hasPosition).toList();
    if (located.isEmpty) {
      return 0;
    }
    double sum = 0;
    for (final p in located) {
      sum += p.longitude;
    }
    return sum / located.length;
  }

  bool get hasPosition => latitude != 0 && longitude != 0;

  List<String> getDestinations() {
    List<String> destinations = [];
    for (final post in posts) {
      if (post.destination.isNotEmpty &&
          !destinations.contains(post.destination)) {
        destinations.add(post.destination);
      }
    }
    return destinations;
  }

  BusstopInfo getPostBySmallId(String smallid) {
    return posts.firstWhere(
      (post) => post.smallid == smallid,
      orElse: () => throw Exception('Post not found for the given smallid'),
    );
  }

  @override
  String toString() {
    return 'StopGroup(id: $id, name: $name, posts: ${posts.length})';
  }
}
