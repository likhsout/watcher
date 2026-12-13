import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:provider/provider.dart';

import '../models/show.dart';
import '../providers/show_provider.dart';
import '../services/omdb_service.dart';
import '../services/tmdb_service.dart';
import '../utils/status_style.dart';
import '../widgets/app_backdrop.dart';
import '../widgets/expressive_motion.dart';
import '../widgets/expressive_shapes.dart';
import '../widgets/glass_container.dart';
import '../widgets/poster_image.dart';
import 'discover_detail_screen.dart';
import 'show_detail_screen.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_motion.dart';
import '../theme/app_colors.dart';
import '../widgets/expressive_empty_state.dart';

// ============================================================
// DISCOVER MAIN FILTER
// ============================================================

enum DiscoverFilter { trending, nowPlaying, upcoming }

// ============================================================
// DISCOVER SCREEN
// ============================================================

class DiscoverScreen extends StatefulWidget {
  final VoidCallback? onOverflowNext;
  final VoidCallback? onOverflowPrev;

  const DiscoverScreen({super.key, this.onOverflowNext, this.onOverflowPrev});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with AutomaticKeepAliveClientMixin<DiscoverScreen> {
  static const List<DiscoverFilter> _filters = DiscoverFilter.values;

  late final PageController _pageController;

  Timer? _selectionLoadTimer;

  int _selectedIndex = 0;

  TmdbMediaType _selectedMedia = TmdbMediaType.movie;

  // ==========================================================
  // LOCAL SCREEN CACHE
  // ==========================================================

  final Map<String, List<TmdbDiscoverItem>> _data =
      <String, List<TmdbDiscoverItem>>{};

  final Map<String, bool> _loading = <String, bool>{};

  final Map<String, bool> _loadingMore = <String, bool>{};

  final Map<String, bool> _hasMore = <String, bool>{};

  final Map<String, int> _nextPage = <String, int>{};

  final Map<String, String?> _errors = <String, String?>{};

  final Set<String> _screenInFlight = <String>{};

  final Map<String, bool> _addingMap = <String, bool>{};

  DateTime _lastOverflowTrigger = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  bool get wantKeepAlive => true;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _pageController = PageController(initialPage: _selectedIndex);

    // Use already-prefetched app-level cache immediately.
    _seedFromServiceCache();

    // Shared in-flight protection prevents duplicate work.
    // Delay the first network check slightly so the initial
    // screen animation does not compete with TMDB work.
    _scheduleLoadCurrentSelection(delay: const Duration(milliseconds: 260));
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _selectionLoadTimer?.cancel();

    _pageController.dispose();

    super.dispose();
  }

  // ==========================================================
  // CACHE KEY
  // ==========================================================

  String _combinationKey(DiscoverFilter filter, TmdbMediaType media) {
    return '${filter.name}_${media.name}';
  }

  String _itemKey(TmdbDiscoverItem item) {
    return '${item.mediaType}_${item.id}';
  }

  String _addingKey(TmdbDiscoverItem item) {
    return '${item.mediaType}_${item.id}';
  }

  // ==========================================================
  // SERVICE SECTION
  // ==========================================================

  TmdbDiscoverSection _serviceSection(DiscoverFilter filter) {
    switch (filter) {
      case DiscoverFilter.trending:
        return TmdbDiscoverSection.trending;

      case DiscoverFilter.nowPlaying:
        return TmdbDiscoverSection.newReleases;

      case DiscoverFilter.upcoming:
        return TmdbDiscoverSection.upcoming;
    }
  }

  // ==========================================================
  // SEED ALL 6 PREFETCH COMBINATIONS
  // ==========================================================

  void _seedFromServiceCache() {
    for (final filter in _filters) {
      for (final media in TmdbMediaType.values) {
        final cached = TmdbService.getCachedDiscoverPage(
          section: _serviceSection(filter),
          mediaType: media,
          page: 1,
        );

        if (cached == null || cached.items.isEmpty) {
          continue;
        }

        final key = _combinationKey(filter, media);

        _data[key] = cached.items;

        _nextPage[key] = 2;

        _hasMore[key] = cached.hasMore;
      }
    }
  }

  // ==========================================================
  // SCHEDULE CURRENT SELECTION LOAD
  // ==========================================================
  //
  // Category swipe should feel immediate. Network/cache work is
  // scheduled after the visual state changes, so it does not
  // fight the PageView animation.
  //
  // ==========================================================

  void _scheduleLoadCurrentSelection({
    Duration delay = const Duration(milliseconds: 90),
    bool forceRefresh = false,
  }) {
    _selectionLoadTimer?.cancel();

    _selectionLoadTimer = Timer(delay, () {
      if (!mounted) {
        return;
      }

      unawaited(_loadCurrentSelection(forceRefresh: forceRefresh));
    });
  }

