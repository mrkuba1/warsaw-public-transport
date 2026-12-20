import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ostatnio ogladane przystanki, najnowszy na poczatku listy
class RecentStops {
  static const String _key = 'ostatnie_przystanki';
  static const int maxCount = 8;

  // tak samo jak w Favorites - lista przystankow tego slucha
  static final ValueNotifier<int> changed = ValueNotifier(0);

  static Future<List<String>> getIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? [];
  }

  static Future<void> add(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> ids = prefs.getStringList(_key) ?? [];
    // jak juz byl na liscie, to przenosimy go na poczatek
    ids.remove(groupId);
    ids.insert(0, groupId);
    if (ids.length > maxCount) {
      ids = ids.sublist(0, maxCount);
    }
    await prefs.setStringList(_key, ids);
    changed.value++;
  }
}
