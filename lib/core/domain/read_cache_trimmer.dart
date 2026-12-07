/// Cross-feature seam for releasing decoded pack projections when the app is
/// backgrounded.
///
/// The library feature owns the cache; the app layer asks for the port instead
/// of reaching into `PackDownloader`.
abstract interface class ReadCacheTrimmer {
  /// Drops the cached decoded projections; the next read re-decodes.
  void trimReadCache();
}