  // ==========================================================
  // CURRENT SELECTION
  // ==========================================================

  Future<void> _loadCurrentSelection({bool forceRefresh = false}) {
    return _loadCombination(
      _filters[_selectedIndex],
      _selectedMedia,
      forceRefresh: forceRefresh,
    );
  }

  // ==========================================================
  // LOAD PAGE 1
  // ==========================================================

  Future<void> _loadCombination(
    DiscoverFilter filter,
    TmdbMediaType media, {
    bool forceRefresh = false,
  }) async {
    final key = _combinationKey(filter, media);

    final existingItems = _data[key] ?? const <TmdbDiscoverItem>[];

    if (!forceRefresh && existingItems.isNotEmpty) {
      return;
    }

    if (_screenInFlight.contains(key)) {
      return;
    }

    // ========================================================
    // SHARED PREFETCH CACHE
    // ========================================================

    if (!forceRefresh) {
      final cached = TmdbService.getCachedDiscoverPage(
        section: _serviceSection(filter),
        mediaType: media,
        page: 1,
      );

      if (cached != null && cached.items.isNotEmpty) {
        if (!mounted) {
          _data[key] = cached.items;

          _nextPage[key] = 2;

          _hasMore[key] = cached.hasMore;

          return;
        }

        setState(() {
          _data[key] = cached.items;

          _nextPage[key] = 2;

          _hasMore[key] = cached.hasMore;

          _errors[key] = null;

          _loading[key] = false;
        });

        return;
      }
    }

    _screenInFlight.add(key);

    if (existingItems.isEmpty && mounted) {
      setState(() {
        _loading[key] = true;

        _errors[key] = null;
      });
    }

    try {
      final result = await TmdbService.fetchDiscoverPage(
        section: _serviceSection(filter),
        mediaType: media,
        page: 1,
        forceRefresh: forceRefresh,
      );

      if (!mounted) {
        return;
      }

      final sorted = _sortItems(filter, result.items);

      setState(() {
        if (sorted.isNotEmpty) {
          _data[key] = sorted;
        } else if (existingItems.isEmpty) {
          _data[key] = const <TmdbDiscoverItem>[];
        }

        _nextPage[key] = 2;

        _hasMore[key] = result.hasMore;

        _errors[key] = null;

        _loading[key] = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errors[key] =
            'Could not load content. Check your internet connection and try again.';

        _loading[key] = false;
      });
    } finally {
      _screenInFlight.remove(key);

      if (mounted && _loading[key] == true) {
        setState(() {
          _loading[key] = false;
        });
      }
    }
  }

  // ==========================================================
  // PAGINATION
  // ==========================================================
  //
  // TMDB service diversifies later pages by alternating
  // industry/language and genre lanes. The screen itself keeps
  // the same lightweight one-page-at-a-time loading behavior.
  //

  Future<void> _loadMore(DiscoverFilter filter, TmdbMediaType media) async {
    final key = _combinationKey(filter, media);

    final currentItems = _data[key] ?? const <TmdbDiscoverItem>[];

    if (currentItems.isEmpty) {
      return;
    }

    if (_screenInFlight.contains(key)) {
      return;
    }

    if (_loadingMore[key] == true) {
      return;
    }

    if (_hasMore[key] == false) {
      return;
    }

    final page = _nextPage[key] ?? 2;

    _screenInFlight.add(key);

    if (mounted) {
      setState(() {
        _loadingMore[key] = true;
      });
    }

    try {
      final result = await TmdbService.fetchDiscoverPage(
        section: _serviceSection(filter),
        mediaType: media,
        page: page,
      );

      if (!mounted) {
        return;
      }

      final merged = <String, TmdbDiscoverItem>{};

      for (final item in currentItems) {
        merged[_itemKey(item)] = item;
      }

      for (final item in result.items) {
        merged[_itemKey(item)] = item;
      }

      final sorted = _sortItems(filter, merged.values.toList());

      setState(() {
        _data[key] = sorted;

        _nextPage[key] = page + 1;

        _hasMore[key] = result.hasMore;

        _loadingMore[key] = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load more content.')),
        );
      }
    } finally {
      _screenInFlight.remove(key);

      if (mounted && _loadingMore[key] == true) {
        setState(() {
          _loadingMore[key] = false;
        });
      }
    }
  }

  // ==========================================================
  // SORT
  // ==========================================================

