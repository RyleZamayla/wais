import 'package:wais/core/services/home_widgets.dart';

/// Records what the app hands to the home screen widgets.
class FakeHomeWidgetBridge implements HomeWidgetBridge {
  bool canPinValue = true;
  bool pinResult = true;
  final List<Map<String, Object?>> updates = [];
  final List<WidgetKind> pinned = [];

  Map<String, Object?> get latest => updates.last;

  @override
  Future<void> update(Map<String, Object?> payload) async =>
      updates.add(payload);

  @override
  Future<bool> canPin() async => canPinValue;

  @override
  Future<bool> pin(WidgetKind kind) async {
    pinned.add(kind);
    return pinResult;
  }
}
