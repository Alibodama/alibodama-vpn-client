import 'package:material_ui/material_ui.dart';

import '../core/core_api.dart';
import '../core/core_controller.dart';

/// The core's config.json, edited as a small tree. Pages keep this beside
/// them: every save goes through the core, then the saved tree is read back.
class ConfigStore extends ChangeNotifier {
  ConfigStore(this.core);

  final CoreController core;
  Map<String, Object?>? config;
  bool loading = false;
  bool saving = false;
  String? error;

  Object? get(List<String> path) {
    Object? node = config;
    for (final key in path) {
      if (node is! Map<String, Object?>) return null;
      node = node[key];
    }
    return node;
  }

  String string(List<String> path, [String fallback = '']) =>
      get(path) as String? ?? fallback;

  bool boolean(List<String> path) => get(path) == true;

  int integer(List<String> path, [int fallback = 0]) =>
      get(path) as int? ?? fallback;

  List<String> strings(List<String> path) => [
    for (final value in (get(path) as List<Object?>? ?? const [])) '$value',
  ];

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      config = await core.settings();
    } on CoreApiException catch (e) {
      error = e.message;
    } on CoreUnavailable catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Saves [values] (a path in the tree → its new value) and refreshes.
  Future<bool> save(Map<List<String>, Object?> values) async {
    saving = true;
    error = null;
    notifyListeners();
    var ok = false;
    try {
      await core.editSettings((tree) {
        values.forEach((path, value) {
          var node = tree;
          for (final key in path.take(path.length - 1)) {
            node = switch (node[key]) {
              final Map<String, Object?> child => child,
              _ => node[key] = <String, Object?>{},
            };
          }
          node[path.last] = value;
        });
      });
      config = await core.settings();
      ok = true;
    } on CoreApiException catch (e) {
      error = e.message;
    } on CoreUnavailable catch (e) {
      error = e.toString();
    } finally {
      saving = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> set(List<String> path, Object? value) => save({path: value});
}
