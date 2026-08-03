import 'package:flutter/services.dart';

/// Looks up bundled exercise media (animated GIF/WebP clips) by exercise name.
///
/// Drop files into `assets/exercise_media/` named as the slug of the step
/// name — e.g. the step "Bodyweight squats" → `bodyweight_squats.gif`.
/// The workout player shows the clip when one exists and falls back to the
/// code-drawn figure otherwise, so media can be added with zero code changes.
class MediaLibrary {
  MediaLibrary._();

  static const _dir = 'assets/exercise_media/';
  static const _exts = {'.gif', '.webp', '.png', '.jpg'};

  static Map<String, String> _bySlug = {};

  /// Scans the asset manifest once at startup.
  static Future<void> init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets().where(
        (a) => a.startsWith(_dir) && _exts.any(a.endsWith),
      );
      _bySlug = {for (final a in assets) _slugOfAsset(a): a};
    } catch (_) {
      _bySlug = {};
    }
  }

  /// Converts an exercise name to its file slug:
  /// "Knee push-ups" → "knee_push_ups".
  static String slug(String name) => name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static String _slugOfAsset(String asset) {
    final file = asset.substring(_dir.length);
    final dot = file.lastIndexOf('.');
    return dot == -1 ? file : file.substring(0, dot);
  }

  /// Returns the bundled asset path for [stepName], or null if none exists.
  /// Strips any "— set 1 of 3" suffix so a single clip serves every set.
  static String? lookup(String stepName) =>
      _bySlug[slug(stepName.split(' — ').first)];
}
