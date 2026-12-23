import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'slot_storage.dart';

/// Save slots in the browser's own storage, for the web version. A write is
/// done before the browser can close the page.
final class PreferencesSlots implements SlotStorage {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static String _key(int slot) => 'save_slot_$slot';

  @override
  Future<StoredSlot?> readSlot(int slot) async {
    final text = await _prefs.getString(_key(slot));
    if (text == null) return null;
    final json = jsonDecode(text) as Map<String, Object?>;
    return (
      data: json['data']! as String,
      savedAtMs: (json['savedAtMs']! as num).toInt(),
    );
  }

  @override
  Future<void> writeSlot(int slot, String data, DateTime savedAt) =>
      _prefs.setString(
        _key(slot),
        jsonEncode({'data': data, 'savedAtMs': savedAt.millisecondsSinceEpoch}),
      );
}
