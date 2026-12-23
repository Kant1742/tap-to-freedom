/// What a save slot holds: the game as JSON text, and when it was written.
typedef StoredSlot = ({String data, int savedAtMs});

/// Where save slots are kept: a database on phones, the browser's storage
/// on the web.
abstract interface class SlotStorage {
  Future<StoredSlot?> readSlot(int slot);
  Future<void> writeSlot(int slot, String data, DateTime savedAt);
}
