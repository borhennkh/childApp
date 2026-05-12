import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Single source of truth for the selected mascot character.
///
/// [notifier] is the live value — screens listen to it for instant updates.
/// [save] persists to SharedPreferences and updates [notifier] atomically.
/// [load] is called once at startup to hydrate [notifier] from disk.
class CharacterService {
  CharacterService._();

  static const String _key = 'selected_character';
  static const String defaultCharacter = 'orson';

  /// Live value. Screens listen here instead of reading prefs directly.
  static final ValueNotifier<String> notifier =
      ValueNotifier(defaultCharacter);

  /// Call once at startup (before HomeScreen mounts) to restore persisted choice.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    notifier.value = prefs.getString(_key) ?? defaultCharacter;
  }

  /// Persist [character] ('orson' or 'merv') and push to all listeners.
  static Future<void> save(String character) async {
    notifier.value = character;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, character);
  }
}