  List<TmdbDiscoverItem> _sortItems(
    DiscoverFilter filter,
    List<TmdbDiscoverItem> items,
  ) {
    final result = List<TmdbDiscoverItem>.from(items);

    switch (filter) {
      case DiscoverFilter.trending:
        return result;

      case DiscoverFilter.nowPlaying:
        result.sort((a, b) => b.releaseDate.compareTo(a.releaseDate));

        return result;

      case DiscoverFilter.upcoming:
        result.sort((a, b) => a.releaseDate.compareTo(b.releaseDate));

        return result;
    }
  }

  // ==========================================================
  // REFRESH
  // ==========================================================

  Future<void> _refreshFilter(DiscoverFilter filter) async {
    await _loadCombination(filter, _selectedMedia, forceRefresh: true);
  }

  // ==========================================================
  // MAIN CATEGORY SELECT
  // ==========================================================

  void _onCategorySelected(int index) {
    if (index < 0 || index >= _filters.length) {
      return;
    }

    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }

    _scheduleLoadCurrentSelection(delay: const Duration(milliseconds: 140));

    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: AppMotion.medium,
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ==========================================================
  // PAGE CHANGED
  // ==========================================================

  void _onPageChanged(int index) {
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }

    _scheduleLoadCurrentSelection(delay: const Duration(milliseconds: 110));
  }

  // ==========================================================
  // MEDIA SELECT
  // ==========================================================

  void _onMediaSelected(TmdbMediaType media) {
    if (_selectedMedia == media) {
      return;
    }

    setState(() {
      _selectedMedia = media;
    });

    _scheduleLoadCurrentSelection(delay: const Duration(milliseconds: 120));
  }

  // ==========================================================
  // MAIN OVERFLOW DEBOUNCE
  // ==========================================================

  bool _canTriggerOverflow() {
    final now = DateTime.now();

    if (now.difference(_lastOverflowTrigger).inMilliseconds < 600) {
      return false;
    }

    _lastOverflowTrigger = now;

    return true;
  }

  // ==========================================================
  // MAIN CATEGORY LABEL
  // ==========================================================

  String _filterLabel(DiscoverFilter filter) {
    switch (filter) {
      case DiscoverFilter.trending:
        return 'Trending';

      case DiscoverFilter.nowPlaying:
        return 'New Releases';

      case DiscoverFilter.upcoming:
        return 'Upcoming';
    }
  }

  // ==========================================================
  // MAIN CATEGORY ICON
  // ==========================================================

  IconData _filterIcon(DiscoverFilter filter) {
    switch (filter) {
      case DiscoverFilter.trending:
        return Icons.local_fire_department_rounded;

      case DiscoverFilter.nowPlaying:
        return Icons.new_releases_rounded;

      case DiscoverFilter.upcoming:
        return Icons.event_available_rounded;
    }
  }

  // ==========================================================
  // MAIN CATEGORY COLOR
  // ==========================================================

  Color _filterColor(
    DiscoverFilter filter,
    Brightness brightness,
    ColorScheme scheme,
  ) {
    switch (filter) {
      case DiscoverFilter.trending:
        return AppColors.discoverTrending(brightness);

      case DiscoverFilter.nowPlaying:
        return scheme.primary;

      case DiscoverFilter.upcoming:
        return scheme.tertiary;
    }
  }

  // ==========================================================
  // RESPONSIVE MAIN CATEGORY WIDTHS
  // ==========================================================

  double _measureCategoryButtonWidth(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: AppTextSize.caption,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: Directionality.of(context),
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();

    return painter.width + 37;
  }

  List<double> _responsiveCategoryWidths(
    BuildContext context,
    double totalWidth,
  ) {
    const gap = 6.0;

    final usableWidth = (totalWidth - (gap * (_filters.length - 1)))
        .clamp(0.0, double.infinity)
        .toDouble();

    const minimumWidths = <double>[72, 100, 78];

    final desiredWidths = <double>[
      _measureCategoryButtonWidth(
        context,
        _filterLabel(DiscoverFilter.trending),
      ),
      _measureCategoryButtonWidth(
        context,
        _filterLabel(DiscoverFilter.nowPlaying),
      ),
      _measureCategoryButtonWidth(
        context,
        _filterLabel(DiscoverFilter.upcoming),
      ),
    ];

    final widths = List<double>.generate(
      desiredWidths.length,
      (index) => desiredWidths[index] < minimumWidths[index]
          ? minimumWidths[index]
          : desiredWidths[index],
    );

    double total = widths.fold(0.0, (sum, width) => sum + width);

    if (total < usableWidth) {
      final extra = (usableWidth - total) / widths.length;

      for (int i = 0; i < widths.length; i++) {
        widths[i] += extra;
      }

      return widths;
    }

    double overflow = total - usableWidth;

    final sideIndexes = <int>[0, 2];

    for (final index in sideIndexes) {
      if (overflow <= 0) {
        break;
      }

      final availableShrink = (widths[index] - minimumWidths[index])
          .clamp(0.0, double.infinity)
          .toDouble();

      final shrink = overflow < availableShrink ? overflow : availableShrink;

      widths[index] -= shrink;

      overflow -= shrink;
    }

    for (int i = 0; i < widths.length && overflow > 0; i++) {
      final availableShrink = (widths[i] - minimumWidths[i])
          .clamp(0.0, double.infinity)
          .toDouble();

      final shrink = overflow < availableShrink ? overflow : availableShrink;

      widths[i] -= shrink;

      overflow -= shrink;
    }

    if (overflow > 0) {
      final minimumTotal = minimumWidths.fold(0.0, (sum, width) => sum + width);

      if (minimumTotal > 0 && usableWidth > 0) {
        final scale = usableWidth / minimumTotal;

        for (int i = 0; i < widths.length; i++) {
          widths[i] = minimumWidths[i] * scale;
        }
      }
    }

    return widths;
  }

  // ==========================================================
  // MEDIA COLOR
  // ==========================================================

  Color _mediaColor(TmdbMediaType media, Brightness brightness) {
    return media == TmdbMediaType.movie
        ? AppColors.mediaMovie(brightness)
        : AppColors.mediaSeries(brightness);
  }

  // ==========================================================
  // MEDIA ICON
  // ==========================================================

  IconData _mediaIcon(TmdbMediaType media) {
    return media == TmdbMediaType.movie
        ? Icons.movie_rounded
        : Icons.tv_rounded;
  }

  // ==========================================================
  // MEDIA LABEL
  // ==========================================================

  String _mediaLabel(TmdbMediaType media) {
    return media == TmdbMediaType.movie ? 'Movies' : 'Series';
  }

  // ==========================================================
  // DATE FORMAT
  // ==========================================================

  String _formatDate(String rawDate) {
    if (rawDate.isEmpty) {
      return 'N/A';
    }

    try {
      final parsedDate = DateTime.parse(rawDate);

      final day = parsedDate.day.toString().padLeft(2, '0');

      const months = <String>[
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      final month = months[parsedDate.month - 1];

      return '$day $month ${parsedDate.year}';
    } catch (_) {
      return rawDate;
    }
  }

  // ==========================================================
  // PHASE 2
  // OPEN DISCOVER / EXISTING LIBRARY ITEM
  // ==========================================================

  void _openDiscoverItem(TmdbDiscoverItem item) {
    final provider = context.read<ShowProvider>();

    final existing = provider.findLibraryMatchForTmdb(
      tmdbId: item.id,
      mediaType: item.mediaType,
      title: item.title,
      yearText: item.year,
    );

    if (existing != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShowDetailScreen(showId: existing.id),
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DiscoverDetailScreen(item: item)),
    );
  }

  // ==========================================================
  // ADD TO LIBRARY
  // ==========================================================

  Future<void> _addDiscoverItem(TmdbDiscoverItem item) async {
    final addingKey = _addingKey(item);

    if (_addingMap[addingKey] == true) {
      return;
    }

    final provider = context.read<ShowProvider>();

    // ========================================================
    // PHASE 2
    // CHECK BEFORE NETWORK REQUEST
    // ========================================================

    final alreadyExisting = provider.findLibraryMatchForTmdb(
      tmdbId: item.id,
      mediaType: item.mediaType,
      title: item.title,
      yearText: item.year,
    );

    if (alreadyExisting != null) {
      return;
    }

    setState(() {
      _addingMap[addingKey] = true;
    });

    try {
      final imdbId = await TmdbService.getImdbId(item.id, item.mediaType);

      Show show;

      if (imdbId != null && imdbId.isNotEmpty) {
        try {
          show = await OmdbService.getDetails(imdbId);

          if (show.isSeries) {
            try {
              final season = await OmdbService.getSeason(show.id, 1);

              if (season.episodeCount > 0) {
                show = show.copyWith(
                  seasonEpisodeCounts: <int, int>{1: season.episodeCount},

                  // OMDb season listing is only a fallback.
                  seasonEpisodeCountFinalized: const <int, bool>{1: false},

                  updatedAt: show.updatedAt,
                );
              }
            } catch (_) {
              // TMDB metadata can update it later.
            }
          }
        } catch (_) {
          show = _createFallbackShow(item, 'tmdb_${item.mediaType}_${item.id}');
        }
      } else {
        show = _createFallbackShow(item, 'tmdb_${item.mediaType}_${item.id}');
      }

      if (!mounted) {
        return;
      }

      // ======================================================
      // CHECK AGAIN AFTER NETWORK REQUEST
      // ======================================================

      final latestProvider = context.read<ShowProvider>();

      final existing = latestProvider.findLibraryMatch(
        exactId: show.id,
        tmdbId: item.id,
        tmdbMediaType: item.mediaType,
        title: show.title,
        type: show.type,
        yearText: show.yearText,
      );

      if (existing != null) {
        return;
      }

      final added = await latestProvider.addShow(show);

      if (!mounted) {
        return;
      }

      if (added) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.title} added to Plan to Watch.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This title is already in your watchlist.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not add this title. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _addingMap[addingKey] = false;
        });
      }
    }
  }

  // ==========================================================
  // FALLBACK SHOW
  // ==========================================================

  Show _createFallbackShow(TmdbDiscoverItem item, String id) {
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
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // ==========================================================
  // ERROR / EMPTY STATE
  // ==========================================================

  Widget _buildStateView({
    required DiscoverFilter filter,
    required ThemeData theme,
    required String title,
    required String message,
    required IconData icon,
  }) {
    return RefreshIndicator(
      onRefresh: () => _refreshFilter(filter),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          70,
          20,
          MediaQuery.paddingOf(context).bottom + 120,
        ),
        children: <Widget>[
          GlassContainer(
            borderRadius: AppShapes.card,
            padding: const EdgeInsets.all(22),
            child: ExpressiveEmptyState(
              icon: icon,
              title: title,
              message: message,
              padding: EdgeInsets.zero,
              actionLabel: 'Try Again',
              actionIcon: Icons.refresh_rounded,
              onAction: () {
                _loadCombination(filter, _selectedMedia, forceRefresh: true);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DISCOVER SEARCH
  // ==========================================================

  Future<void> _openDiscoverSearch() async {
    final result = await showSearch<TmdbDiscoverItem?>(
      context: context,
      delegate: _DiscoverScreenSearchDelegate(),
    );

    if (!mounted || result == null) {
      return;
    }

    _openDiscoverItem(result);
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final theme = Theme.of(context);

    // Only rebuild Discover library indicators when the
    // saved library/status data changes. Do not rebuild the
    // full screen for unrelated provider state such as Home
    // category/search changes.
    context.select<ShowProvider, String>(
      (provider) => provider.allShows
          .map(
            (show) =>
                '${show.id}:${show.status}:${show.updatedAt.millisecondsSinceEpoch}',
          )
          .join('|'),
    );

    final provider = context.read<ShowProvider>();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ==================================================
          // TITLE
          // ==================================================
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 10, 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Discover',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Search Discover',
                  onPressed: _openDiscoverSearch,
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
          ),

          // ==================================================
          // MAIN CATEGORIES
          // ==================================================
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 6.0;

                final widths = _responsiveCategoryWidths(
                  context,
                  constraints.maxWidth,
                );

                return Row(
                  children: List.generate(_filters.length, (index) {
                    final filter = _filters[index];

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          width: widths[index],
                          child: _MainCategoryButton(
                            label: _filterLabel(filter),
                            icon: _filterIcon(filter),
                            selected: _selectedIndex == index,
                            color: _filterColor(
                              filter,
                              theme.brightness,
                              theme.colorScheme,
                            ),
                            onTap: () {
                              _onCategorySelected(index);
                            },
                          ),
                        ),
                        if (index < _filters.length - 1)
                          const SizedBox(width: gap),
                      ],
                    );
                  }),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // ==================================================
          // MOVIES / SERIES
          // ==================================================
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: TmdbMediaType.values.map((media) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _MediaFilterButton(
                      label: _mediaLabel(media),
                      icon: _mediaIcon(media),
                      selected: _selectedMedia == media,
                      color: _mediaColor(media, theme.brightness),
                      onTap: () {
                        _onMediaSelected(media);
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 10),

          // ==================================================
          // MAIN CONTENT
          // ==================================================
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is OverscrollNotification &&
                    notification.metrics.axis == Axis.horizontal) {
                  if (notification.overscroll > 12 &&
                      _selectedIndex == _filters.length - 1 &&
                      _canTriggerOverflow()) {
                    widget.onOverflowNext?.call();
                  } else if (notification.overscroll < -12 &&
                      _selectedIndex == 0 &&
                      _canTriggerOverflow()) {
                    widget.onOverflowPrev?.call();
                  }
                }

                return false;
              },
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                allowImplicitScrolling: false,
                onPageChanged: _onPageChanged,
                itemCount: _filters.length,
                itemBuilder: (context, catIndex) {
                  final filter = _filters[catIndex];

                  final media = _selectedMedia;

                  final key = _combinationKey(filter, media);

                  final items = _data[key] ?? const <TmdbDiscoverItem>[];

                  final isLoading = _loading[key] == true;

                  final isLoadingMore = _loadingMore[key] == true;

                  final error = _errors[key];

                  // ==========================================
                  // INITIAL LOADING
                  // ==========================================

                  if (isLoading && items.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // ==========================================
                  // ERROR
                  // ==========================================

                  if (error != null && items.isEmpty) {
                    return _buildStateView(
                      filter: filter,
                      theme: theme,
                      title: 'Couldn\'t load content',
                      message: error,
                      icon: Icons.wifi_off_rounded,
                    );
                  }

                  // ==========================================
                  // EMPTY
                  // ==========================================

                  if (items.isEmpty) {
                    return _buildStateView(
                      filter: filter,
                      theme: theme,
                      title: 'No content found',
                      message:
                          'There are no titles available for this section right now.',
                      icon: Icons.movie_filter_outlined,
                    );
                  }

                  // ==========================================
                  // LIST
                  // ==========================================

                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.axis == Axis.vertical &&
                          notification.metrics.extentAfter < 650) {
                        _loadMore(filter, media);
                      }

                      return false;
                    },
                    child: RefreshIndicator(
                      onRefresh: () => _refreshFilter(filter),
                      child: ListView.builder(
                        scrollCacheExtent: const ScrollCacheExtent.pixels(350),
                        key: PageStorageKey<String>(
                          'discover_${filter.name}_${media.name}',
                        ),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),

                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 115,
                        ),

                        itemCount: items.length + (isLoadingMore ? 1 : 0),

                        itemBuilder: (context, index) {
                          if (index >= items.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }

                          final item = items[index];

                          final addingKey = _addingKey(item);

                          final isAdding = _addingMap[addingKey] == true;

                          // ==================================
                          // PHASE 2
                          // SAFE TMDB LIBRARY MATCH
                          // ==================================

                          final existing = provider.findLibraryMatchForTmdb(
                            tmdbId: item.id,
                            mediaType: item.mediaType,
                            title: item.title,
                            yearText: item.year,
                          );

                          final alreadyAdded = existing != null;

                          final formattedDate = _formatDate(item.releaseDate);

                          final isSeries = item.mediaType == 'tv';
                          final isDark = theme.brightness == Brightness.dark;
                          final badgeColor = isSeries
                              ? theme.colorScheme.primary
                              : theme.colorScheme.tertiary;
                          final badgeBg = isSeries
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.tertiaryContainer;
                          final badgeFg = isSeries
                              ? theme.colorScheme.onPrimaryContainer
                              : theme.colorScheme.onTertiaryContainer;

                          final libraryColor = existing != null
                              ? StatusStyle.color(
                                  existing.status,
                                  theme.brightness,
                                )
                              : theme.colorScheme.primary;

                          return RepaintBoundary(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassContainer(
                                borderRadius: AppShapes.card,
                                padding: const EdgeInsets.all(10),

                                // ============================
                                // ALREADY SAVED -> LIBRARY DETAILS
                                // NEW -> DISCOVER DETAILS
                                // ============================
                                onTap: () => _openDiscoverItem(item),

                                child: Row(
                                  children: <Widget>[
                                    // ========================
                                    // POSTER
                                    // ========================
                                    PosterImage(
                                      url: item.posterUrl ?? '',
                                      width: 80,
                                      height: 118,
                                      radius: AppShapes.md,
                                    ),

                                    const SizedBox(width: 12),

                                    // ========================
                                    // INFO
                                    // ========================
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            item.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: AppTextSize.body,
                                              fontWeight: FontWeight.w700,
                                              height: 1.2,
                                            ),
                                          ),

                                          const SizedBox(height: 5),

                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: <Widget>[
                                              // =================
                                              // MOVIE / SERIES
                                              // =================
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: badgeBg,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppShapes.pill,
                                                      ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: <Widget>[
                                                    Icon(
                                                      isSeries
                                                          ? Icons.tv_rounded
                                                          : Icons.movie_rounded,
                                                      size: 12,
                                                      color: badgeFg,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      isSeries
                                                          ? 'Series'
                                                          : 'Movie',
                                                      style: TextStyle(
                                                        fontSize:
                                                            AppTextSize.micro,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: badgeFg,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              if (isSeries)
                                                _SeriesSeasonBadge(
                                                  tmdbId: item.id,
                                                  color: badgeColor,
                                                ),

                                              if (item.voteAverage >
                                                  0) ...<Widget>[
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: <Widget>[
                                                    Icon(
                                                      Icons.star_rounded,
                                                      size: 14,
                                                      color: isDark
                                                          ? const Color(
                                                              0xFFFBBF24,
                                                            )
                                                          : const Color(
                                                              0xFFD97706,
                                                            ),
                                                    ),
                                                    const SizedBox(width: 2),
                                                    Text(
                                                      item.voteAverage
                                                          .toStringAsFixed(1),
                                                      style: const TextStyle(
                                                        fontSize:
                                                            AppTextSize.small,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontFeatures: <FontFeature>[
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),

                                          const SizedBox(height: 6),

                                          Text(
                                            item.overview.trim().isEmpty
                                                ? 'No overview available.'
                                                : item.overview,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: AppTextSize.caption,
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),

                                          const SizedBox(height: 6),

                                          Row(
                                            children: <Widget>[
                                              Icon(
                                                Icons.calendar_today_rounded,
                                                size: 12,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  formattedDate,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize:
                                                        AppTextSize.caption,
                                                    fontWeight: FontWeight.w600,
                                                    fontFeatures:
                                                        const <FontFeature>[
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                    color: theme
                                                        .colorScheme
                                                        .primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 6),

                                    // ========================
                                    // ADD / CHECK BUTTON
                                    // ========================
                                    IconButton(
                                      tooltip: existing != null
                                          ? 'In library • ${existing.status}'
                                          : 'Add to watchlist',
                                      onPressed: isAdding || alreadyAdded
                                          ? null
                                          : () {
                                              _addDiscoverItem(item);
                                            },
                                      icon: isAdding
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Icon(
                                              alreadyAdded
                                                  ? Icons.check_circle_rounded
                                                  : Icons.add_circle_rounded,
                                              color: libraryColor,
                                              size: 28,
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SERIES SEASON BADGE
// ============================================================

class _SeriesSeasonBadge extends StatefulWidget {
  final String tmdbId;
  final Color color;

  const _SeriesSeasonBadge({required this.tmdbId, required this.color});

  @override
  State<_SeriesSeasonBadge> createState() => _SeriesSeasonBadgeState();
}

class _SeriesSeasonBadgeState extends State<_SeriesSeasonBadge> {
  TmdbSeriesInfo? _info;

  @override
  void initState() {
    super.initState();

    _info = TmdbService.getCachedSeriesSeasonInfo(widget.tmdbId);

    if (_info == null) {
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant _SeriesSeasonBadge oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.tmdbId == widget.tmdbId) {
      return;
    }

    _info = TmdbService.getCachedSeriesSeasonInfo(widget.tmdbId);

    if (_info == null) {
      _load();
    }
  }

  Future<void> _load() async {
    final info = await TmdbService.fetchSeriesSeasonInfo(widget.tmdbId);

    if (!mounted || info == null) {
      return;
    }

    setState(() {
      _info = info;
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;

    if (info == null) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Color.alphaBlend(
      widget.color.withValues(alpha: isDark ? 0.22 : 0.14),
      scheme.surfaceContainerHighest,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppShapes.pill),
      ),
      child: Text(
        info.label,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: AppTextSize.micro,
          fontWeight: FontWeight.w700,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          color: widget.color,
        ),
      ),
    );
  }
}

// ============================================================
// MAIN CATEGORY BUTTON
// ============================================================

class _MainCategoryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _MainCategoryButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = Color.alphaBlend(
      color.withValues(alpha: isDark ? 0.14 : 0.12),
      isDark ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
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
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: ShapeDecoration(
              color: selected ? activeBg : scheme.surfaceContainerLowest,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : AppDepth.hairlineSide(Theme.of(context).brightness),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      icon,
                      size: 15,
                      color: selected ? color : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: AppTextSize.caption,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: selected ? color : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MOVIES / SERIES BUTTON
// ============================================================

class _MediaFilterButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _MediaFilterButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = Color.alphaBlend(
      color.withValues(alpha: isDark ? 0.14 : 0.12),
      isDark ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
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
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: ShapeDecoration(
              color: selected ? activeBg : scheme.surfaceContainerLowest,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : AppDepth.hairlineSide(Theme.of(context).brightness),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 15,
                  color: selected ? color : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppTextSize.small,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? color : scheme.onSurfaceVariant,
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
// DISCOVER SCREEN TMDB SEARCH
// ============================================================

class _DiscoverScreenSearchDelegate extends SearchDelegate<TmdbDiscoverItem?> {
  _DiscoverScreenSearchDelegate()
    : super(searchFieldLabel: 'Search movie or series...');

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppBackdropTheme>();
    final isOled = ext?.isOled ?? false;
    final bg = isOled ? AppColors.black : theme.colorScheme.surface;

    return theme.copyWith(
      scaffoldBackgroundColor: bg,
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return <Widget>[
      if (query.isNotEmpty)
        IconButton(
          tooltip: 'Clear',
          onPressed: () => query = '',
          icon: const Icon(Icons.close_rounded),
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      tooltip: 'Back',
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return AppBackdropBackground(
      child: _DiscoverScreenSearchResults(
        query: query,
        onSelect: (item) => close(context, item),
      ),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return AppBackdropBackground(
      child: _DiscoverScreenSearchResults(
        query: query,
        onSelect: (item) => close(context, item),
      ),
    );
  }
}

class _DiscoverScreenSearchResults extends StatefulWidget {
  final String query;
  final ValueChanged<TmdbDiscoverItem> onSelect;

  const _DiscoverScreenSearchResults({
    required this.query,
    required this.onSelect,
  });

  @override
  State<_DiscoverScreenSearchResults> createState() =>
      _DiscoverScreenSearchResultsState();
}

class _DiscoverScreenSearchResultsState
    extends State<_DiscoverScreenSearchResults> {
  Timer? _debounce;
  List<TmdbDiscoverItem> _results = const <TmdbDiscoverItem>[];
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _scheduleSearch();
  }

  @override
  void didUpdateWidget(covariant _DiscoverScreenSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.query != widget.query) {
      _scheduleSearch();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  ({String title, String? year}) _parseQuery(String raw) {
    final trimmed = raw.trim();

    final match = RegExp(
      r'^(.*?)(?:\s*\(?(18|19|20)\d{2}\)?)\s*$',
    ).firstMatch(trimmed);

    if (match == null) {
      return (title: trimmed, year: null);
    }

    final yearMatch = RegExp(
      r'(18|19|20)\d{2}',
    ).firstMatch(match.group(0) ?? '');

    final title = (match.group(1) ?? '').trim();
    final year = yearMatch?.group(0);

    if (title.isEmpty || year == null) {
      return (title: trimmed, year: null);
    }

    return (title: title, year: year);
  }

  bool _yearMatches(String source, String year) {
    return RegExp(
      r'(?<!\d)' + RegExp.escape(year) + r'(?!\d)',
    ).hasMatch(source);
  }

  String _formatReleaseDate(String rawDate) {
    final parsed = DateTime.tryParse(rawDate.trim());

    if (parsed == null) {
      return 'TBA';
    }

    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  void _scheduleSearch() {
    _debounce?.cancel();

    final raw = widget.query.trim();

    if (raw.length < 2) {
      setState(() {
        _results = const <TmdbDiscoverItem>[];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    _debounce = Timer(const Duration(milliseconds: 450), () => _search(raw));
  }

  Future<void> _search(String raw) async {
    final requestId = ++_requestId;

    try {
      final parsed = _parseQuery(raw);
      final results = await TmdbService.searchTitles(parsed.title);

      if (!mounted || requestId != _requestId) {
        return;
      }

      final filtered = parsed.year == null
          ? results
          : results
                .where((item) => _yearMatches(item.year, parsed.year!))
                .toList(growable: false);

      setState(() {
        _results = filtered;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _results = const <TmdbDiscoverItem>[];
        _loading = false;
        _error = 'Could not search TMDB right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final raw = widget.query.trim();

    if (raw.length < 2) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExpressivePolygonBadge(
                icon: Icons.manage_search_rounded,
                color: theme.colorScheme.primary,
                polygon: ExpressivePolygon.cookie9,
                size: 64,
                iconSize: 30,
              ),
              const SizedBox(height: 14),
              Text(
                'Search Discover',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Search movies and series, including upcoming and unreleased titles.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: AppTextSize.compact,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_loading && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExpressivePolygonBadge(
                icon: Icons.wifi_off_rounded,
                color: theme.colorScheme.error,
                polygon: ExpressivePolygon.pentagon,
                size: 60,
                iconSize: 28,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: _scheduleSearch,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExpressivePolygonBadge(
                icon: Icons.movie_filter_outlined,
                color: theme.colorScheme.onSurfaceVariant,
                polygon: ExpressivePolygon.cookie7,
                size: 60,
                iconSize: 28,
              ),
              const SizedBox(height: 12),
              Text(
                'No movie or series found.',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      physics: const BouncingScrollPhysics(),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final item = _results[index];
        final typeLabel = item.mediaType == 'tv' ? 'Series' : 'Movie';
        final releaseDate = _formatReleaseDate(item.releaseDate);
        final radius = groupedCornerShape(index, _results.length);

        return GlassContainer(
          customBorderRadius: radius,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onTap: () => widget.onSelect(item),
          child: Row(
            children: <Widget>[
              PosterImage(
                url: item.posterUrl ?? '',
                width: 44,
                height: 64,
                radius: AppShapes.md,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppTextSize.body,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$typeLabel • $releaseDate',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: AppTextSize.small,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        );
      },
    );
  }
}
