import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_text.dart';

// =============================================================
// PARSING (pure, tested in test/widgets/release_notes_view_test.dart)
// =============================================================

enum ReleaseNoteBlockKind { heading, bullet, paragraph }

/// Kind of a section heading, picked from its words ("Added", "Fixed", ...).
enum ReleaseNoteSection { added, improved, changed, fixed, removed, other }

/// One run of inline text.
class ReleaseNoteSpan {
  final String text;
  final bool bold;
  final bool code;

  const ReleaseNoteSpan(this.text, {this.bold = false, this.code = false});

  @override
  bool operator ==(Object other) =>
      other is ReleaseNoteSpan &&
      other.text == text &&
      other.bold == bold &&
      other.code == code;

  @override
  int get hashCode => Object.hash(text, bold, code);

  @override
  String toString() =>
      'Span("$text"${bold ? ', bold' : ''}${code ? ', code' : ''})';
}

class ReleaseNoteBlock {
  final ReleaseNoteBlockKind kind;
  final String text;

  /// Bullet nesting (0 = top level).
  final int depth;

  const ReleaseNoteBlock(this.kind, this.text, {this.depth = 0});

  ReleaseNoteSection get section => sectionFor(text);

  List<ReleaseNoteSpan> get spans => parseInlineMarkdown(text);

  ReleaseNoteBlock _append(String more) =>
      ReleaseNoteBlock(kind, '$text $more', depth: depth);
}

ReleaseNoteSection sectionFor(String heading) {
  final h = heading.toLowerCase();
  if (h.contains('fix') || h.contains('bug')) return ReleaseNoteSection.fixed;
  if (h.contains('remov') || h.contains('deprecat')) {
    return ReleaseNoteSection.removed;
  }
  if (h.contains('improv') ||
      h.contains('enhanc') ||
      h.contains('perform') ||
      h.contains('polish')) {
    return ReleaseNoteSection.improved;
  }
  if (h.contains('chang') || h.contains('update')) {
    return ReleaseNoteSection.changed;
  }
  if (h.contains('add') || h.contains('new') || h.contains('feature')) {
    return ReleaseNoteSection.added;
  }
  return ReleaseNoteSection.other;
}

final RegExp _heading = RegExp(r'^#{1,6}\s+(.*?)\s*#*\s*$');
final RegExp _bullet = RegExp(r'^(\s*)[-*+]\s+(.*)$');
final RegExp _numbered = RegExp(r'^(\s*)\d+[.)]\s+(.*)$');
final RegExp _rule = RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$');

/// Splits release-notes Markdown into headings, bullets and paragraphs.
///
/// Handles the subset GitHub release notes and CHANGELOG.md use. Anything
/// else is kept as paragraph text, so no line is ever dropped silently
/// (horizontal rules and blank lines excepted).
List<ReleaseNoteBlock> parseReleaseNotes(String markdown) {
  final blocks = <ReleaseNoteBlock>[];
  var lastWasBlank = true;

  for (final rawLine in markdown.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.replaceAll('\t', '    ');
    final trimmed = line.trim();

    if (trimmed.isEmpty) {
      lastWasBlank = true;
      continue;
    }
    if (_rule.hasMatch(trimmed)) {
      lastWasBlank = true;
      continue;
    }

    final heading = _heading.firstMatch(trimmed);
    if (heading != null) {
      final text = heading.group(1)!.trim();
      if (text.isNotEmpty) {
        blocks.add(ReleaseNoteBlock(ReleaseNoteBlockKind.heading, text));
      }
      lastWasBlank = false;
      continue;
    }

    final bullet = _bullet.firstMatch(line) ?? _numbered.firstMatch(line);
    if (bullet != null) {
      final indent = bullet.group(1)!.length;
      blocks.add(
        ReleaseNoteBlock(
          ReleaseNoteBlockKind.bullet,
          bullet.group(2)!.trim(),
          depth: indent >= 2 ? 1 : 0,
        ),
      );
      lastWasBlank = false;
      continue;
    }

    // A wrapped line continues the previous bullet or paragraph.
    if (!lastWasBlank &&
        blocks.isNotEmpty &&
        blocks.last.kind != ReleaseNoteBlockKind.heading) {
      blocks[blocks.length - 1] = blocks.last._append(trimmed);
    } else {
      blocks.add(ReleaseNoteBlock(ReleaseNoteBlockKind.paragraph, trimmed));
    }
    lastWasBlank = false;
  }

  return blocks;
}

final RegExp _inline = RegExp(
  r'\*\*(.+?)\*\*|__(.+?)__|`([^`]+)`|\[([^\]]+)\]\(([^)\s]+)\)',
);

