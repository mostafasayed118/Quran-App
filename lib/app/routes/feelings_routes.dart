part of '../router.dart';

String _feelingsInvalidVersePath(int surah, int ayah) =>
    '${AppRoutes.feelingsVerse}?${AppRouteQuery.surah}=$surah'
    '&${AppRouteQuery.ayah}=$ayah&${AppRouteQuery.feeling}=nope';

/// Q43–Q46: feelings picker, verse list, verse detail and saved verses.
List<RouteBase> _feelingsRoutes() => [
  GoRoute(
    path: AppRoutes.feelings,
    builder: (_, _) => RouteCubitScope<FeelingsCubit>(
      create: () => FeelingsCubit(getIt<FeelingsRepository>()),
      identity: AppRoutes.feelings,
      start: (cubit) => cubit.start(),
      child: const FeelingsScreen(),
    ),
  ),
  GoRoute(
    path: AppRoutes.feelingsVerses,
    builder: (context, state) {
      final key = FeelingKey.fromValue(
        state.uri.queryParameters[AppRouteQuery.feeling],
      );
      if (key == null) {
        return Scaffold(
          body: Center(
            child: Text(AppLocalizations.of(context).feelingsInvalidParams),
          ),
        );
      }
      return RouteCubitScope<FeelingVersesCubit>(
        create: () => FeelingVersesCubit(getIt<FeelingsRepository>(), key),
        identity: '${AppRoutes.feelingsVerses}:${key.value}',
        start: (cubit) => cubit.start(),
        child: const FeelingVersesScreen(),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.feelingsVerse,
    // The ayah count is read asynchronously from the surahs/ayahs tables, so
    // the sync builder cannot range-check. Redirect out-of-range links to the
    // shipped invalid-params UI (an unrecognised feeling key) instead of
    // opening a verse that does not exist.
    redirect: (context, state) async {
      final params = state.uri.queryParameters;
      final key = FeelingKey.fromValue(params[AppRouteQuery.feeling]);
      final surah = int.tryParse(params[AppRouteQuery.surah] ?? '');
      final ayah = int.tryParse(params[AppRouteQuery.ayah] ?? '');
      if (key == null || surah == null || ayah == null) return null;
      if (surah < 1 || surah > kSurahCount || ayah < 1) {
        return _feelingsInvalidVersePath(surah, ayah);
      }
      final count = (await getIt<AyahRepository>().surahAyahs(surah)).length;
      if (ayah > count) return _feelingsInvalidVersePath(surah, ayah);
      return null;
    },
    builder: (context, state) {
      final params = state.uri.queryParameters;
      final key = FeelingKey.fromValue(params[AppRouteQuery.feeling]);
      final surah = int.tryParse(params[AppRouteQuery.surah] ?? '');
      final ayah = int.tryParse(params[AppRouteQuery.ayah] ?? '');
      if (key == null || surah == null || ayah == null) {
        return Scaffold(
          body: Center(
            child: Text(AppLocalizations.of(context).feelingsInvalidParams),
          ),
        );
      }
      return RouteCubitScope<VerseDetailCubit>(
        create: () => VerseDetailCubit(
          getIt<FeelingsRepository>(),
          key,
          surah,
          ayah,
          playSurah: (s, name) =>
              getIt<SurahPlayback>().playDefaultForSurah(s, surahName: name),
        ),
        identity: '${AppRoutes.feelingsVerse}:$surah:$ayah:${key.value}',
        start: (cubit) => cubit.start(),
        child: const VerseDetailScreen(),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.feelingsSaved,
    builder: (_, _) => RouteCubitScope<SavedVersesCubit>(
      create: () => SavedVersesCubit(
        getIt<FeelingsRepository>(),
        lookup: getIt<AyahLookup>(),
        batch: getIt<AyahBatchLookup>(),
      ),
      identity: AppRoutes.feelingsSaved,
      start: (cubit) => cubit.start(),
      child: const SavedVersesScreen(),
    ),
  ),
];
