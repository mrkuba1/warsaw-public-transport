import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Favorites {
  static const String _key = 'ulubione_przystanki';
  
  static final ValueNotifier<int> changed = ValueNotifier(0);

  static Future<List<String>> getIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? [];
  }

  static Future<bool> isFavorite(String groupId) async {
    List<String> ids = await getIds();
    return ids.contains(groupId);
  }

  // dodaje albo usuwa, zwraca true jak teraz jest w ulubionych
  static Future<bool> toggle(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> ids = prefs.getStringList(_key) ?? [];
    bool added;
    if (ids.contains(groupId)) {
      ids.remove(groupId);
      added = false;
    } else {
      ids.add(groupId);
      added = true;
    }
    await prefs.setStringList(_key, ids);
    changed.value++;
    return added;
  }
}