/// Turns `**bold**`, `` `code` `` and `[text](url)` into spans. Links keep
/// their text only; unmatched markers stay as typed.
List<ReleaseNoteSpan> parseInlineMarkdown(String text) {
  final spans = <ReleaseNoteSpan>[];
  var index = 0;

  void addPlain(String value) {
    if (value.isEmpty) return;
    if (spans.isNotEmpty && !spans.last.bold && !spans.last.code) {
      spans[spans.length - 1] = ReleaseNoteSpan(spans.last.text + value);
    } else {
      spans.add(ReleaseNoteSpan(value));
    }
  }

  for (final match in _inline.allMatches(text)) {
    addPlain(text.substring(index, match.start));
    final bold = match.group(1) ?? match.group(2);
    if (bold != null) {
      // Code inside bold (**`x`**) reads fine as plain bold.
      spans.add(ReleaseNoteSpan(bold.replaceAll('`', ''), bold: true));
    } else if (match.group(3) != null) {
      spans.add(ReleaseNoteSpan(match.group(3)!, code: true));
    } else {
      addPlain(match.group(4)!);
    }
    index = match.end;
  }
  addPlain(text.substring(index));
  return spans;
}

// =============================================================
// RENDERING
// =============================================================

/// Release notes from GitHub / CHANGELOG.md, laid out instead of shown as
/// raw Markdown: tinted section labels, dotted bullets, bold lead-ins and
/// code chips.
class ReleaseNotesView extends StatelessWidget {
  final String markdown;

  const ReleaseNotesView({super.key, required this.markdown});

  static IconData iconFor(ReleaseNoteSection section) {
    switch (section) {
      case ReleaseNoteSection.added:
        return Icons.auto_awesome_rounded;
      case ReleaseNoteSection.improved:
        return Icons.trending_up_rounded;
      case ReleaseNoteSection.changed:
        return Icons.swap_horiz_rounded;
      case ReleaseNoteSection.fixed:
        return Icons.bug_report_rounded;
      case ReleaseNoteSection.removed:
        return Icons.remove_circle_outline_rounded;
      case ReleaseNoteSection.other:
        return Icons.notes_rounded;
    }
  }

  static Color colorFor(ReleaseNoteSection section, BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    switch (section) {
      case ReleaseNoteSection.added:
        return AppColors.info(brightness);
      case ReleaseNoteSection.improved:
        return scheme.primary;
      case ReleaseNoteSection.changed:
        return AppColors.warning(brightness);
      case ReleaseNoteSection.fixed:
        return AppColors.success(brightness);
      case ReleaseNoteSection.removed:
        return AppColors.danger(brightness);
      case ReleaseNoteSection.other:
        return scheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocks = parseReleaseNotes(markdown);
    if (blocks.isEmpty) return const SizedBox.shrink();

    final children = <Widget>[];
    var accent = Theme.of(context).colorScheme.primary;

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      final previous = i > 0 ? blocks[i - 1] : null;

      switch (block.kind) {
        case ReleaseNoteBlockKind.heading:
          accent = colorFor(block.section, context);
          if (children.isNotEmpty) children.add(const SizedBox(height: 14));
          children.add(
            _SectionLabel(
              text: block.text,
              icon: iconFor(block.section),
              color: accent,
            ),
          );
          children.add(const SizedBox(height: 8));
        case ReleaseNoteBlockKind.bullet:
          if (previous != null &&
              previous.kind != ReleaseNoteBlockKind.heading) {
            children.add(const SizedBox(height: 7));
          }
          children.add(_Bullet(block: block, accent: accent));
        case ReleaseNoteBlockKind.paragraph:
          if (previous != null) {
            children.add(
              SizedBox(
                height: previous.kind == ReleaseNoteBlockKind.heading ? 0 : 10,
              ),
            );
          }
          children.add(_RichLine(spans: block.spans));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _SectionLabel({
    required this.text,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppShapes.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final ReleaseNoteBlock block;
  final Color accent;

  const _Bullet({required this.block, required this.accent});

  @override
  Widget build(BuildContext context) {
    final nested = block.depth > 0;
    final dotSize = nested ? 4.0 : 6.0;

    return Padding(
      padding: EdgeInsets.only(left: nested ? 16 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: nested ? 8 : 7, right: 10),
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: nested ? accent.withValues(alpha: 0.55) : accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Expanded(child: _RichLine(spans: block.spans)),
        ],
      ),
    );
  }
}

class _RichLine extends StatelessWidget {
  final List<ReleaseNoteSpan> spans;

  const _RichLine({required this.spans});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSize.compact,
      height: 1.45,
      color: scheme.onSurfaceVariant,
    );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final span in spans)
            if (span.code)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppShapes.sm),
                  ),
                  child: Text(
                    span.text,
                    style: base?.copyWith(
                      fontSize: AppTextSize.small,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ),
              )
            else
              TextSpan(
                text: span.text,
                style: span.bold
                    ? TextStyle(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      )
                    : null,
              ),
        ],
      ),
    );
  }
}
