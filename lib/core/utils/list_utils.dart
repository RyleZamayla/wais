/// Result of a Flutter ReorderableListView drag (handles the newIndex quirk).
List<T> reordered<T>(List<T> list, int oldIndex, int newIndex) {
  if (newIndex > oldIndex) newIndex -= 1;
  final out = [...list];
  out.insert(newIndex, out.removeAt(oldIndex));
  return out;
}
