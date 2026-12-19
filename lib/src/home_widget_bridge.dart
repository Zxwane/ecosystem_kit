import 'dart:convert';
import 'package:home_widget/home_widget.dart';

/// Hands data to a native Android home screen widget.
///
/// The app writes one JSON blob; the Kotlin widget provider reads it from
/// the shared preferences that home_widget manages and draws itself.
class EcoWidgetBridge {
  const EcoWidgetBridge({required this.dataKey, required this.androidProviders});

  /// Preference key the Kotlin side reads.
  final String dataKey;
  /// Fully qualified provider class names to refresh after a write.
  final List<String> androidProviders;

  Future<void> publish(Map<String, dynamic> data) async {
    try {
      await HomeWidget.saveWidgetData<String>(dataKey, jsonEncode(data));
      for (final p in androidProviders) {
        await HomeWidget.updateWidget(qualifiedAndroidName: p);
      }
    } catch (_) {
      // No widget placed yet, or not running on Android. Nothing to do.
    }
  }
}
