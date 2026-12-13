import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/show.dart';
import '../providers/show_provider.dart';
import '../services/omdb_service.dart';
import '../services/tmdb_service.dart';
import '../utils/status_style.dart';
import '../widgets/ambient_background.dart';
import '../widgets/expressive_shapes.dart';
import '../widgets/expressive_sheet.dart';
import '../widgets/glass_container.dart';
import '../widgets/poster_image.dart';
import '../widgets/section_header.dart';
import 'person_detail_screen.dart';
import 'show_detail_screen.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_colors.dart';

class DiscoverDetailScreen extends StatefulWidget {
  final TmdbDiscoverItem item;

  const DiscoverDetailScreen({super.key, required this.item});

  @override
  State<DiscoverDetailScreen> createState() => _DiscoverDetailScreenState();
}

class _DiscoverDetailScreenState extends State<DiscoverDetailScreen> {
  Show? _fullShowDetails;

  bool _loadingDetails = true;

  bool _addingToWatchlist = false;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _fetchFullDetails();
  }

  // ==========================================================
  // FETCH FULL DETAILS
  // ==========================================================

  Future<void> _fetchFullDetails() async {
    final item = widget.item;

    final itemIdStr = item.id;

    try {
      final imdbId = await TmdbService.getImdbId(itemIdStr, item.mediaType);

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

                  // OMDb season data is only fallback data.
                  // It must not be treated as a verified
                  // final episode limit.
                  seasonEpisodeCountFinalized: const <int, bool>{1: false},

                  updatedAt: show.updatedAt,
                );
              }
            } catch (_) {
              // TMDB sync can update episode metadata later.
            }
          }
        } catch (_) {
          show = _createFallbackShow(item, imdbId);
        }
      } else {
        show = _createFallbackShow(item, _tmdbFallbackId(item));
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _fullShowDetails = show;

        _loadingDetails = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _fullShowDetails = _createFallbackShow(item, _tmdbFallbackId(item));

        _loadingDetails = false;
      });
    }
  }

  // ==========================================================
  // CONSISTENT TMDB FALLBACK ID
  // ==========================================================

  String _tmdbFallbackId(TmdbDiscoverItem item) {
    return 'tmdb_${item.mediaType}_${item.id}';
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
  // FIND EXISTING LIBRARY ITEM
  // ==========================================================

  Show? _findExisting(ShowProvider provider) {
    final item = widget.item;

    return provider.findLibraryMatchForTmdb(
      tmdbId: item.id,

      mediaType: item.mediaType,

      title: item.title,

      yearText: item.year,
    );
  }

  // ==========================================================
  // OPEN EXISTING LIBRARY DETAILS
  // ==========================================================

  Future<void> _openExisting(Show existing) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ShowDetailScreen(showId: existing.id)),
    );
  }

  // ==========================================================
  // ADD TO WATCHLIST
  // ==========================================================

  Future<void> _openAddStatusSheet() async {
    if (_addingToWatchlist || _fullShowDetails == null) {
      return;
    }

    final provider = context.read<ShowProvider>();

    final existing = _findExisting(provider);

    if (existing != null) {
      await _openExisting(existing);

      return;
    }

    final selectedStatus = await _showSaveStatusSheet(_fullShowDetails!);

    if (selectedStatus == null || !mounted) {
      return;
    }

    await _addToLibraryWithStatus(selectedStatus);
  }

  Future<void> _openPerson(String name, {String? departmentHint}) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName == 'N/A') return;

    final messenger = ScaffoldMessenger.of(context);
    final person = await TmdbService.searchPerson(
      cleanName,
      departmentHint: departmentHint,
    );
    if (!mounted) return;
    if (person == null) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not find details for $cleanName.')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PersonDetailScreen(personId: person.id, personName: person.name),
      ),
    );
  }

  Future<String?> _showSaveStatusSheet(Show show) {
    final statuses = show.isMovie
        ? const <String>['Plan to Watch', 'Completed', 'On Hold']
        : const <String>['Plan to Watch', 'Watching', 'Completed', 'On Hold'];

    return showExpressiveModalSheet<String>(
      context: context,
      title: 'Save to Library',
      subtitle: 'Choose the status before adding this title',
      maxHeightFraction: 0.72,
      body: Builder(
        builder: (sheetContext) {
          final colors = Theme.of(sheetContext).colorScheme;
          return Column(
            children: List<Widget>.generate(statuses.length, (index) {
              final status = statuses[index];
              final color = StatusStyle.color(
                status,
                Theme.of(sheetContext).brightness,
              );
              final subtitle = switch (status) {
                'Completed' =>
                  show.isMovie
                      ? 'You have already watched this movie.'
                      : 'Save it as already finished.',
                'Watching' => 'You are watching this series now.',
                'On Hold' => 'Save it, but keep it paused for later.',
                _ => 'Save it for later watching.',
              };

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == statuses.length - 1 ? 0 : 4,
                ),
                child: Material(
                  color: colors.surfaceContainerLowest,
                  borderRadius: groupedCornerShape(index, statuses.length),
                  child: InkWell(
                    borderRadius: groupedCornerShape(index, statuses.length),
                    onTap: () => Navigator.pop(sheetContext, status),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Color.alphaBlend(
                                color.withValues(alpha: 0.16),
                                colors.surfaceContainerHighest,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              StatusStyle.icon(status),
                              color: color,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: AppTextSize.body,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: AppTextSize.small,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Future<void> _addToLibraryWithStatus(String status) async {
    if (_addingToWatchlist || _fullShowDetails == null) {
      return;
    }

    final provider = context.read<ShowProvider>();

    final existing = _findExisting(provider);

    if (existing != null) {
      await _openExisting(existing);

      return;
    }

    setState(() {
      _addingToWatchlist = true;
    });

    final messenger = ScaffoldMessenger.of(context);

    try {
      final baseShow = _fullShowDetails!;

      final shouldMarkActivity = status == 'Watching' || status == 'Completed';

      final show = baseShow.copyWith(
        status: status,
        lastWatchedAt: shouldMarkActivity
            ? DateTime.now()
            : baseShow.lastWatchedAt,
      );

      // ======================================================
      // SECOND DUPLICATE CHECK
      // ======================================================

      final latestExisting = provider.findLibraryMatch(
        exactId: show.id,

        tmdbId: widget.item.id,

        tmdbMediaType: widget.item.mediaType,

        title: show.title,

        type: show.type,

        yearText: show.yearText,
      );

      if (latestExisting != null) {
        if (!mounted) {
          return;
        }

        await _openExisting(latestExisting);

        return;
      }

      final added = await provider.addShow(show);

      if (!mounted) {
        return;
      }

      if (added) {
        messenger.showSnackBar(
          SnackBar(content: Text('${widget.item.title} added as $status.')),
        );

        // ====================================================
        // SERIES METADATA VERIFICATION
        // ====================================================

        if (show.isSeries) {
          unawaited(provider.syncSeriesMetadataForShow(show.id, force: true));
        }
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('This title is already in your watchlist.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _addingToWatchlist = false;
        });
      }
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final item = widget.item;

    final show = _fullShowDetails;

    // ========================================================
    // PHASE 2: LIVE LIBRARY STATE
    // ========================================================

    final provider = context.watch<ShowProvider>();

    final existing = _findExisting(provider);

    final scheme = theme.colorScheme;
    final alreadyInLibrary = existing != null;

    final castList = (show?.actors ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e != 'N/A')
        .toList();

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,

        // ====================================================
        // APP BAR
        // ====================================================
        appBar: AppBar(
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: AppTextSize.subtitle,
            ),
          ),
          actions: <Widget>[
            if (_loadingDetails)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),

        // ====================================================
        // BODY
        // ====================================================
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          children: <Widget>[
            // =================================================
            // POSTER + BASIC INFORMATION
            // =================================================
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                PosterImage(
                  url: (show?.posterUrl.isNotEmpty ?? false)
                      ? show!.posterUrl
                      : (item.posterUrl ?? ''),
                  width: 115,
                  height: 165,
                  radius: AppShapes.row,
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextSize.title,
                          height: 1.15,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: item.mediaType == 'tv'
                              ? scheme.primaryContainer
                              : scheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(AppShapes.pill),
                        ),
                        child: Text(
                          item.mediaType == 'tv' ? 'TV Series' : 'Movie',
                          style: TextStyle(
                            color: item.mediaType == 'tv'
                                ? scheme.onPrimaryContainer
                                : scheme.onTertiaryContainer,
                            fontWeight: FontWeight.w700,
                            fontSize: AppTextSize.caption,
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Release: ${item.year.isNotEmpty ? item.year : 'N/A'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),

                      if (show != null && show.rating > 0) ...<Widget>[
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              color: AppColors.ratingStar,
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              show.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: AppTextSize.body,
                                fontFeatures: <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],

                      if (show != null &&
                          show.genre.isNotEmpty &&
                          show.genre != 'N/A') ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          'Genre: ${show.genre}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: AppTextSize.small,
                          ),
                        ),
                      ],

                      if (show != null && show.runtimeMinutes > 0) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          'Runtime: ${show.runtimeMinutes} min',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: AppTextSize.small,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // =================================================
            // WATCHLIST / LIBRARY BUTTON
            // =================================================
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
                backgroundColor: alreadyInLibrary
                    ? scheme.secondaryContainer
                    : null,
                foregroundColor: alreadyInLibrary
                    ? scheme.onSecondaryContainer
                    : null,
              ),

              onPressed: _addingToWatchlist
                  ? null
                  : alreadyInLibrary
                  ? () => _openExisting(existing)
                  : _loadingDetails
                  ? null
                  : _openAddStatusSheet,

              icon: _addingToWatchlist
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  : alreadyInLibrary
                  ? Icon(
                      Icons.check_circle_rounded,
                      color: scheme.onSecondaryContainer,
                    )
                  : const Icon(Icons.add_rounded),

              label: Text(
                _addingToWatchlist
                    ? 'Adding...'
                    : alreadyInLibrary
                    ? 'In Library • ${existing.status}'
                    : _loadingDetails
                    ? 'Loading Details...'
                    : 'Add to Library',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextSize.body,
                ),
              ),
            ),

            const SizedBox(height: 22),

            // =================================================
            // OVERVIEW
            // =================================================
            const SectionHeader(title: 'Overview', padding: EdgeInsets.zero),

            const SizedBox(height: 8),

            GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: AppShapes.card,
              child: Text(
                (show?.plot.isNotEmpty ?? false)
                    ? show!.plot
                    : (item.overview.isNotEmpty
                          ? item.overview
                          : 'No plot summary available.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                  fontSize: AppTextSize.compact,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // CAST
            // =================================================
            if (castList.isNotEmpty) ...<Widget>[
              const SectionHeader(
                title: 'Cast & Crew',
                padding: EdgeInsets.zero,
              ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: castList.map((actor) {
                  return Material(
                    color: scheme.surfaceContainerHighest,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => _openPerson(actor, departmentHint: 'Actor'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 38),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.person_outline_rounded,
                                size: 15,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                actor,
                                style: const TextStyle(
                                  fontSize: AppTextSize.small,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),
            ],

            // =================================================
            // CREW
            // =================================================
            if (show != null) ...<Widget>[
              const SectionHeader(
                title: 'Credits & Details',
                padding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),
              GlassContainer(
                padding: const EdgeInsets.all(16),
                borderRadius: AppShapes.card,
                child: Column(
                  children: <Widget>[
                    _CrewTile(
                      icon: Icons.movie_creation_outlined,
                      title: 'Director',
                      value: show.director.isNotEmpty ? show.director : 'N/A',
                    ),

                    if (show.writer.isNotEmpty &&
                        show.writer != 'N/A') ...<Widget>[
                      const Divider(height: 16),
                      _CrewTile(
                        icon: Icons.edit_note_rounded,
                        title: 'Writer',
                        value: show.writer,
                      ),
                    ],

                    if (show.language.isNotEmpty &&
                        show.language != 'N/A') ...<Widget>[
                      const Divider(height: 16),
                      _CrewTile(
                        icon: Icons.translate_rounded,
                        title: 'Language',
                        value: show.language,
                      ),
                    ],
                  ],
                ),
              ),

              if (show.awards.isNotEmpty && show.awards != 'N/A') ...<Widget>[
                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(AppShapes.row),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.emoji_events_rounded,
                        color: scheme.onTertiaryContainer,
                        size: 22,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          show.awards,
                          style: TextStyle(
                            fontSize: AppTextSize.small,
                            fontWeight: FontWeight.w600,
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CREW TILE
// ============================================================

class _CrewTile extends StatelessWidget {
  final IconData icon;

  final String title;

  final String value;

  const _CrewTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: theme.colorScheme.primary),

        const SizedBox(width: 10),

        SizedBox(
          width: 70,
          child: Text(
            title,
            style: TextStyle(
              fontSize: AppTextSize.compact,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),

        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: AppTextSize.compact,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
