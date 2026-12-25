import 'package:arrowout/core/progress_store.dart';
import 'package:arrowout/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Lobby home screen renders and navigates to Level Map & Level 1',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    await tester.pumpWidget(ArrowOutApp(progressStore: store));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('RATE US'), findsOneWidget);
    expect(find.text('PRIVACY'), findsOneWidget);
    expect(find.text('SHARE'), findsOneWidget);

    await tester.tap(find.text('PLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('PLAY  LEVEL 1'), findsOneWidget);

    await tester.tap(find.text('PLAY  LEVEL 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('LEVEL 1'), findsOneWidget);
    expect(find.text('HINT'), findsOneWidget);

    // Back button on GameScreen shows mistouch confirmation dialog.
    await tester.tap(find.byKey(const Key('game_back_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('GO BACK?'), findsOneWidget);
    await tester.tap(find.text('STAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('LEVEL 1'), findsOneWidget);
  });

  testWidgets('Level map scrolls to saved current level from lobby',
      (tester) async {
    SharedPreferences.setMockInitialValues({'arrowout_current_level': 25});
    final store = ProgressStore();
    await tester.pumpWidget(ArrowOutApp(progressStore: store));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('PLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('PLAY  LEVEL 25'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
  });

  testWidgets('Sound setting persists across ProgressStore reloads',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    await store.load();
    expect(store.soundEnabled, isTrue);

    await store.setSoundEnabled(false);
    expect(store.soundEnabled, isFalse);

    final reloaded = ProgressStore();
    await reloaded.load();
    expect(reloaded.soundEnabled, isFalse);
  });
}
