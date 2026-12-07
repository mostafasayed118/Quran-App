const List<String> _arabicIndicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

extension ArabicIndicInt on int {
  /// Renders this int with Arabic-Indic digits (٠-٩).
  ///
  /// Delegates to the [String] mapping, so both extensions agree on every
  /// input — including negatives, where only the digits are converted and
  /// the minus sign is kept as-is.
  String get toArabicIndic => toString().toArabicIndicDigits;
}

extension ArabicIndicString on String {
  /// Maps every western digit inside this string to its Arabic-Indic form.
  String get toArabicIndicDigits {
    final buffer = StringBuffer();
    for (final char in split('')) {
      final digit = int.tryParse(char);
      buffer.write(digit == null ? char : _arabicIndicDigits[digit]);
    }
    return buffer.toString();
  }
}

extension WesternDigitsString on String {
  /// Maps every Arabic-Indic digit (٠-٩) inside this string to its western
  /// form; all other characters are kept as-is.
  String get toWesternDigits {
    final buffer = StringBuffer();
    for (final char in split('')) {
      final digit = _arabicIndicDigits.indexOf(char);
      buffer.write(digit == -1 ? char : digit);
    }
    return buffer.toString();
  }
}

/// H:mm clock label with Arabic-Indic digits (call-site transform, W3).
///
/// [arabicIndic] false returns the plain 'HH:mm' form — the format the
/// reminder planner parses, so a caller that PERSISTS a time must use it.
String formatHm(DateTime time, {bool arabicIndic = true}) {
  final clock =
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
  return arabicIndic ? clock.toArabicIndicDigits : clock;
}

/// H:mm label for a Duration (call-site transform, W3).
String formatDurationHm(Duration duration, {bool arabicIndic = true}) {
  final clock =
      '${duration.inHours.toString().padLeft(2, '0')}:'
      '${duration.inMinutes.remainder(60).toString().padLeft(2, '0')}';
  return arabicIndic ? clock.toArabicIndicDigits : clock;
}

/// HH:mm:ss label for a live countdown.
///
/// A negative remainder (the moment the target time has just passed and the
/// state has not reloaded yet) renders as zero instead of a minus sign, so the
/// hero never shows "-00:00:01".
String formatDurationHms(Duration duration, {bool arabicIndic = true}) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final clock =
      '${safe.inHours.toString().padLeft(2, '0')}:'
      '${safe.inMinutes.remainder(60).toString().padLeft(2, '0')}:'
      '${safe.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  return arabicIndic ? clock.toArabicIndicDigits : clock;
}

/// m:ss (h:mm:ss past an hour) label for a media position or duration.
///
/// The minutes are total minutes below the hour, matching the player sheet's
/// long-standing shape. A negative position clamps to zero.
String formatDurationMs(Duration duration, {bool arabicIndic = true}) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
  final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
  final clock = safe.inHours > 0
      ? '${safe.inHours}:$minutes:$seconds'
      : '${safe.inMinutes}:$seconds';
  return arabicIndic ? clock.toArabicIndicDigits : clock;
}
