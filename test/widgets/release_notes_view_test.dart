import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watcher/widgets/release_notes_view.dart';

const _notes = '''
### Improved
- **Refined Expressive look** — white cards on a tinted page.
- Long bullet that wraps
  onto a second line.
  - nested detail

### Changed
- New installs start with the `Plain` backdrop.

---

### Fixed
1. Asks for permission again. See [the docs](https://example.com).

**Install:** download the APK below.
''';

void main() {
  group('parseReleaseNotes', () {
    final blocks = parseReleaseNotes(_notes);

    test('splits headings, bullets and paragraphs', () {
      expect(blocks.map((b) => b.kind).toList(), [
        ReleaseNoteBlockKind.heading,
        ReleaseNoteBlockKind.bullet,
        ReleaseNoteBlockKind.bullet,
        ReleaseNoteBlockKind.bullet,
        ReleaseNoteBlockKind.heading,
        ReleaseNoteBlockKind.bullet,
        ReleaseNoteBlockKind.heading,
        ReleaseNoteBlockKind.bullet,
        ReleaseNoteBlockKind.paragraph,
      ]);
    });

    test('joins wrapped lines and keeps nesting', () {
      expect(blocks[2].text, 'Long bullet that wraps onto a second line.');
      expect(blocks[3].depth, 1);
      expect(blocks[1].depth, 0);
    });

    test('maps headings to sections', () {
      expect(blocks[0].section, ReleaseNoteSection.improved);
      expect(blocks[4].section, ReleaseNoteSection.changed);
      expect(blocks[6].section, ReleaseNoteSection.fixed);
      expect(sectionFor('Added'), ReleaseNoteSection.added);
      expect(sectionFor('New Features'), ReleaseNoteSection.added);
      expect(sectionFor('Removed'), ReleaseNoteSection.removed);
      expect(sectionFor('Notes'), ReleaseNoteSection.other);
    });

    test('plain text without Markdown is kept as one paragraph', () {
      final plain = parseReleaseNotes('Latest release from GitHub repository.');
      expect(plain, hasLength(1));
      expect(plain.single.kind, ReleaseNoteBlockKind.paragraph);
      expect(parseReleaseNotes('  \n---\n'), isEmpty);
    });
  });

  group('parseInlineMarkdown', () {
    test('bold, code and links', () {
      expect(
        parseInlineMarkdown('**Bold** then `code` and [link](https://x.y).'),
        [
          const ReleaseNoteSpan('Bold', bold: true),
          const ReleaseNoteSpan(' then '),
          const ReleaseNoteSpan('code', code: true),
          const ReleaseNoteSpan(' and link.'),
        ],
      );
    });

    test('unmatched markers stay as typed', () {
      expect(parseInlineMarkdown('2 ** 3 and a `tick'), [
        const ReleaseNoteSpan('2 ** 3 and a `tick'),
      ]);
    });
  });

  testWidgets('renders without any raw Markdown markers', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReleaseNotesView(markdown: _notes),
          ),
        ),
      ),
    );

    expect(find.text('Improved'), findsOneWidget);
    expect(find.text('Fixed'), findsOneWidget);
    expect(find.byIcon(Icons.bug_report_rounded), findsOneWidget);
    expect(find.text('Plain'), findsOneWidget);

    final allText = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText())
        .join('\n');
    expect(allText, contains('Refined Expressive look'));
    expect(allText, isNot(contains('###')));
    expect(allText, isNot(contains('**')));
    expect(allText, isNot(contains('](')));
    expect(tester.takeException(), isNull);
  });
}
