// Captures the screen a user reaches by tapping a saved entry: the record
// editor opened with an existing record. This is the path that crashed on the
// phone, so the capture is the proof that it opens and the goldens are the
// regression guard.
//
// The goldens under test/goldens are tracked deliberately although .gitignore
// excludes that directory: an untracked golden fails this test on a fresh
// checkout. Regenerate with `flutter test --update-goldens` when the screen
// changes on purpose.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:examcountdown/app.dart';
import 'package:examcountdown/data/store.dart';
import 'package:examcountdown/ui/record_editor.dart';
import 'package:examcountdown/ui/records_page.dart';
import 'package:examcountdown/ui/record_view.dart';
import 'package:examcountdown/core/clock.dart';

Future<void> _loadFonts() async {
  final en = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await en.load();
  final ar = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'));
  await ar.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

const _seed = [
  {
    "id": "1",
    "title": "Biology paper 2",
    "subject": "Biology",
    "date": "2026-12-21",
    "topics": 8,
    "hoursNeeded": 12,
    "weight": 40,
    "revised": false,
    "notes": "Genetics and ecology left"
  },
  {
    "id": "2",
    "title": "Maths paper 1",
    "subject": "Maths",
    "date": "2026-12-18",
    "topics": 6,
    "hoursNeeded": 5,
    "weight": 35,
    "revised": true,
    "notes": ""
  }
];

Future<AppController> _boot() async {
  SharedPreferences.setMockInitialValues({'records': jsonEncode(_seed)});
  return AppController.load();
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  // The frame is drawn on a fixed day, not on the day the capture ran: the
  // editor's date field and the countdown both read the clock.
  setUp(() => debugPinNow(DateTime(2026, 12, 19, 9)));
  tearDown(() => debugPinNow(null));

  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('a saved entry opens in the editor, both steps', (tester) async {
    debugDisableShadows = false;
    final controller = await _boot();
    _size(tester);

    // The saved entries on the list, as the app shows them; the shell's tab
    // bar is not what this test is about.
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: RecordsPage()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RecordTile), findsWidgets);

    final tapped = tester.widget<RecordTile>(find.byType(RecordTile).first).record;
    await tester.tap(find.byType(RecordTile).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The old code threw here: the scope was read from initState. Anything the
    // route raised is still on the exception list.
    expect(tester.takeException(), isNull);
    Finder inEditor(Finder f) =>
        find.descendant(of: find.byType(RecordEditorPage), matching: f);
    expect(inEditor(find.text('Step 1 of 2')), findsOneWidget);
    expect(inEditor(find.text('Next')), findsOneWidget);
    expect(inEditor(find.text('Save')), findsNothing);

    // The form carries the saved values, not empty boxes: the old code died
    // before it could seed them. Scoped to the editor, because the list
    // underneath holds the same words.
    final shown = <String>{
      ...tester
          .widgetList<Text>(inEditor(find.byType(Text)))
          .map((t) => t.data ?? ''),
      ...tester
          .widgetList<EditableText>(inEditor(find.byType(EditableText)))
          .map((e) => e.controller.text),
    };
    final saved = tapped.values.map((v) => '$v').toSet();
    expect(shown.intersection(saved), isNotEmpty,
        reason: 'the saved record never reached the form');

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/editor_existing.png'),
    );

    // Step two: the rest of the fields, Save and Back.
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(inEditor(find.text('Step 2 of 2')), findsOneWidget);
    expect(inEditor(find.text('Back')), findsOneWidget);
    expect(inEditor(find.text('Save')), findsOneWidget);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/editor_existing_step2.png'),
    );
    debugDisableShadows = true;
  });
}
