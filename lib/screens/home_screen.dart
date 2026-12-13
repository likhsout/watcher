import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../models/omdb_search_item.dart';
import '../models/show.dart';
import '../providers/show_provider.dart';
import '../services/app_update_service.dart';
import '../services/omdb_service.dart';
import '../services/tmdb_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_shapes.dart';
import '../utils/status_style.dart';
import '../widgets/expressive_empty_state.dart';
import '../widgets/expressive_motion.dart';
import '../widgets/expressive_progress.dart';
import '../widgets/expressive_sheet.dart';
import '../widgets/glass_container.dart';
import '../widgets/personalize_panel.dart';
import '../widgets/poster_image.dart';
import '../widgets/round_step_button.dart';
import '../widgets/update_popup_dialog.dart';
import 'add_edit_show_screen.dart';
import 'release_calendar_screen.dart';
import 'show_detail_screen.dart';

enum SortOption { dateAdded, rating, title, year }

enum TypeFilter { all, movies, series }

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOverflowNext;

  const HomeScreen({super.key, this.onOverflowNext});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  static const _categories = <String>[
    'All',
    'Watching',
    'Completed',
    'Plan to Watch',
    'On Hold',
    'Dropped',
  ];

  final _searchController = TextEditingController();

  final _searchFocus = FocusNode();

  final ScrollController _categoryScrollController = ScrollController();

  late final PageController _pageController;

  Timer? _debounce;

  List<_OnlineSearchSuggestion> _onlineResults =
      const <_OnlineSearchSuggestion>[];

  int _searchRequestId = 0;

  bool _searching = false;
  bool _adding = false;

  String? _searchError;

  bool _isSearchFocused = false;

  SortOption _currentSort = SortOption.dateAdded;

  TypeFilter _typeFilter = TypeFilter.all;

  int _activeCategoryIndex = 0;

  bool _backgroundSeriesSyncScheduled = false;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    final initialCat = context.read<ShowProvider>().selectedCategory;

    final initialIndex = _categories
        .indexOf(initialCat)
        .clamp(0, _categories.length - 1);

    _activeCategoryIndex = initialIndex;

    _pageController = PageController(initialPage: initialIndex);

    _searchFocus.addListener(() {
      if (!mounted) {
        return;
      }

      setState(() => _isSearchFocused = _searchFocus.hasFocus);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      _scrollToCategory(initialIndex);
    });

    _scheduleUpdateCheck();
  }

  @override
  void dispose() {
    _debounce?.cancel();

    _searchController.dispose();
    _searchFocus.dispose();

    _pageController.dispose();

    _categoryScrollController.dispose();

    super.dispose();
  }

  // ==========================================================
  // STARTUP GITHUB UPDATE CHECK
  // ==========================================================

  static bool _updateCheckedThisSession = false;

  void _scheduleUpdateCheck() {
    if (_updateCheckedThisSession) {
      return;
    }

    _updateCheckedThisSession = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 1800), () async {
        if (!mounted) {
          return;
        }

        try {
          final info = await PackageInfo.fromPlatform();
          final appVersion = info.version;
          final buildNumber = info.buildNumber;

          final newerRelease = await AppUpdateService.checkForNewVersion(
            currentVersion: appVersion,
            buildNumber: buildNumber,
          );

          if (!mounted || newerRelease == null) {
            return;
          }

          await UpdatePopupDialog.show(
            context,
            release: newerRelease,
            currentVersion: 'v$appVersion',
            buildNumber: buildNumber,
          );
        } catch (_) {
          // Fail silently on background check to avoid disturbing the user
        }
      });
    });
  }

  // ==========================================================
  // BACKGROUND EPISODE SYNC
  // ==========================================================

  void _scheduleBackgroundSeriesSync(ShowProvider provider) {
    if (_backgroundSeriesSyncScheduled || provider.loading) {
      return;
    }

    _backgroundSeriesSyncScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 4000), () {
        if (!mounted) {
          return;
        }

        unawaited(
          context.read<ShowProvider>().syncSeriesMetadataInBackground(),
        );
      });
    });
  }

  // ==========================================================
  // RESET HOME
  // ==========================================================

  void resetToAll() {
    if (_categories.isNotEmpty) {
      _onCategorySelected(0);
    }

    unawaited(context.read<ShowProvider>().syncSeriesMetadataInBackground());
  }

  // ==========================================================
  // EXTERNAL CATEGORY NAVIGATION
  // ==========================================================

  void goToCategory(String category) {
    final index = _categories.indexOf(category);

    if (index == -1) {
      return;
    }

    _onCategorySelected(index);
  }

  // ==========================================================
  // CATEGORY
  // ==========================================================

  void _scrollToCategory(int index) {
    if (!_categoryScrollController.hasClients) {
      return;
    }

    const itemWidth = 115.0;

    final screenWidth = MediaQuery.of(context).size.width;

    final currentOffset = _categoryScrollController.offset;

    final itemLeft = index * itemWidth;

    final itemRight = itemLeft + itemWidth;

    double targetOffset = currentOffset;

    if (itemRight > currentOffset + screenWidth - 16) {
      targetOffset = itemRight - screenWidth + 32;
    } else if (itemLeft < currentOffset + 16) {
      targetOffset = itemLeft - 16;
    }

    final clampedOffset = targetOffset.clamp(
      0.0,
      _categoryScrollController.position.maxScrollExtent,
    );

    if ((clampedOffset - currentOffset).abs() > 1.0) {
      _categoryScrollController.animateTo(
        clampedOffset,
        duration: AppMotion.medium,
        curve: AppMotion.emphasized,
      );
    }
  }

  void _onCategorySelected(int index) {
    if (index < 0 || index >= _categories.length) {
      return;
    }

    if (_activeCategoryIndex != index) {
      setState(() => _activeCategoryIndex = index);
    }

    final category = _categories[index];

    context.read<ShowProvider>().setCategory(category);

    if (_pageController.hasClients) {
      final currentPage = _pageController.page?.round();

      if (currentPage != index) {
        _pageController.animateToPage(
          index,
          duration: AppMotion.medium,
          curve: AppMotion.emphasized,
        );
      }
    }

    _scrollToCategory(index);
  }

  void _onPageChanged(int index) {
    if (index < 0 || index >= _categories.length) {
      return;
    }

    if (_activeCategoryIndex != index) {
      setState(() => _activeCategoryIndex = index);
    }

    final category = _categories[index];

    context.read<ShowProvider>().setCategory(category);

    _scrollToCategory(index);
  }

  // ==========================================================
  // SMART SEARCH QUERY
  // Supports:
  //   Batman
  //   Batman 2022
  //   Batman (2022)
  // ==========================================================

  ({String title, String? year}) _parseSearchQuery(String rawQuery) {
    final trimmed = rawQuery.trim();

    final match = RegExp(
      r'^(.*?)(?:\s*\(?(18|19|20)\d{2}\)?)\s*$',
    ).firstMatch(trimmed);

    if (match == null) {
      return (title: trimmed, year: null);
    }

    final fullYearMatch = RegExp(
      r'(18|19|20)\d{2}',
    ).firstMatch(match.group(0) ?? '');

    final title = (match.group(1) ?? '').trim();
    final year = fullYearMatch?.group(0);

    // Only treat the year as a filter when a title exists before it.
    // A query such as "2022" keeps the old normal-search behavior.
    if (title.isEmpty || year == null) {
      return (title: trimmed, year: null);
    }

    return (title: title, year: year);
  }

  bool _yearMatches(String sourceYear, String year) {
    return RegExp(
      r'(?<!\d)' + RegExp.escape(year) + r'(?!\d)',
    ).hasMatch(sourceYear);
  }

  // ==========================================================
  // SEARCH
  // ==========================================================

  void _onSearchChanged(String value) {
    context.read<ShowProvider>().setSearchQuery(value);

    if (mounted) {
      setState(() {});
    }

    _debounce?.cancel();

    if (value.trim().length < 2) {
      _searchRequestId++;
      setState(() {
        _onlineResults = const <_OnlineSearchSuggestion>[];

        _searching = false;
        _searchError = null;
      });

      return;
    }

    _debounce = Timer(
      const Duration(milliseconds: 550),
      () => _searchOnline(value),
    );
  }

  Future<void> _searchOnline(String query) async {
    final requestId = ++_searchRequestId;

    setState(() {
      _searching = true;
      _searchError = null;
    });

    try {
      final parsedQuery = _parseSearchQuery(query);
      String cleanQuery = parsedQuery.title;
      final requestedYear = parsedQuery.year;

      final lower = cleanQuery.toLowerCase();

      // স্পেশাল কেইস হ্যান্ডলিং (যেমন: its বা it's উভয়কেই সঠিকভাবে মেইনটেইন করা)
      if (lower == 'its' || lower == "it's") {
        cleanQuery = "It's";
      } else if (lower.startsWith('its ')) {
        cleanQuery = cleanQuery.replaceFirst(
          RegExp(r'its', caseSensitive: false),
          "It's",
        );
      } else if (lower == 'spiderman') {
        cleanQuery = 'Spider-Man';
      } else if (lower.contains('spiderman')) {
        cleanQuery = cleanQuery.replaceAll(
          RegExp(r'spiderman', caseSensitive: false),
          'Spider-Man',
        );
      }

      List<_OnlineSearchSuggestion> suggestions =
          const <_OnlineSearchSuggestion>[];
      String? omdbError;

      try {
        final omdbResults = await OmdbService.search(cleanQuery);
        final filteredOmdb = requestedYear == null
            ? omdbResults
            : omdbResults
                  .where((item) => _yearMatches(item.year, requestedYear))
                  .toList(growable: false);
        suggestions = filteredOmdb
            .map(_OnlineSearchSuggestion.fromOmdb)
            .toList(growable: false);
      } on OmdbException catch (error) {
        omdbError = error.message;
      }

      if (!mounted ||
          requestId != _searchRequestId ||
          _searchController.text.trim() != query.trim()) {
        return;
      }

      String? finalError;

      // Fall back to TMDB when OMDb returns no matches or fails (e.g.
      // "Too many results." on short queries, newer/regional titles, etc.).
      if (suggestions.isEmpty) {
        try {
          final tmdbResults = await TmdbService.searchTitles(cleanQuery);
          final filteredTmdb = requestedYear == null
              ? tmdbResults
              : tmdbResults
                    .where((item) => _yearMatches(item.year, requestedYear))
                    .toList(growable: false);
          suggestions = filteredTmdb
              .map(_OnlineSearchSuggestion.fromTmdb)
              .toList(growable: false);
        } catch (_) {
          if (omdbError != null) {
            finalError = omdbError;
          }
        }
      }

      if (!mounted ||
          requestId != _searchRequestId ||
          _searchController.text.trim() != query.trim()) {
        return;
      }

      setState(() {
        _onlineResults = suggestions;
        _searchError = suggestions.isEmpty ? finalError : null;
      });
    } finally {
      if (mounted && requestId == _searchRequestId) {
        setState(() => _searching = false);
      }
    }
  }

  // ==========================================================
  // HANDLE ONLINE RESULT
  // ==========================================================

  Future<void> _handleOnlineResult(_OnlineSearchSuggestion item) async {
    if (_adding) {
      return;
    }

    final provider = context.read<ShowProvider>();

    final existing = item.omdbItem != null
        ? provider.findLibraryMatchForImdb(
            imdbId: item.omdbItem!.imdbId,
            title: item.title,
            type: item.type,
            yearText: item.year,
          )
        : provider.findLibraryMatchForTmdb(
            tmdbId: item.tmdbItem!.id,
            mediaType: item.tmdbItem!.mediaType,
            title: item.title,
            yearText: item.year,
          );

    if (existing != null) {
      _clearSearch();

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShowDetailScreen(showId: existing.id),
        ),
      );

      return;
    }

    await _addOnlineResult(item);
  }

  // ==========================================================
  // ADD ONLINE
  // ==========================================================

  Future<void> _addOnlineResult(_OnlineSearchSuggestion item) async {
    if (_adding) {
      return;
    }

    setState(() => _adding = true);

    final messenger = ScaffoldMessenger.of(context);

    try {
      Show show;

      if (item.omdbItem != null) {
        final omdbItem = item.omdbItem!;
        try {
          show = await OmdbService.getDetails(omdbItem.imdbId);

          if (show.isSeries) {
            try {
              final season = await OmdbService.getSeason(show.id, 1);

              if (season.episodeCount > 0) {
                show = show.copyWith(
                  seasonEpisodeCounts: <int, int>{1: season.episodeCount},
                  seasonEpisodeCountFinalized: const <int, bool>{1: false},
                  updatedAt: show.updatedAt,
                );
              }
            } on OmdbException {
              // TMDB background sync handles it later.
            }
          }
        } on OmdbException {
          show = Show.fromSearchResult(omdbItem.toJson());
        }
      } else {
        final tmdbItem = item.tmdbItem!;
        final imdbId = await TmdbService.getImdbId(
          tmdbItem.id,
          tmdbItem.mediaType,
        );

        if (imdbId != null && imdbId.isNotEmpty) {
          try {
            show = await OmdbService.getDetails(imdbId);

            if (show.isSeries) {
              try {
                final season = await OmdbService.getSeason(show.id, 1);

                if (season.episodeCount > 0) {
                  show = show.copyWith(
                    seasonEpisodeCounts: <int, int>{1: season.episodeCount},
                    seasonEpisodeCountFinalized: const <int, bool>{1: false},
                    updatedAt: show.updatedAt,
                  );
                }
              } on OmdbException {
                // TMDB background sync handles it later.
              }
            }
          } on OmdbException {
            show = _createTmdbFallbackShow(
              tmdbItem,
              'tmdb_${tmdbItem.mediaType}_${tmdbItem.id}',
            );
          }
        } else {
          show = _createTmdbFallbackShow(
            tmdbItem,
            'tmdb_${tmdbItem.mediaType}_${tmdbItem.id}',
          );
        }
      }

      if (!mounted) {
        return;
      }

      final provider = context.read<ShowProvider>();

      final existing = provider.findLibraryMatch(
        exactId: show.id,
        tmdbId: item.tmdbItem?.id,
        tmdbMediaType: item.tmdbItem?.mediaType,
        title: show.title,
        type: show.type,
        yearText: show.yearText,
      );

      if (existing != null) {
        _clearSearch();

        if (!mounted) {
          return;
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ShowDetailScreen(showId: existing.id),
          ),
        );

        return;
      }

      final added = await provider.addShow(show);

      if (!mounted) {
        return;
      }

      if (added) {
        _clearSearch();

        if (show.isSeries) {
          unawaited(provider.syncSeriesMetadataForShow(show.id, force: true));
        }

        messenger.showSnackBar(
          SnackBar(content: Text('${item.title} added to Plan to Watch.')),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('This title is already in your watchlist.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _adding = false);
      }
    }
  }

  // ==========================================================
  // CLEAR SEARCH
  // ==========================================================

  void _clearSearch() {
    _debounce?.cancel();
    _searchRequestId++;

    _searchController.clear();

    _searchFocus.unfocus();

    context.read<ShowProvider>().setSearchQuery('');

    setState(() {
      _onlineResults = const <_OnlineSearchSuggestion>[];

      _searching = false;
      _searchError = null;
    });
  }

  Show _createTmdbFallbackShow(TmdbDiscoverItem item, String id) {
    final now = DateTime.now();
    return Show(
      id: id,
      title: item.title,
      type: item.mediaType == 'tv' ? 'Series' : 'Movie',
      yearText: item.year,
      genre: 'N/A',
      director: 'N/A',
      writer: 'N/A',
      actors: 'N/A',
      language: 'N/A',
      awards: 'N/A',
      runtimeMinutes: 0,
      currentSeason: 1,
      currentEpisode: 0,
      totalSeasons: 1,
      seasonProgress: const <int, int>{},
      seasonEpisodeCounts: const <int, int>{},
      seasonEpisodeCountFinalized: const <int, bool>{},
      posterUrl: item.posterUrl ?? '',
      plot: item.overview,
      rating: item.voteAverage > 0
          ? double.parse(item.voteAverage.toStringAsFixed(1))
          : 0.0,
      status: 'Plan to Watch',
      createdAt: now,
      updatedAt: now,
    );
  }

  // ==========================================================
  // MANUAL ADD
  // ==========================================================

  Future<void> _openManualAdd({String? initialTitle}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditShowScreen(initialTitle: initialTitle),
      ),
    );

    if (result == true && mounted) {
      if (initialTitle != null) {
        _clearSearch();
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Added to Watcher.')));

      unawaited(context.read<ShowProvider>().syncSeriesMetadataInBackground());
    }
  }

  // ==========================================================
  // SORT FILTER
  // ==========================================================

  void _openSortFilterSheet() {
    showExpressiveModalSheet<void>(
      context: context,
      title: 'Sort & Filter',
      subtitle: 'Order and filter titles in your watchlist',
      maxHeightFraction: 0.65,
      body: StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final scheme = Theme.of(sheetContext).colorScheme;

          Widget buildChip({
            required String label,
            required bool selected,
            required VoidCallback onTap,
          }) {
            return Material(
              color: selected
                  ? scheme.secondaryContainer
                  : scheme.surfaceContainerHighest,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Text(
                      label,
                      style: Theme.of(sheetContext).textTheme.labelLarge
                          ?.copyWith(
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: selected
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'SORT BY',
                style: Theme.of(sheetContext).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SortOption.values
                    .map((opt) {
                      final name = switch (opt) {
                        SortOption.dateAdded => 'Recent Activity',
                        SortOption.rating => 'Rating',
                        SortOption.title => 'Title (A-Z)',
                        SortOption.year => 'Release Year',
                      };
                      return buildChip(
                        label: name,
                        selected: _currentSort == opt,
                        onTap: () {
                          setState(() => _currentSort = opt);
                          setSheetState(() {});
                        },
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 20),
              Text(
                'FORMAT FILTER',
                style: Theme.of(sheetContext).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TypeFilter.values
                    .map((tf) {
                      final name = switch (tf) {
                        TypeFilter.all => 'All Formats',
                        TypeFilter.movies => 'Movies Only',
                        TypeFilter.series => 'Series Only',
                      };
                      return buildChip(
                        label: name,
                        selected: _typeFilter == tf,
                        onTap: () {
                          setState(() => _typeFilter = tf);
                          setSheetState(() {});
                        },
                      );
                    })
                    .toList(growable: false),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==========================================================
  // DELETE
  // ==========================================================

  Future<void> _deleteShow(Show show) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Delete Title?'),
          content: Text('Do you want to remove "${show.title}" from Watcher?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await context.read<ShowProvider>().deleteShow(show.id);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('"${show.title}" deleted.')));
      }
    }
  }

  // ==========================================================
  // CATEGORY LIST BUILDING
  // ==========================================================

  List<Show> _showsForCategory(List<Show> input, String category) {
    Iterable<Show> result = input;

    if (category != 'All') {
      result = result.where((show) => show.status == category);
    }

    final rawQuery = _searchController.text.trim();

    if (rawQuery.isNotEmpty) {
      final parsedQuery = _parseSearchQuery(rawQuery);
      final titleQuery = parsedQuery.title.toLowerCase();
      final requestedYear = parsedQuery.year;

      result = result.where((show) {
        if (requestedYear != null) {
          final titleMatches = show.title.toLowerCase().contains(titleQuery);
          final yearMatches = _yearMatches(show.yearText, requestedYear);

          return titleMatches && yearMatches;
        }

        final query = rawQuery.toLowerCase();

        return show.title.toLowerCase().contains(query) ||
            show.yearText.toLowerCase().contains(query) ||
            show.genre.toLowerCase().contains(query) ||
            show.type.toLowerCase().contains(query) ||
            show.status.toLowerCase().contains(query);
      });
    }

    return result.toList(growable: false);
  }

  // ==========================================================
  // SORT
  // ==========================================================

  List<Show> _processShows(List<Show> input, [String? selectedTag]) {
    var filtered = input;

    if (selectedTag != null && selectedTag.isNotEmpty) {
      filtered = filtered
          .where((show) => show.customTags.contains(selectedTag))
          .toList();
    }

    if (_typeFilter == TypeFilter.movies) {
      filtered = filtered.where((show) => !show.isSeries).toList();
    } else if (_typeFilter == TypeFilter.series) {
      filtered = filtered.where((show) => show.isSeries).toList();
    }

    final sorted = List<Show>.from(filtered);

    switch (_currentSort) {
      case SortOption.dateAdded:
        sorted.sort((a, b) {
          final activity = b.recentActivityAt.compareTo(a.recentActivityAt);

          if (activity != 0) {
            return activity;
          }

          return b.createdAt.compareTo(a.createdAt);
        });

        break;

      case SortOption.rating:
        sorted.sort((a, b) => b.rating.compareTo(a.rating));

        break;

      case SortOption.title:
        sorted.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );

        break;

      case SortOption.year:
        sorted.sort((a, b) => b.yearText.compareTo(a.yearText));

        break;
    }

    return sorted;
  }

  // ==========================================================
  // LIBRARY LOAD FAILURE
  // ==========================================================

  Future<void> _confirmStartFresh(ShowProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start with an empty library?'),
        content: const Text(
          'Your unreadable library stays saved on this device as a copy, '
          'but Watcher will start saving new changes again. If you have a '
          'backup, restore it from Settings → Data & Backup instead.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Start fresh'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.discardUnreadableLibrary();
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Rebuild on any library/filter change. `revision` increments on every
    // ShowProvider notification, so this is O(1) instead of hashing every
    // show on each change.
    context.select<ShowProvider, int>((provider) => provider.revision);

    final provider = context.read<ShowProvider>();

    final theme = Theme.of(context);

    _scheduleBackgroundSeriesSync(provider);

    final currentCatIndex = _activeCategoryIndex.clamp(
      0,
      _categories.length - 1,
    );

    final searchQueryText = _searchController.text.trim();
    final showSearchPanel =
        searchQueryText.length >= 2 &&
        (_isSearchFocused ||
            _searching ||
            _onlineResults.isNotEmpty ||
            _searchError != null);

    return PopScope(
      canPop: currentCatIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }

        if (currentCatIndex != 0) {
          _onCategorySelected(0);
        }
      },
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Watcher', style: theme.textTheme.headlineMedium),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Personalize',
                        icon: const Icon(Icons.palette_outlined),
                        onPressed: () => showPersonalizeSheet(context),
                      ),
                      IconButton(
                        tooltip: 'Release Calendar',
                        icon: const Icon(Icons.calendar_month_rounded),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReleaseCalendarScreen(),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sort & Filter',
                        icon: Icon(
                          Icons.tune_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        onPressed: _openSortFilterSheet,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (provider.libraryLoadFailed)
              _LibraryLoadErrorBanner(
                message:
                    provider.libraryLoadError ??
                    'Your saved library could not be read.',
                onStartFresh: () => _confirmStartFresh(provider),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: _GlassSearchBar(
                controller: _searchController,
                focusNode: _searchFocus,
                isFocused: _isSearchFocused,
                loading: _searching || _adding,
                onChanged: _onSearchChanged,
                onAdd: _openManualAdd,
                onClear: _clearSearch,
              ),
            ),

            Expanded(
              child: Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      SizedBox(
                        height: 42,
                        child: ListView.separated(
                          controller: _categoryScrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            final count = _showsForCategory(
                              provider.allShows,
                              category,
                            ).length;

                            return _CategoryPill(
                              category: category,
                              count: count,
                              selected: currentCatIndex == index,
                              onTap: () => _onCategorySelected(index),
                            );
                          },
                        ),
                      ),

                      if (provider.allCustomTags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: provider.allCustomTags.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                final isSelected = provider.selectedTag == null;
                                return FilterChip(
                                  showCheckmark: false,
                                  label: Text(
                                    'All Tags',
                                    style: TextStyle(
                                      fontSize:
                                          theme.textTheme.labelMedium?.fontSize,
                                    ),
                                  ),
                                  selected: isSelected,
                                  backgroundColor:
                                      theme.colorScheme.surfaceContainerLowest,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  onSelected: (_) =>
                                      provider.setSelectedTag(null),
                                );
                              }
                              final tag = provider.allCustomTags[index - 1];
                              final isSelected = provider.selectedTag == tag;
                              return FilterChip(
                                showCheckmark: false,
                                label: Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize:
                                        theme.textTheme.labelMedium?.fontSize,
                                  ),
                                ),
                                selected: isSelected,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerLowest,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                onSelected: (selected) {
                                  provider.setSelectedTag(
                                    selected ? tag : null,
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),

                      Expanded(
                        child: provider.loading
                            ? ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                itemCount: 5,
                                itemBuilder: (_, _) => const ShowRowSkeleton(),
                              )
                            : GestureDetector(
                                onHorizontalDragEnd: (details) {
                                  if (currentCatIndex ==
                                          _categories.length - 1 &&
                                      (details.primaryVelocity ?? 0) < -300) {
                                    widget.onOverflowNext?.call();
                                  }
                                },
                                child: PageView.builder(
                                  controller: _pageController,
                                  physics: const PageScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                                  allowImplicitScrolling: false,
                                  onPageChanged: _onPageChanged,
                                  itemCount: _categories.length,
                                  itemBuilder: (context, catIndex) {
                                    final pageCategory = _categories[catIndex];

                                    final categoryShows = _processShows(
                                      _showsForCategory(
                                        provider.allShows,
                                        pageCategory,
                                      ),
                                      provider.selectedTag,
                                    );

                                    if (categoryShows.isEmpty) {
                                      return _EmptyState(
                                        category: pageCategory,
                                      );
                                    }

                                    return ListView.builder(
                                      scrollCacheExtent:
                                          const ScrollCacheExtent.pixels(350),
                                      physics: const BouncingScrollPhysics(),
                                      padding: EdgeInsets.fromLTRB(
                                        16,
                                        6,
                                        16,
                                        MediaQuery.paddingOf(context).bottom +
                                            110,
                                      ),
                                      itemCount: categoryShows.length,
                                      itemBuilder: (context, index) {
                                        final show = categoryShows[index];

                                        return RepaintBoundary(
                                          child: _ShowRow(
                                            show: show,
                                            onOpen: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ShowDetailScreen(
                                                      showId: show.id,
                                                    ),
                                              ),
                                            ),
                                            onDelete: () => _deleteShow(show),
                                            onIncrement: () {
                                              HapticFeedback.lightImpact();
                                              provider.incrementEpisode(
                                                show.id,
                                              );
                                            },
                                            onDecrement: () {
                                              HapticFeedback.lightImpact();
                                              provider.decrementEpisode(
                                                show.id,
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),

                  if (showSearchPanel)
                    Positioned(
                      top: 0,
                      left: 16,
                      right: 16,
                      child: _OnlineSearchPanel(
                        query: searchQueryText,
                        loading: _searching,
                        error: _searchError,
                        results: _onlineResults,
                        onSelect: _handleOnlineResult,
                        onManualAdd: () =>
                            _openManualAdd(initialTitle: searchQueryText),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SEARCH BAR
// ============================================================

class _GlassSearchBar extends StatelessWidget {
  final TextEditingController controller;

  final FocusNode focusNode;

  final bool isFocused;
  final bool loading;

  final ValueChanged<String> onChanged;

  final VoidCallback onAdd;
  final VoidCallback onClear;

  const _GlassSearchBar({
    required this.controller,
    required this.focusNode,
    required this.isFocused,
    required this.loading,
    required this.onChanged,
    required this.onAdd,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AnimatedContainer(
      duration: ExpressiveMotion.duration(context, AppMotion.fast),
      curve: ExpressiveMotion.standardCurve,
      decoration: ShapeDecoration(
        color: colors.surfaceContainerLowest,
        shape: StadiumBorder(
          side: isFocused
              ? BorderSide(
                  color: colors.primary.withValues(alpha: 0.55),
                  width: 1.5,
                )
              : AppDepth.hairlineSide(theme.brightness),
        ),
        shadows: AppDepth.card(theme.brightness),
      ),
      child: SizedBox(
        height: 52,
        child: Row(
          children: <Widget>[
            const SizedBox(width: 16),

            Icon(
              Icons.search_rounded,
              size: 22,
              color: isFocused ? colors.primary : colors.onSurfaceVariant,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  hintText: 'Search movie or series...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),

            AnimatedSwitcher(
              duration: ExpressiveMotion.duration(context, AppMotion.fast),
              child: loading
                  ? const Padding(
                      key: ValueKey<String>('loading'),
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : controller.text.isNotEmpty
                  ? IconButton(
                      key: const ValueKey<String>('clear'),
                      tooltip: 'Clear',
                      iconSize: 20,
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    )
                  : const SizedBox.shrink(key: ValueKey<String>('empty')),
            ),

            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Material(
                color: colors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onAdd,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.add_rounded,
                      color: colors.onPrimary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ONLINE SEARCH
// ============================================================

class _OnlineSearchSuggestion {
  final OmdbSearchItem? omdbItem;
  final TmdbDiscoverItem? tmdbItem;

  const _OnlineSearchSuggestion._({this.omdbItem, this.tmdbItem});

  factory _OnlineSearchSuggestion.fromOmdb(OmdbSearchItem item) {
    return _OnlineSearchSuggestion._(omdbItem: item);
  }

  factory _OnlineSearchSuggestion.fromTmdb(TmdbDiscoverItem item) {
    return _OnlineSearchSuggestion._(tmdbItem: item);
  }

  String get title => omdbItem?.title ?? tmdbItem!.title;

  String get year => omdbItem?.year ?? tmdbItem!.year;

  String get type {
    if (omdbItem != null) {
      return omdbItem!.type;
    }
    return tmdbItem!.mediaType == 'tv' ? 'series' : 'movie';
  }

  String get posterUrl => omdbItem?.posterUrl ?? tmdbItem?.posterUrl ?? '';
}

class _OnlineSearchPanel extends StatelessWidget {
  final String query;

  final bool loading;

  final String? error;

  final List<_OnlineSearchSuggestion> results;

  final ValueChanged<_OnlineSearchSuggestion> onSelect;

  final VoidCallback onManualAdd;

  const _OnlineSearchPanel({
    required this.query,
    required this.loading,
    required this.error,
    required this.results,
    required this.onSelect,
    required this.onManualAdd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final provider = context.watch<ShowProvider>();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppShapes.card),
        border: Border.fromBorderSide(AppDepth.hairlineSide(theme.brightness)),
        boxShadow: AppDepth.floating(theme.brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppShapes.card),
        child: Container(
          constraints: const BoxConstraints(maxHeight: 280),
          child: loading && results.isEmpty
              ? SizedBox(
                  height: 70,
                  child: Center(
                    child: Text(
                      'Searching...',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : error != null
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: onManualAdd,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text('Add "$query" manually'),
                      ),
                    ],
                  ),
                )
              : results.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'No online suggestions for "$query".',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: onManualAdd,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text('Add "$query" manually'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: results.length + 1,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: AppDepth.hairline(theme.brightness),
                  ),
                  itemBuilder: (context, index) {
                    if (index == results.length) {
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.add_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(
                          'Not listed? Add "$query" manually',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        onTap: onManualAdd,
                      );
                    }

                    final item = results[index];

                    final existing = item.omdbItem != null
                        ? provider.findLibraryMatchForImdb(
                            imdbId: item.omdbItem!.imdbId,
                            title: item.title,
                            type: item.type,
                            yearText: item.year,
                          )
                        : provider.findLibraryMatchForTmdb(
                            tmdbId: item.tmdbItem!.id,
                            mediaType: item.tmdbItem!.mediaType,
                            title: item.title,
                            yearText: item.year,
                          );

                    final statusColor = existing != null
                        ? StatusStyle.color(existing.status, theme.brightness)
                        : theme.colorScheme.primary;

                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      leading: PosterImage(
                        url: item.posterUrl,
                        width: 34,
                        height: 50,
                        radius: AppShapes.groupInner,
                      ),
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        '${item.type} • ${item.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: existing == null
                          ? Icon(
                              Icons.add_circle_rounded,
                              color: theme.colorScheme.primary,
                              size: 24,
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(
                                  statusColor.withValues(alpha: 0.16),
                                  theme.colorScheme.surfaceContainerLowest,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppShapes.pill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: statusColor,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    existing.status,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      onTap: () => onSelect(item),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

// ============================================================
// CATEGORY PILL
// ============================================================

class _CategoryPill extends StatelessWidget {
  final String category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = StatusStyle.color(category, theme.brightness);
    final activeBg = StatusStyle.pillBackground(
      category,
      scheme,
      theme.brightness,
    );

    return ExpressivePressable(
      pressedScale: 0.96,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: AnimatedContainer(
            duration: ExpressiveMotion.duration(context, AppMotion.fast),
            curve: ExpressiveMotion.standardCurve,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? activeBg : scheme.surfaceContainerLowest,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : AppDepth.hairlineSide(theme.brightness),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  category,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? color : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.18)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(AppShapes.pill),
                  ),
                  child: AnimatedSwitcher(
                    duration: ExpressiveMotion.duration(
                      context,
                      AppMotion.fast,
                    ),
                    child: Text(
                      '$count',
                      key: ValueKey<int>(count),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected ? color : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SHOW ROW
// ============================================================

class _ShowRow extends StatefulWidget {
  final Show show;

  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _ShowRow({
    required this.show,
    required this.onOpen,
    required this.onDelete,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  State<_ShowRow> createState() => _ShowRowState();
}

class _ShowRowState extends State<_ShowRow> {
  String _formatMovieRuntime(int minutes) {
    if (minutes <= 0) {
      return '';
    }

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours > 0 && remainingMinutes > 0) {
      return '${hours}h ${remainingMinutes}m';
    }

    if (hours > 0) {
      return '${hours}h';
    }

    return '${minutes}m';
  }

  String? _movieReleaseYear(Show show) {
    final match = RegExp(r'(?:19|20)\d{2}').firstMatch(show.yearText);

    return match?.group(0);
  }

  String? _firstMovieGenre(Show show) {
    if (show.genre.isEmpty || show.genre == 'N/A') {
      return null;
    }

    final genres = show.genre
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty && item != 'N/A')
        .toList(growable: false);

    if (genres.isEmpty) {
      return null;
    }

    return genres.first;
  }

  List<_MovieMetaItem> _movieMetaItems(Show show) {
    final items = <_MovieMetaItem>[];

    final year = _movieReleaseYear(show);

    if (year != null && year.isNotEmpty) {
      items.add(
        _MovieMetaItem(icon: Icons.calendar_month_rounded, label: year),
      );
    }

    final runtime = _formatMovieRuntime(show.runtimeMinutes);

    if (runtime.isNotEmpty) {
      items.add(_MovieMetaItem(icon: Icons.schedule_rounded, label: runtime));
    }

    if (show.rating > 0) {
      items.add(
        _MovieMetaItem(
          icon: Icons.star_rounded,
          label: 'IMDb ${show.rating.toStringAsFixed(1)}',
        ),
      );
    }

    if (items.length < 3) {
      final genre = _firstMovieGenre(show);

      if (genre != null && genre.isNotEmpty) {
        items.add(
          _MovieMetaItem(icon: Icons.local_movies_rounded, label: genre),
        );
      }
    }

    if (items.isEmpty) {
      items.add(
        const _MovieMetaItem(
          icon: Icons.movie_creation_outlined,
          label: 'Movie',
        ),
      );
    }

    return items.take(3).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final show = widget.show;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final typeBackground = show.isSeries
        ? scheme.primaryContainer
        : scheme.tertiaryContainer;
    final typeForeground = show.isSeries
        ? scheme.onPrimaryContainer
        : scheme.onTertiaryContainer;

    final statusColor = StatusStyle.color(show.status, theme.brightness);
    final statusBg = StatusStyle.pillBackground(
      show.status,
      scheme,
      theme.brightness,
    );

    final knownCount = show.currentSeasonEpisodeCount;

    // Use real season metadata whenever Watcher already knows it.
    // Never fall back to an artificial 10-episode denominator.
    int displayLimit = knownCount;

    if (show.currentSeasonLastAiredEpisode > displayLimit) {
      displayLimit = show.currentSeasonLastAiredEpisode;
    }

    if (show.currentEpisode > displayLimit) {
      displayLimit = show.currentEpisode;
    }

    final double? progress = displayLimit > 0
        ? (show.currentEpisode / displayLimit).clamp(0.0, 1.0).toDouble()
        : null;

    final epText = displayLimit > 0
        ? 'S${show.currentSeason} • EP${show.currentEpisode} / $displayLimit'
        : 'S${show.currentSeason} • EP${show.currentEpisode}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onLongPress: widget.onDelete,
        child: GlassContainer(
          borderRadius: AppShapes.featureTile,
          padding: const EdgeInsets.all(10),
          onTap: widget.onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 115),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Align(
                    alignment: Alignment.topCenter,
                    child: Hero(
                      tag: 'poster-${show.id}',
                      child: PosterImage(
                        url: show.posterUrl,
                        width: 80,
                        height: 115,
                        radius: AppShapes.md,
                        onLoadFailed: () => unawaited(
                          context.read<ShowProvider>().repairPosterIfMissing(
                            show.id,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              show.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                height: 1.2,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: typeBackground,
                                    borderRadius: BorderRadius.circular(
                                      AppShapes.pill,
                                    ),
                                  ),
                                  child: Text(
                                    show.type,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: typeForeground,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 6),

                                PopupMenuButton<String>(
                                  initialValue: show.status,
                                  tooltip: 'Change Status',
                                  offset: const Offset(0, 32),
                                  onSelected: (newStatus) {
                                    context.read<ShowProvider>().setStatus(
                                      show.id,
                                      newStatus,
                                    );
                                  },
                                  itemBuilder: (context) =>
                                      StatusStyle.statuses.map((status) {
                                        final isCurrent = show.status == status;

                                        final color = StatusStyle.color(
                                          status,
                                          theme.brightness,
                                        );

                                        return PopupMenuItem<String>(
                                          value: status,
                                          height: 40,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isCurrent
                                                  ? Color.alphaBlend(
                                                      color.withValues(
                                                        alpha: 0.22,
                                                      ),
                                                      scheme
                                                          .surfaceContainerLowest,
                                                    )
                                                  : scheme
                                                        .surfaceContainerLowest,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppShapes.pill,
                                                  ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Icon(
                                                  StatusStyle.icon(status),
                                                  size: 13,
                                                  color: color,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  status,
                                                  style: theme
                                                      .textTheme
                                                      .labelMedium
                                                      ?.copyWith(
                                                        fontWeight: isCurrent
                                                            ? FontWeight.w700
                                                            : FontWeight.w500,
                                                        color: color,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(
                                        AppShapes.pill,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          StatusStyle.icon(show.status),
                                          size: 11,
                                          color: statusColor,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          show.status,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: statusColor,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Icon(
                                          Icons.arrow_drop_down_rounded,
                                          size: 14,
                                          color: statusColor,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        if (show.isSeries)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              ExpressiveLinearProgress(
                                value: progress ?? 0.0,
                                color: Theme.of(context).colorScheme.primary,
                                height: 8,
                              ),

                              const SizedBox(height: 3),

                              AnimatedSwitcher(
                                duration: ExpressiveMotion.duration(
                                  context,
                                  AppMotion.fast,
                                ),
                                transitionBuilder: (child, anim) {
                                  return FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.25),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  epText,
                                  key: ValueKey<String>(epText),
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ],
                          )
                        else
                          _MovieMetaCapsules(items: _movieMetaItems(show)),
                      ],
                    ),
                  ),

                  if (show.isSeries) ...<Widget>[
                    const SizedBox(width: 4),

                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            RoundStepButton(
                              isAdd: false,
                              size: 36,
                              onPressed:
                                  show.currentSeason == 1 &&
                                      show.currentEpisode == 0
                                  ? null
                                  : widget.onDecrement,
                            ),

                            const SizedBox(width: 6),

                            RoundStepButton(
                              isAdd: true,
                              size: 36,
                              onPressed: widget.onIncrement,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MOVIE META SINGE
// ============================================================

class _MovieMetaItem {
  final IconData icon;
  final String label;

  const _MovieMetaItem({required this.icon, required this.label});
}

class _MovieMetaCapsules extends StatelessWidget {
  final List<_MovieMetaItem> items;

  const _MovieMetaCapsules({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppShapes.pill),
        child: Container(
          constraints: const BoxConstraints(maxWidth: double.infinity),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppShapes.pill),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int index = 0; index < items.length; index++) ...<Widget>[
                  Icon(
                    items[index].icon,
                    size: 11.5,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    items[index].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.08,
                    ),
                  ),
                  if (index != items.length - 1) ...<Widget>[
                    const SizedBox(width: 7),
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        color: colors.onSurfaceVariant.withValues(alpha: 0.38),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY
// ============================================================

class _EmptyState extends StatelessWidget {
  final String category;

  const _EmptyState({required this.category});

  IconData _iconForCategory() {
    if (category == 'All') {
      return Icons.movie_filter_rounded;
    }

    return StatusStyle.icon(category);
  }

  String _titleForCategory() {
    switch (category) {
      case 'Watching':
        return 'Nothing Watching Now';
      case 'Completed':
        return 'No Completed Titles';
      case 'Plan to Watch':
        return 'No Plans Yet';
      case 'On Hold':
        return 'Nothing On Hold';
      case 'Dropped':
        return 'No Dropped Titles';
      case 'All':
      default:
        return 'Your Watchlist is Empty';
    }
  }

  String _subtitleForCategory() {
    switch (category) {
      case 'Watching':
        return 'Titles you start watching will appear here.';
      case 'Completed':
        return 'Finished movies and series will be collected here.';
      case 'Plan to Watch':
        return 'Save movies or series for later and they will show up here.';
      case 'On Hold':
        return 'Paused titles will stay here until you continue them.';
      case 'Dropped':
        return 'Titles you stop watching will be kept here.';
      case 'All':
      default:
        return 'Search above or tap the plus icon to add your favorite movies and series.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = category == 'All'
        ? colors.primary
        : StatusStyle.color(category, theme.brightness);

    return ExpressiveEmptyState(
      icon: _iconForCategory(),
      title: _titleForCategory(),
      message: _subtitleForCategory(),
      color: accent,
    );
  }
}

// ============================================================
// LIBRARY LOAD ERROR BANNER
// ============================================================

class _LibraryLoadErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onStartFresh;

  const _LibraryLoadErrorBanner({
    required this.message,
    required this.onStartFresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppShapes.banner),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    color: colors.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onErrorContainer,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onStartFresh,
                  child: Text(
                    'Start fresh',
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
