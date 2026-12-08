import 'package:flutter/widgets.dart';

import '../../data/pack_downloader.dart';

/// Carries the composition root's [PackDownloader] to the ayah sheet.
///
/// The router (the composition root) provides the singleton here, so feature
/// widgets never resolve the service locator themselves (P-017). Widget
/// tests may still pass a downloader directly to `AyahSheet`; an explicit
/// constructor argument wins over this scope.
class PackDownloaderScope extends InheritedWidget {
  const PackDownloaderScope({
    super.key,
    required this.downloader,
    required super.child,
  });

  /// The downloader supplied by the composition root, or null when the
  /// composition root has none registered (a degraded boot, or a widget
  /// test that never registered the library): the sheet then shows its
  /// localized error pane instead of the router throwing during build.
  final PackDownloader? downloader;

  /// The scoped downloader for [context], or null when no scope is present
  /// (widget tests, or a boot that skipped the library registration).
  static PackDownloader? maybeOf(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<PackDownloaderScope>();
    final widget = element?.widget;
    return widget is PackDownloaderScope ? widget.downloader : null;
  }

  @override
  bool updateShouldNotify(PackDownloaderScope oldWidget) =>
      downloader != oldWidget.downloader;
}
