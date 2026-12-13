/// The pinned integrity record of one surah audio file.
class AudioIntegrityEntry {
  const AudioIntegrityEntry({required this.sha256, this.bytes});

  /// Lowercase hex sha256 of the exact file bytes.
  final String sha256;

  /// The exact byte length, when the manifest records it (a cheap size
  /// pre-check before hashing).
  final int? bytes;
}

/// The signed audio integrity manifest (`qy_audio_manifest_v1`).
///
/// Entries are keyed `<rowId>/<surahNumber>`, the same identity the download
/// registry uses. The manifest is only enforced after its Ed25519 signature
/// verifies (see the audio downloader); an absent or unverifiable manifest
/// leaves the historical shape guards in charge, by design, until the owner
/// publishes a real manifest and public key.
class AudioManifest {
  const AudioManifest({
    required this.entries,
    this.generatedAt,
    this.signature,
  });

  /// The only manifest format this build understands.
  static const String format = 'qy_audio_manifest_v1';

  final Map<String, AudioIntegrityEntry> entries;
  final String? generatedAt;

  /// Base64 Ed25519 signature over [unsignedJson], when the publisher signed.
  final String? signature;

  /// The pinned entry for one download, or null when the manifest does not
  /// cover it (uncovered files keep the legacy behaviour).
  AudioIntegrityEntry? entryFor(String rowId, int surahNumber) =>
      entries['$rowId/$surahNumber'];

  /// The document exactly as signed: everything except the signature field,
  /// with the same values [tryParse] read, so canonicalization is stable.
  Map<String, Object?> unsignedJson() => {
    'format': format,
    if (generatedAt != null) 'generated_at': generatedAt,
    'entries': {
      for (final entry in entries.entries)
        entry.key: {
          'sha256': entry.value.sha256,
          if (entry.value.bytes != null) 'bytes': entry.value.bytes,
        },
    },
  };

  /// Parses a decoded manifest document, or null when it is not a manifest
  /// this build can enforce. Malformed entries are skipped, never thrown.
  static AudioManifest? tryParse(Object? json) {
    if (json is! Map) return null;
    if (json['format'] != format) return null;
    final rawEntries = json['entries'];
    if (rawEntries is! Map) return null;
    final entries = <String, AudioIntegrityEntry>{};
    for (final item in rawEntries.entries) {
      final key = '${item.key}';
      final segments = key.split('/');
      if (segments.length != 2 || segments.any((s) => s.isEmpty)) continue;
      final value = item.value;
      if (value is! Map) continue;
      final sha = value['sha256'];
      if (sha is! String || !_isSha256Hex(sha)) continue;
      final bytes = value['bytes'];
      entries[key] = AudioIntegrityEntry(
        sha256: sha.toLowerCase(),
        bytes: bytes is int && bytes >= 0 ? bytes : null,
      );
    }
    final signature = json['signature'];
    final generatedAt = json['generated_at'];
    return AudioManifest(
      entries: entries,
      generatedAt: generatedAt is String ? generatedAt : null,
      signature: signature is String ? signature : null,
    );
  }

  static bool _isSha256Hex(String value) =>
      RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(value);
}

/// Where an integrity manifest comes from. The production source (hosted,
/// signed) is wired by the composition root once the owner publishes one;
/// until then no source is registered and downloads keep the legacy guards.
abstract interface class AudioIntegritySource {
  /// The current manifest, or null when none is available.
  Future<AudioManifest?> manifest();
}

/// An in-memory manifest source: widget/app tests and the boot-time bundled
/// asset, when one is ever shipped.
final class StaticAudioIntegritySource implements AudioIntegritySource {
  const StaticAudioIntegritySource(this._manifest);

  final AudioManifest? _manifest;

  @override
  Future<AudioManifest?> manifest() async => _manifest;
}
