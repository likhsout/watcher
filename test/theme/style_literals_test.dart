import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Screens and shared widgets must style from the tokens in lib/theme/
/// (AppColors, AppShapes, AppTextSize, AppMotion). This test fails when a raw
/// colour, corner radius or font size is written into one of them.
void main() {
  // Files that DEFINE a palette rather than consume one.
  const allowedFiles = <String>{
    // Backdrop gradient definitions (five backdrops x light/dark).
    'lib/widgets/app_backdrop.dart',
  };

  final rules = <String, RegExp>{
    'raw colour literal (use AppColors or the ColorScheme)': RegExp(
      r'Color\(0x[0-9A-Fa-f]+\)',
    ),
    'Material named colour (use AppColors or the ColorScheme)': RegExp(
      r'(?<![A-Za-z])Colors\.(?!transparent\b)[a-zA-Z]',
    ),
    'numeric corner radius (use AppShapes)': RegExp(
      r'(?:(?:BorderRadius|Radius)\.circular\(\s*|\bborderRadius:\s*)[0-9]',
    ),
    'numeric font size (use AppTextSize or a TextTheme role)': RegExp(
      r'fontSize:\s*[0-9]',
    ),
  };

  test('screens and widgets contain no hard-coded style literals', () {
    final files = <File>[
      ...Directory('lib/screens').listSync(recursive: true).whereType<File>(),
      ...Directory('lib/widgets').listSync(recursive: true).whereType<File>(),
      File('lib/main.dart'),
    ].where((f) => f.path.endsWith('.dart')).toList();

    expect(files.length, greaterThan(20), reason: 'scan found too few files');

    final violations = <String>[];
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      if (allowedFiles.contains(path)) continue;

      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        rules.forEach((label, pattern) {
          if (pattern.hasMatch(line)) {
            violations.add('$path:${i + 1}: $label\n    ${line.trim()}');
          }
        });
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
