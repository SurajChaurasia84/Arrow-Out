import 'package:arrowout/core/progress_store.dart';
import 'package:arrowout/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home screen renders and launches Level 1', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    await tester.pumpWidget(ArrowOutApp(progressStore: store));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('PLAY  LEVEL 1'), findsOneWidget);

    await tester.tap(find.text('PLAY  LEVEL 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('LEVEL 1'), findsOneWidget);
    expect(find.text('HINT'), findsOneWidget);
  });

  testWidgets('Home map scrolls to saved current level', (tester) async {
    SharedPreferences.setMockInitialValues({'arrowout_current_level': 25});
    final store = ProgressStore();
    await tester.pumpWidget(ArrowOutApp(progressStore: store));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('PLAY  LEVEL 25'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
  });
}
