import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/providers/settings_provider.dart';
import 'package:watcher/widgets/app_backdrop.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SettingsProvider defaults to mist backdrop and persists selection', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final provider = SettingsProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.selectedBackdrop, AppBackdrop.mist);

    await provider.setAppBackdrop(AppBackdrop.lavender);
    expect(provider.selectedBackdrop, AppBackdrop.lavender);

    final reloaded = SettingsProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reloaded.selectedBackdrop, AppBackdrop.lavender);
  });

  test('SettingsProvider falls back to mist when stored backdrop is invalid', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_backdrop': 'unknown_backdrop_value',
    });
    final provider = SettingsProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.selectedBackdrop, AppBackdrop.mist);
  });
}
