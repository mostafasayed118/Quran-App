// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Quran Yahdi';

  @override
  String get splashTagline => 'The Holy Quran, right in your hands.';

  @override
  String get splashLatinBrand => 'QURAN YAHDI';

  @override
  String get nextPrayerNoFocus =>
      'Open the countdown from the next-prayer card on the home screen.';

  @override
  String get onboardingNorth => 'N';

  @override
  String get onboardingSouth => 'S';

  @override
  String get onboardingEast => 'E';

  @override
  String get onboardingWest => 'W';

  @override
  String get home => 'Home';

  @override
  String get quran => 'Quran';

  @override
  String get quranTabSurahs => 'Surahs';

  @override
  String get quranTabJuz => 'Juz';

  @override
  String get quranTabBookmarks => 'Bookmarks';

  @override
  String get quranWorkspacePrompt => 'Pick a surah, juz or bookmark to read';

  @override
  String get azkar => 'Azkar';

  @override
  String get tasbih => 'Tasbih';

  @override
  String get prayerTimes => 'Prayer Times';

  @override
  String get qibla => 'Qibla';

  @override
  String get duasAndRuqyah => 'Duas & Ruqyah';

  @override
  String get worshipTracker => 'Worship Tracker';

  @override
  String get zakat => 'Zakat';

  @override
  String get hijriCalendar => 'Hijri Calendar';

  @override
  String get hijriOffsetTitle => 'Hijri date adjustment';

  @override
  String hijriOffsetValue(String days) {
    return 'Offset: $days';
  }

  @override
  String get hijriOffsetMinus => 'One day earlier';

  @override
  String get hijriOffsetPlus => 'One day later';

  @override
  String get ramadanTitle => 'Ramadan';

  @override
  String ramadanToday(String day) {
    return 'Today, Ramadan $day';
  }

  @override
  String ramadanStartsOn(String date) {
    return 'Ramadan starts on $date';
  }

  @override
  String get ramadanImsak => 'Imsak';

  @override
  String get ramadanIftar => 'Iftar';

  @override
  String get ramadanDayColumn => 'Day';

  @override
  String get ramadanImsakNote => 'Imsak is ten minutes before Fajr.';

  @override
  String get qadaTitle => 'Missed fasts';

  @override
  String get qadaAdd => 'Add a day';

  @override
  String get qadaPickDate => 'Pick the missed day';

  @override
  String qadaCount(String count) {
    return '$count recorded days';
  }

  @override
  String get qadaEmpty => 'No missed days recorded';

  @override
  String get qadaDeleteTitle => 'Delete this day?';

  @override
  String qadaDeleteBody(String date) {
    return '$date will be removed from the recorded days.';
  }

  @override
  String get asmaUlHusna => '99 Names of Allah';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get settingsTheme => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsPrayerSkin => 'Prayer skin';

  @override
  String get prayerSkinFixed => 'Fixed — the current theme';

  @override
  String get prayerSkinFollow => 'Follow the prayer — colours only';

  @override
  String get recitations => 'Recitations';

  @override
  String get library => 'Library';

  @override
  String get translationSearchTitle => 'Search translations';

  @override
  String get translationSearchHint => 'Search installed translations';

  @override
  String get translationSearchEmpty => 'Type a word to search the translation.';

  @override
  String get translationSearchNoResults => 'No results';

  @override
  String get translationSearchNoPacks =>
      'No translation is installed. Install one from the library first.';

  @override
  String translationSearchResults(String count) {
    return '$count results';
  }

  @override
  String translationSearchTruncated(Object shown, Object total) {
    return 'Showing the first $shown of $total results';
  }

  @override
  String get translationSearchAction => 'Search translations';

  @override
  String get nextPrayer => 'Next Prayer';

  @override
  String continueReadingAyah(String ayah) {
    return '﴿$ayah﴾ Continue Reading';
  }

  @override
  String get surahIndexTitle => 'The Noble Quran';

  @override
  String get searchSurahHint => 'Search a surah…';

  @override
  String get searchQuranTitle => 'Search the Quran';

  @override
  String get searchQuranHint => 'Search the verses…';

  @override
  String get searchQuranPrompt =>
      'Type at least two characters to search the verses';

  @override
  String searchQuranResultsCount(String count) {
    return 'Results: $count';
  }

  @override
  String get revelationMakkah => 'Meccan';

  @override
  String get revelationMadinah => 'Medinan';

  @override
  String readerSurahTitle(String name) {
    return 'Surah $name';
  }

  @override
  String readerAyahCountMeta(String count) {
    return 'Ayahs: $count';
  }

  @override
  String readerSurahOrderMeta(String order) {
    return 'Order: $order';
  }

  @override
  String readerVirtuesTitle(String surah) {
    return 'From the virtues of Surah $surah';
  }

  @override
  String readerVirtuesAttribution(String number, String narrator) {
    return 'Narrated by al-Bukhari ($number) from $narrator';
  }

  @override
  String ayatCount(int count) {
    return '$count verses';
  }

  @override
  String get mushafMode => 'Mushaf Mode';

  @override
  String get versesMode => 'Verses Mode';

  @override
  String get basmala => 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarkSave => 'Bookmark this ayah';

  @override
  String get bookmarkRemove => 'Remove bookmark';

  @override
  String get bookmarkSaved => 'Verse saved';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get bookmarkEdit => 'Edit note and folder';

  @override
  String get bookmarkMetaSave => 'Save';

  @override
  String get bookmarkFolder => 'Folder';

  @override
  String get bookmarkNote => 'Note';

  @override
  String get bookmarkFolderHint => 'Folder name (optional)';

  @override
  String get bookmarkFolderName => 'Folder name';

  @override
  String get bookmarkFolderRename => 'Rename folder';

  @override
  String get bookmarkFolderDelete => 'Delete folder';

  @override
  String get bookmarkFolderDeleteBody =>
      'Every bookmark keeps its note but loses this folder.';

  @override
  String get bookmarkNoteHint => 'Note (optional)';

  @override
  String get bookmarkFolderEmpty => 'No bookmarks in this folder';

  @override
  String get shareAyah => 'Share verse';

  @override
  String get shareAsImage => 'Share as image';

  @override
  String get shareAsText => 'Share as text';

  @override
  String get noBookmarks => 'No bookmarks yet';

  @override
  String pageIndicator(String page) {
    return 'Page $page';
  }

  @override
  String ornateBrackets(String text) {
    return '﴿$text﴾';
  }

  @override
  String ayahNumberLabel(String number) {
    return 'Ayah $number';
  }

  @override
  String get recitationsTitle => 'Recitations';

  @override
  String get searchReciters => 'Search a reciter…';

  @override
  String get featured => 'Featured';

  @override
  String get allReciters => 'All reciters';

  @override
  String get noReciters => 'Load the reciters index from the internet';

  @override
  String get refresh => 'Refresh';

  @override
  String surahCountLabel(String count) {
    return '$count surahs';
  }

  @override
  String nowPlaying(String name) {
    return 'Now playing: $name';
  }

  @override
  String get playTooltip => 'Play';

  @override
  String get pauseTooltip => 'Pause';

  @override
  String get stopTooltip => 'Stop';

  @override
  String get repeatSurah => 'Repeat surah';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get sleepTimerOff => 'No timer';

  @override
  String sleepTimerMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get previousSurah => 'Previous surah';

  @override
  String get nextSurah => 'Next surah';

  @override
  String get listenTooltip => 'Listen to surah';

  @override
  String surahBadge(String number) {
    return 'Surah $number';
  }

  @override
  String get playbackFailed => 'Could not play the recitation';

  @override
  String get fajr => 'Fajr';

  @override
  String get sunrise => 'Sunrise';

  @override
  String get dhuhr => 'Dhuhr';

  @override
  String get asr => 'Asr';

  @override
  String get maghrib => 'Maghrib';

  @override
  String get isha => 'Isha';

  @override
  String remaining(String duration) {
    return '$duration remaining';
  }

  @override
  String get selectCity => 'Select your city';

  @override
  String get onboardingTitle => 'Get started';

  @override
  String onboardingCityDone(String city) {
    return 'City: $city';
  }

  @override
  String get onboardingChangeCity => 'Change city';

  @override
  String get onboardingRemindersTitle => 'Turn on prayer reminders';

  @override
  String get onboardingRemindersBody =>
      'You get an alert when a prayer time begins, and you can turn it off any time.';

  @override
  String get onboardingAllow => 'Enable';

  @override
  String get onboardingEnabled => 'Reminders are on';

  @override
  String get onboardingStart => 'Start using the app';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStepOneOfTwo => 'Step 1 of 2';

  @override
  String get onboardingStepTwoOfTwo => 'Step 2 of 2';

  @override
  String get onboardingWelcomeEyebrow => 'A complete experience';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Quran Yahdi';

  @override
  String get onboardingWelcomeBody =>
      'A carefully crafted Islamic app that works fully offline, with no ads, so your reading stays undistracted.';

  @override
  String get onboardingFeatureMushafTitle => 'A comfortable, precise mushaf';

  @override
  String get onboardingFeatureMushafBody =>
      'Hafs text in the Uthmani script with colour-coded tajweed and quiet reading — no network needed.';

  @override
  String get onboardingFeatureRecitationTitle => 'Downloaded recitations';

  @override
  String get onboardingFeatureRecitationBody =>
      'Listen to renowned reciters with clear recitation, available anywhere.';

  @override
  String get onboardingFeaturePrayerTitle => 'Accurate prayer times and adhkar';

  @override
  String get onboardingFeaturePrayerBody =>
      'Precise prayer times and morning and evening adhkar computed locally from your coordinates.';

  @override
  String get onboardingCitySectionTitle => 'City and prayer times';

  @override
  String get onboardingFeatureCityBody =>
      'Pick your city to apply the adhan equations with high precision, without using data.';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingCityPrecision => 'Astronomical precision';

  @override
  String get onboardingChange => 'Change';

  @override
  String onboardingCoordinates(String lat, String lng) {
    return '$lat° N, $lng° E';
  }

  @override
  String onboardingCoordinatesHemis(
    String lat,
    String latDir,
    String lng,
    String lngDir,
  ) {
    return '$lat° $latDir, $lng° $lngDir';
  }

  @override
  String get onboardingFootnote =>
      'You can always change the city and calculation method later in Settings.';

  @override
  String get searchCity => 'Search a city…';

  @override
  String get noCity => 'No city selected yet';

  @override
  String degreesFromNorth(String degrees) {
    return '$degrees° from north';
  }

  @override
  String azkarItemsCount(String count) {
    return '$count items';
  }

  @override
  String get azkarDone => 'Done';

  @override
  String azkarRemainingCount(String count) {
    return 'Remaining: $count';
  }

  @override
  String get azkarRestart => 'Start over';

  @override
  String get azkarFavoriteAdd => 'Add to favourites';

  @override
  String get azkarFavoriteRemove => 'Remove from favourites';

  @override
  String get tasbihReset => 'Reset';

  @override
  String get tasbihTarget => 'Target';

  @override
  String get tasbihTargetSet => 'Target set — count restarted';

  @override
  String get duasTab => 'Duas';

  @override
  String get ruqyahTab => 'Ruqyah';

  @override
  String duaRepeat(String count) {
    return '×$count';
  }

  @override
  String namePosition(String n) {
    return 'Name $n of 99';
  }

  @override
  String streak(String days) {
    return '$days-day streak';
  }

  @override
  String get trackerToday => 'Today\'s prayers';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get trackerDotToday => 'Today';

  @override
  String get trackerDotYesterday => 'Yesterday';

  @override
  String get trackerDotTwoDaysAgo => '2 days ago';

  @override
  String trackerDotDaysAgo(String days) {
    return '$days days ago';
  }

  @override
  String get trackerDotMarked => 'Logged';

  @override
  String get trackerDotUnmarked => 'Not logged';

  @override
  String get goldGrams => 'Gold (grams)';

  @override
  String get silverGrams => 'Silver (grams)';

  @override
  String get goldPrice => 'Gold price per gram';

  @override
  String get silverPrice => 'Silver price per gram';

  @override
  String get cash => 'On-hand cash';

  @override
  String get debts => 'Debts';

  @override
  String get nisabByGold => 'Threshold: gold';

  @override
  String get nisabBySilver => 'Threshold: silver';

  @override
  String get zakatDue => 'Zakat due';

  @override
  String get zakatNotDue => 'No zakat due';

  @override
  String get zakatRateNote =>
      'The rate is fixed at 2.5% and the threshold applies — consult scholars for your estimate.';

  @override
  String get zakatableLabel => 'Money subject to zakat';

  @override
  String get nisabLabel => 'Threshold';

  @override
  String get zakatEnterPrice =>
      'Enter the gold/silver price to compute the nisab';

  @override
  String get zakatInvalidNumber => 'Enter a valid number';

  @override
  String get zakatFixInputs => 'Fix the invalid fields first';

  @override
  String hijriDate(String month, String year) {
    return '$month $year AH';
  }

  @override
  String hijriCellSemantics(String hijri, String gregorian) {
    return 'Hijri $hijri, Gregorian $gregorian';
  }

  @override
  String get jumpToToday => 'Today';

  @override
  String get tafsirTab => 'Tafsir';

  @override
  String get translationsTab => 'Translations';

  @override
  String get hadithTab => 'Hadith';

  @override
  String get setAsDefaultReciter => 'Set as default reciter';

  @override
  String get downloadAllSurahs => 'Download all surahs';

  @override
  String downloadAllQueued(String count) {
    return 'Downloading $count surahs';
  }

  @override
  String get downloadAllNothing => 'All surahs are already downloaded';

  @override
  String get libraryInstall => 'Install';

  @override
  String get libraryDelete => 'Delete';

  @override
  String get libraryInstalled => 'Installed';

  @override
  String get libraryFailed => 'Download failed';

  @override
  String get libraryPackUnavailable =>
      'Installed on your device but no longer in the catalog - you can delete it.';

  @override
  String get libraryRetry => 'Retry';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get ayahSheetTitle => 'Ayah tafsir & translation';

  @override
  String get ayahSheetTafsir => 'Tafsir';

  @override
  String get ayahSheetTranslation => 'Translation';

  @override
  String get libraryEmptyHint =>
      'No tafsir installed — get one from the Library';

  @override
  String get hadithNext => 'Next';

  @override
  String get hadithPrev => 'Previous';

  @override
  String surahFallbackName(String n) {
    return 'Surah $n';
  }

  @override
  String get defaultReciterSet => 'Set as your default reciter';

  @override
  String get unknownInitial => '؟';

  @override
  String get hadithRead => 'Read';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get locating => 'Locating…';

  @override
  String get locationUnavailable => 'Could not get location — pick manually';

  @override
  String get compassLive => 'Dial follows your device';

  @override
  String get compassStatic =>
      'Dial is static — live direction is not available on this device';

  @override
  String reminderNextPrayer(String prayer) {
    return 'Time for $prayer';
  }

  @override
  String get reminderAzkar => 'Morning azkar';

  @override
  String get notificationsEnabledHint =>
      'If reminders do not arrive, enable notifications permission in your device settings';

  @override
  String get azkarReminder => 'Azkar reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get settingsMinimalNote => 'Dark mode follows your device';

  @override
  String get settingsWirdReminder => 'Wird reminder';

  @override
  String get settingsWirdReminderTime => 'Wird reminder time';

  @override
  String get settingsPrayerReminder => 'Prayer reminder';

  @override
  String get fajrFollowUp => 'Fajr follow-up';

  @override
  String get fajrFollowUpHint => 'Two extra nudges 5 and 10 minutes after Fajr';

  @override
  String get reminderFajrFollowUp => 'Fajr reminder';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get backTooltip => 'Back';

  @override
  String get downloadSurah => 'Download surah';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get pageNotFoundHint => 'The link you followed does not exist here';

  @override
  String get genericError => 'Sorry, something went wrong — try again';

  @override
  String readerNoAyahs(String number) {
    return 'No readable ayahs in surah $number';
  }

  @override
  String get noResults => 'No matching results';

  @override
  String searchAyahsFor(String query) {
    return 'Search \"$query\" in the verses';
  }

  @override
  String get recitersRefreshFailed => 'Couldn\'t refresh the reciters list';

  @override
  String downloadProgressReceived(String received) {
    return '$received MB';
  }

  @override
  String downloadProgressOfTotal(String received, String total) {
    return '$received of $total MB';
  }

  @override
  String get playbackNoReciters =>
      'Couldn\'t play — load the reciters index from the internet';

  @override
  String get playbackBackgroundFailed =>
      'Couldn\'t play the recitation — background audio is unavailable';

  @override
  String get currentCity => 'Current city';

  @override
  String get locationSettings => 'Location settings';

  @override
  String get reminderChannelDescription => 'Prayer and azkar reminders';

  @override
  String get reminderWird => 'Time for your khatma wird';

  @override
  String get wirdTitle => 'Khatma wird';

  @override
  String get wirdSetupHint => 'Pick a khatma pace and start your daily wird';

  @override
  String get wirdStart => 'Start a khatma';

  @override
  String get wirdPaceSheetTitle => 'Khatma pace';

  @override
  String get wirdPaceMonthly => 'A khatma every month';

  @override
  String get wirdPaceTwoMonths => 'A khatma every 2 months';

  @override
  String get wirdPaceThreeMonths => 'A khatma every 3 months';

  @override
  String get wirdPaceFourMonths => 'A khatma every 4 months';

  @override
  String wirdDailyPages(String pages) {
    return 'About $pages pages a day';
  }

  @override
  String wirdProgress(String done, String total) {
    return '$done of $total pages';
  }

  @override
  String wirdTodayRange(String from, String to) {
    return 'Today: from page $from to $to';
  }

  @override
  String wirdRemainingDays(String days) {
    return 'About $days days left';
  }

  @override
  String get wirdOpenToday => 'Open the wird';

  @override
  String get wirdFinishToday => 'Finished today\'s wird';

  @override
  String get wirdCompleted => 'Khatma completed';

  @override
  String get wirdNewPlan => 'New khatma';

  @override
  String get backupSectionTitle => 'Backup & restore';

  @override
  String get backupExport => 'Export data';

  @override
  String get backupPlaintextExportTitle => 'Export unencrypted?';

  @override
  String get backupExportAnyway => 'Export anyway';

  @override
  String get backupImport => 'Import data';

  @override
  String get backupPreviewTitle => 'Review import';

  @override
  String get backupPreviewNothing =>
      'No changes - this backup matches your current data';

  @override
  String get backupMerge => 'Merge';

  @override
  String get backupExportSuccess => 'Data exported';

  @override
  String get backupImportSuccess => 'Data imported and merged';

  @override
  String get backupExportFailure => 'Couldn\'t export the data';

  @override
  String get backupExportTooLarge => 'The data is too large for a backup file';

  @override
  String get backupImportFailure => 'Couldn\'t import the data';

  @override
  String get backupInvalidFile => 'The selected file isn\'t a valid backup';

  @override
  String get backupUnencryptedWarning =>
      'The exported file isn\'t encrypted — anyone who gets it can read your bookmarks, worship log and settings. Keep it somewhere safe.';

  @override
  String get backupExportEncrypted => 'Export encrypted';

  @override
  String get backupEncryptedExportHint =>
      'The file can only be opened later with the passphrase you choose.';

  @override
  String get backupEncryptedPassphrase => 'Encryption passphrase';

  @override
  String get backupEncryptedConfirmPassphrase => 'Confirm passphrase';

  @override
  String get backupPassphraseMismatch => 'The two passphrases do not match';

  @override
  String get backupPassphraseEmpty => 'A passphrase is required';

  @override
  String get backupPassphraseTooShort =>
      'The passphrase is too short — use at least 8 characters';

  @override
  String get backupImportPassphraseTitle => 'This backup is encrypted';

  @override
  String get backupImportPassphraseBody =>
      'Enter the encryption passphrase to unlock and restore it.';

  @override
  String get backupPassphraseCancel => 'Cancel';

  @override
  String get backupPassphraseConfirm => 'Restore';

  @override
  String get licensesTitle => 'Licenses & sources';

  @override
  String get licensesContentSection => 'Content';

  @override
  String get licensesQuranText => 'Quran text (Hafs) — bundled in the app';

  @override
  String get licensesSiraj =>
      'At-Tafsir Al-Mukhtasar (Siraj) — QuranEnc.com, unmodified';

  @override
  String get licensesSirajVersion =>
      'Published pinned version: 47ca096b0976443ba2eab2e45cdf0fb4096a2610';

  @override
  String get licensesPickthall =>
      'Pickthall translation (1930) — public domain';

  @override
  String get licensesBukhari => 'Sahih al-Bukhari — Arabic text';

  @override
  String get licensesAzkar =>
      'Adhkar, duas and ruqyah — traditional compilations';

  @override
  String get licensesAudio => 'Recitation audio — mp3quran.net';

  @override
  String get licensesAdhan => 'Madinah adhan (ejaz215) — CC BY 3.0';

  @override
  String get licensesAdhanTerms => 'Attribution and changes (1.25x speed)';

  @override
  String get licensesFontsSection => 'Fonts';

  @override
  String get licensesHafsSmart =>
      'KFGQPC Hafs Smart font — owned by KFGQPC, used unmodified';

  @override
  String get licensesMeQuran =>
      'me_quran font — © Meor Ridzuan, non-commercial use';

  @override
  String get licensesCairo => 'Cairo font — SIL Open Font License';

  @override
  String get licensesAmiri => 'Amiri font — SIL Open Font License';

  @override
  String get licensesHafsEula => 'View the Hafs Smart font EULA';

  @override
  String get licensesMeQuranTerms => 'View the me_quran terms';

  @override
  String get licensesCairoOfl => 'View the Cairo OFL';

  @override
  String get licensesAmiriOfl => 'View the Amiri OFL';

  @override
  String get licensesOpenSource => 'Open-source package licenses';

  @override
  String get licensesWithdrawn =>
      'Unlicensed tafsir/translation packs were removed from the app on 2026-10-24.';

  @override
  String get licensesClose => 'Close';

  @override
  String get licensesUnavailable => 'Couldn\'t load the text';

  @override
  String backupPreviewBookmarks(String count) {
    return '$count new bookmarks';
  }

  @override
  String backupPreviewFeelings(String count) {
    return '$count new saved feeling verses';
  }

  @override
  String get backupPreviewLastRead => 'Last-read position will be updated';

  @override
  String backupPreviewPrayerDays(String count) {
    return '$count worship days';
  }

  @override
  String get backupPreviewPlan => 'Khatma progress will be updated';

  @override
  String get backupPreviewTasbih => 'Tasbih data will be merged';

  @override
  String backupPreviewSettings(String count) {
    return '$count settings';
  }

  @override
  String get backupMergeKeepsExisting =>
      'Merge does not overwrite your existing data.';

  @override
  String backupPreviewSkippedDocuments(String count) {
    return 'Skipped $count invalid document(s)';
  }

  @override
  String backupPreviewRejected(String count) {
    return 'Skipped $count invalid entries';
  }

  @override
  String get azkarSearchPlaceholder => 'Search the azkar…';

  @override
  String azkarSearchResultsFor(String count) {
    return 'Search results: $count';
  }

  @override
  String get azkarSearchNoResults => 'No azkar match your search';

  @override
  String azkarSearchMore(String count) {
    return 'Showing the first $count results — try narrowing your search';
  }

  @override
  String libraryPackMeta(String size, String version) {
    return '$size MB · $version';
  }

  @override
  String libraryPackSubtitle(String meta, String titleEn) {
    return '$meta · $titleEn';
  }

  @override
  String libraryPackSize(String size) {
    return '$size MB';
  }

  @override
  String libraryFailedForPack(String failed, String pack) {
    return '$failed — $pack';
  }

  @override
  String trackerGregorianDate(String day, String month, String year) {
    return '$month/$day/$year';
  }

  @override
  String trackerDotSemantics(String day, String state) {
    return '$day: $state';
  }

  @override
  String shareAyahText(String text, String url) {
    return '$text\n\n$url';
  }

  @override
  String get homeSectionQuran => 'Quran & listening';

  @override
  String get homeSectionWorship => 'Daily worship';

  @override
  String get homeSectionMore => 'More';

  @override
  String get homeBlessedDay => 'Blessed day';

  @override
  String get homeGreeting => 'Peace be upon you and Allah\'s mercy';

  @override
  String get homeGreetingBody =>
      'May Allah accept your worship and bless your day and your efforts.';

  @override
  String get homeDailyAyahTitle => 'Ayah of the day';

  @override
  String homeDailyAyahRef(String surah, String ayah) {
    return 'Surah $surah • Ayah $ayah';
  }

  @override
  String get homeDailyAyahCta => 'Read the tafsir';

  @override
  String get homeDailyAyahShare => 'Share the reward';

  @override
  String homeHijriDate(String day, String month, String year) {
    return '$day $month $year AH';
  }

  @override
  String get homeQuickAccess => 'Quick access';

  @override
  String get homeQuickSurahIndex => 'Surah index';

  @override
  String homeQuickSurahIndexHint(String count) {
    return '$count surahs';
  }

  @override
  String get homeQuickAzkar => 'Daily adhkar';

  @override
  String get homeQuickAzkarHint => 'Hisn al-Muslim and dua';

  @override
  String get homeQuickQibla => 'Qibla direction';

  @override
  String get homeQuickQiblaHint => 'A precise, live compass';

  @override
  String get homeQuickKhatma => 'Quran khatmas';

  @override
  String get homeQuickKhatmaHint => 'Track your daily portion and plan';

  @override
  String get qiblaAligned => 'You are facing the Qibla';

  @override
  String get cardinalNorth => 'North';

  @override
  String get cardinalEast => 'East';

  @override
  String get cardinalSouth => 'South';

  @override
  String get cardinalWest => 'West';

  @override
  String qiblaTurnRight(String degrees) {
    return 'Turn the phone $degrees° right';
  }

  @override
  String qiblaTurnLeft(String degrees) {
    return 'Turn the phone $degrees° left';
  }

  @override
  String get more => 'More';

  @override
  String get copyAyah => 'Copy verse';

  @override
  String get ayahCopied => 'Verse copied';

  @override
  String get libraryEmpty => 'No knowledge packs yet';

  @override
  String get bookmarkRemoveBody =>
      'This bookmark will be removed from your list.';

  @override
  String nextPrayerTomorrow(String name, String time) {
    return 'Tomorrow $name $time';
  }

  @override
  String get hadithEmpty => 'No hadith in this pack';

  @override
  String get hadithSearchHint => 'Search hadiths';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get hadithSearchEmpty => 'No results';

  @override
  String get hadithBookmarks => 'Saved hadiths';

  @override
  String get hadithNoBookmarks => 'No saved hadiths';

  @override
  String get hadithShowAll => 'Show all';

  @override
  String get hadithBookmark => 'Save hadith';

  @override
  String get hadithUnbookmark => 'Remove from saved';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsEmpty => 'No downloaded recitations yet';

  @override
  String get downloadsNoSpace =>
      'Not enough space on this device. Free some space, then try again.';

  @override
  String get downloadsDeleteBody =>
      'This file will be removed from your device.';

  @override
  String downloadsTotal(String size) {
    return 'Storage used: $size MB';
  }

  @override
  String downloadsCount(String count) {
    return '$count surahs downloaded';
  }

  @override
  String get downloadsDeleteAll => 'Delete all';

  @override
  String get downloadsDeleteAllBody =>
      'Every downloaded recitation will be removed from your device.';

  @override
  String get downloadDeleted => 'Download deleted';

  @override
  String get downloadsDeletedAll => 'All downloads deleted';

  @override
  String get licensesQuranUthmani =>
      'Uthmani Quran text (Unicode) — Tanzil Project';

  @override
  String get licensesTanzilTerms => 'Attribution and terms';

  @override
  String get prayerSettings => 'Prayer settings';

  @override
  String get prayerCalcMethod => 'Calculation method';

  @override
  String get prayerMadhab => 'Asr madhab';

  @override
  String get prayerConfigNote =>
      'These settings apply to prayer times and reminders on this device.';

  @override
  String get forbiddenWindowsTitle => 'Forbidden times';

  @override
  String get forbiddenWindowsNote =>
      'Voluntary prayer is disliked in these windows.';

  @override
  String get forbiddenAfterFajr => 'After Fajr until sunrise';

  @override
  String get forbiddenZenith => 'Before Dhuhr (zenith)';

  @override
  String get forbiddenAfterAsr => 'After Asr until Maghrib';

  @override
  String get methodEgyptian => 'Egyptian General Authority of Survey';

  @override
  String get methodMuslimWorldLeague => 'Muslim World League';

  @override
  String get methodKarachi => 'University of Islamic Sciences, Karachi';

  @override
  String get methodUmmAlQura => 'Umm al-Qura, Makkah';

  @override
  String get methodDubai => 'Dubai';

  @override
  String get methodKuwait => 'Kuwait';

  @override
  String get methodQatar => 'Qatar';

  @override
  String get methodTurkey => 'Diyanet, Turkey';

  @override
  String get methodNorthAmerica => 'ISNA, North America';

  @override
  String get madhabShafi => 'Shafi (default)';

  @override
  String get madhabHanafi => 'Hanafi';

  @override
  String get qiblaCalibrationHint =>
      'Direction is unreliable — move away from metal and wave the phone in a figure-8.';

  @override
  String get prayerReminderPerPrayer => 'Prayer alerts';

  @override
  String get preAdhanReminder => 'Pre-adhan reminder';

  @override
  String get preAdhanOff => 'Off';

  @override
  String get preAdhanFive => '5 min';

  @override
  String get preAdhanTen => '10 min';

  @override
  String get preAdhanFifteen => '15 min';

  @override
  String get prayerTuning => 'Fine tuning';

  @override
  String get prayerHighLatitude => 'High-latitude rule';

  @override
  String get highLatitudeNone => 'Method default';

  @override
  String get highLatitudeMiddle => 'Middle of the night';

  @override
  String get highLatitudeSeventh => 'Seventh of the night';

  @override
  String get highLatitudeTwilight => 'Twilight angle';

  @override
  String get prayerAdjustmentHint =>
      'Adjust each prayer to match your mosque. Zero means no adjustment.';

  @override
  String get prayerAdjustmentDecrease => 'One minute less';

  @override
  String get prayerAdjustmentIncrease => 'One minute more';

  @override
  String reminderAdhanSoon(String prayer, String minutes) {
    return '$prayer is in $minutes minutes';
  }

  @override
  String get monthlyTimetable => 'Monthly timetable';

  @override
  String get juzIndexTitle => 'Juz index';

  @override
  String juzLabel(String number) {
    return 'Juz $number';
  }

  @override
  String get pageJump => 'Go to page';

  @override
  String get pageJumpHint => 'Page number 1–604';

  @override
  String get pageJumpInvalid => 'Page not found';

  @override
  String get pageJumpGo => 'Go';

  @override
  String get readerFontSize => 'Font size';

  @override
  String get readerLineSpacing => 'Line spacing';

  @override
  String get reminderReliabilityTitle => 'Reminder reliability';

  @override
  String get reminderReliabilityIntro =>
      'Your system may block prayer and azkar reminders — review the items below.';

  @override
  String get reminderIssueNotifications =>
      'Notification permission is off — enable it in your device settings.';

  @override
  String get reminderIssueExactAlarms =>
      'Exact alarms are not allowed — reminders may arrive late.';

  @override
  String get reminderIssueBattery =>
      'Battery optimisation may block reminders — exempt this app.';

  @override
  String get reminderIssueScheduleFailed =>
      'Reminders could not be scheduled — reopen the app to retry.';

  @override
  String get reminderIssueBatteryUnknown =>
      'Battery optimisation could not be checked — make sure this app is exempt from it.';

  @override
  String get reminderFixAction => 'Fix';

  @override
  String get reminderExactAlarmsGranted => 'Exact alarms: granted';

  @override
  String get reminderExactAlarmsDisabled =>
      'Exact alarms: DISABLED — reminders will not fire on time';

  @override
  String get exactAlarmsPromptTitle =>
      'Exact alarms let reminders fire on time';

  @override
  String get exactAlarmsPromptBody =>
      'Reminders arrive through the exact alarm; enabling it from your device settings makes them arrive at their scheduled times.';

  @override
  String get exactAlarmsPromptAction => 'Open exact-alarm settings';

  @override
  String get exactAlarmsPromptDismiss => 'Dismiss this session';

  @override
  String get principlesTitle => 'Principles';

  @override
  String get principlesFree =>
      'Free, with no ads — and no intention of adding any.';

  @override
  String get principlesNoAccount =>
      'No account — everything stays on your device, and backups are yours to keep.';

  @override
  String get principlesAttribution =>
      'Recitations are credited to their reciters — any future list is reviewed by a human before it ships.';

  @override
  String get principlesFuturePaid =>
      'If we ever add a paid feature, every feature here today stays free.';

  @override
  String get reciterPacksTitle => 'Reciter packs';

  @override
  String get reciterPacksIntro =>
      'Shortlists of reciters, chosen with care and reviewed by a human before publishing — no paid placement and no commercial criterion. Recitations stream from their sources as they are, and downloading stays your choice per surah.';

  @override
  String get reciterPacksCriteriaTitle => 'Selection criteria';

  @override
  String get reciterPacksCriterion1 =>
      'Accurate performance and pronunciation — human review';

  @override
  String get reciterPacksCriterion2 => 'Complete Quran (114 surahs)';

  @override
  String get reciterPacksCriterion3 => 'Recording quality and consistency';

  @override
  String get reciterPacksCriterion4 =>
      'Variety of style (murattal / mujawwad / teaching)';

  @override
  String get reciterPacksCriterion5 =>
      'No commercial criterion and no paid ranking';

  @override
  String reciterPacksReviewer(String reviewer) {
    return 'Reviewed by: $reviewer';
  }

  @override
  String get reciterPacksEmpty =>
      'No pack published yet — the first one ships once a human reviewer signs it.';

  @override
  String get adhanTitle => 'Adhan sound';

  @override
  String get adhanDefaultSection => 'Default adhan';

  @override
  String get adhanFajrSection => 'Fajr adhan';

  @override
  String get adhanSameAsDefault => 'Same as default';

  @override
  String get adhanPreview => 'Preview';

  @override
  String get adhanStopPreview => 'Stop';

  @override
  String get adhanPlayAction => 'Play adhan';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version of the app is no longer supported. Update to continue — the app cannot be used before updating.';

  @override
  String get updateRecommendedTitle => 'Update available';

  @override
  String get updateRecommendedBody =>
      'A newer version is available. We recommend updating for the latest improvements and fixes.';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateLater => 'Later';

  @override
  String get updateUnavailable =>
      'Could not open the store. You can update from the app\'s Play Store page.';

  @override
  String get feelingsTitle => 'How are you feeling?';

  @override
  String get feelingsSubtitle =>
      'Pick a feeling and we will show you verses that calm your heart';

  @override
  String get feelingsHomeTitle => 'Verses for your feeling';

  @override
  String get feelingsAyahOfDay => 'Verse of the day';

  @override
  String get feelingsReadAyah => 'Read verse';

  @override
  String get feelingsSectionTitle => 'Feelings and states';

  @override
  String feelingsCount(int count) {
    return '$count feelings';
  }

  @override
  String get feelingsFooterNote =>
      'Verses are from the Quran. Tap any verse to read and reflect';

  @override
  String get feelingsSavedButton => 'My saved verses';

  @override
  String feelingsSavedCount(int count) {
    return '$count verses';
  }

  @override
  String get feelingQalaq => 'Anxiety';

  @override
  String get feelingHuzn => 'Sadness';

  @override
  String get feelingWahda => 'Loneliness';

  @override
  String get feelingHayra => 'Confusion';

  @override
  String get feelingKhawf => 'Fear';

  @override
  String get feelingGhadab => 'Anger';

  @override
  String get feelingImtinam => 'Gratitude';

  @override
  String get feelingAmal => 'Hope';

  @override
  String get feelingsQalaqSubtitle => 'Two verses that calm your heart';

  @override
  String get feelingsGenericSubtitle => 'Two verses from the Quran';

  @override
  String get feelingsReadAndReflect => 'Read and reflect';

  @override
  String get feelingsAnother => 'Another feeling';

  @override
  String get feelingsTadabburTitle => 'Reflection and a touch of calm';

  @override
  String get feelingsTadabburCopy =>
      'Tranquility is not the absence of worry, but remembering Allah with the worry. Whenever your chest tightens, return to remembrance.';

  @override
  String get feelingsSave => 'Save';

  @override
  String get feelingsSaved => 'Saved';

  @override
  String get feelingsShare => 'Share';

  @override
  String get feelingsListen => 'Listen';

  @override
  String get feelingsCopy => 'Copy';

  @override
  String get feelingsCopied => 'Copied';

  @override
  String get feelingsNextVerse => 'Next verse';

  @override
  String get feelingsTadabburScreenTitle => 'Verse reflection';

  @override
  String get feelingsEmpty => 'Tap the save icon on any verse to keep it here';

  @override
  String get feelingsDelete => 'Delete';

  @override
  String get feelingsInvalidParams => 'The required data is invalid.';

  @override
  String feelingsRefLine(String surah, int ayah) {
    return 'Surah $surah, Ayah $ayah';
  }

  @override
  String feelingsMetaLine(String surah, int ayah, int juz) {
    return 'Surah $surah • Ayah $ayah • Juz $juz';
  }

  @override
  String get feelingsHeroSurah => 'Ar-Ra\'d';

  @override
  String qiblaDistanceKm(String km) {
    return 'Distance to the Kaaba: $km km';
  }

  @override
  String get shareMonth => 'Share timetable';

  @override
  String get downloadedOnly => 'Downloaded only';

  @override
  String get noDownloadedSurahs => 'No downloaded surahs for this reciter';

  @override
  String get feelingsSearchHint => 'Search your saved verses…';

  @override
  String get feelingsSort => 'Sort';

  @override
  String get feelingsSortNewest => 'Newest first';

  @override
  String get feelingsSortSurah => 'Mushaf order';

  @override
  String bookmarksSummary(String ayahs, String folders) {
    return 'Saved verses: $ayahs · Folders: $folders';
  }

  @override
  String bookmarksAyahCount(String ayahs) {
    return 'Saved verses: $ayahs';
  }
}
