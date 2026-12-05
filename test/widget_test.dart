import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emsi_connect/planner_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? saved;
  bool failSave = false;
  setUpAll(() async {
    for (final spec in [
      (
        'Roboto',
        'C:/flutter/bin/cache/artifacts/material_fonts/roboto-regular.ttf',
      ),
      (
        'Roboto',
        'C:/flutter/bin/cache/artifacts/material_fonts/roboto-bold.ttf',
      ),
      (
        'MaterialIcons',
        'C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ),
    ]) {
      final loader = FontLoader(spec.$1)
        ..addFont(
          Future.value(ByteData.sublistView(File(spec.$2).readAsBytesSync())),
        );
      await loader.load();
    }
  });
  setUp(() {
    saved = null;
    failSave = false;
    rootBundle.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final name = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          final file = File(name);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'load') return saved;
          if (call.method == 'save') {
            if (failSave) throw PlatformException(code: 'SAVE');
            saved = call.arguments as String;
          }
          return null;
        });
  });
  test('Pool preserves all 500 numbered tasks', () {
    final rows = jsonDecode(
      File('assets/data/daily_tasks.json')
          .readAsStringSync()
          .replaceFirst('\ufeff', ''),
    ) as List;
    expect(rows.length, 500);
    expect(rows.map((j) => j['id']).toSet().length, 500);
    expect(rows.first['title'], 'Lire 2 pages d’un livre');
    expect(
      rows.last['title'],
      'Te féliciter pour ce que tu as accompli aujourd’hui',
    );
    expect(rows.map((j) => j['category']).toSet().length, 13);
    expect(controlTypes.length, 10);
    expect(finalTypes[3], 'Projet');
    expect(finalTypes[2], 'Présentation orale');
  });
  testWidgets(
    'Migrates old checks, priorities and personal tasks without inventing dates',
    (tester) async {
      final old = jsonDecode(
        File('assets/data/tasks.json')
            .readAsStringSync()
            .replaceFirst('\ufeff', ''),
      ) as List;
      old[1]['status'] = 2;
      old[13]['status'] = 1;
      old.add({
        'id': 'my-old-task',
        'title': 'Mon projet',
        'category': 'Personnel',
        'detail': 'Mes notes',
        'priority': 0,
        'status': 2,
        'due': '2026-12-01',
      });
      saved = jsonEncode(old);
      final store = PlannerStore(
        now: () => DateTime(2026, 11, 4),
        random: Random(7),
      );
      await store.load();
      expect(store.ready, isTrue);
      expect(store.exams.length, 27);
      expect(store.exams[1].done, isTrue);
      expect(store.exams[1].due, isNull);
      expect(store.personal.single.title, 'Mon projet');
      expect(store.personal.single.done, isTrue);
      expect(store.personal.single.priority, 0);
      expect(store.exams.last.due, DateTime(2026, 12, 30));
      expect(jsonDecode(saved!)['version'], 2);
      store.dispose();
    },
  );
  testWidgets(
    'Five stable daily ideas, saved checks, midnight reset, and a full no-repeat cycle',
    (tester) async {
      var date = DateTime(2026, 11, 4, 12);
      final store = PlannerStore(now: () => date, random: Random(19));
      await store.load();
      final initial = [...store.today.ids];
      expect(initial.length, 5);
      expect(initial.toSet().length, 5);
      expect(initial.map((id) => store.idea(id).category).toSet().length, 5);
      store.toggleDaily(initial.first);
      await store.persist();
      expect(store.today.completed, {initial.first});
      final restored = PlannerStore(now: () => date, random: Random(99));
      await restored.load();
      expect(restored.today.ids, initial);
      expect(restored.today.completed, {initial.first});
      date = date.add(const Duration(days: 1));
      expect(restored.ensureToday(), isTrue);
      await restored.persist();
      expect(restored.today.completed, isEmpty);
      expect(restored.today.ids.toSet().intersection(initial.toSet()), isEmpty);
      restored.toggleDaily(initial.first);
      expect(restored.today.completed, isEmpty);
      final used = {...initial, ...restored.today.ids};
      for (int day = 2; day < 100; day++) {
        date = date.add(const Duration(days: 1));
        restored.ensureToday(save: false);
        expect(restored.today.ids.toSet().intersection(used), isEmpty);
        used.addAll(restored.today.ids);
      }
      expect(used.length, 500);
      date = date.add(const Duration(days: 1));
      restored.ensureToday(save: false);
      expect(restored.today.ids.length, 5);
      expect(restored.seen.length, 5);
      store.dispose();
      restored.dispose();
    },
  );
  testWidgets('Save failure is visible and retry preserves the latest check', (
    tester,
  ) async {
    final store = PlannerStore(now: () => DateTime(2026, 11, 4));
    await store.load();
    failSave = true;
    store.toggle(store.exams.first);
    await store.persist();
    expect(store.error, isNotNull);
    expect(store.exams.first.done, isTrue);
    failSave = false;
    await store.persist();
    expect(store.error, isNull);
    expect(jsonDecode(saved!)['exams'][0]['status'], 2);
    store.dispose();
  });
  testWidgets('Corrupt saved data is never overwritten', (tester) async {
    saved = '{invalid';
    final store = PlannerStore(now: () => DateTime(2026, 11, 4));
    await store.load();
    expect(store.ready, isFalse);
    expect(store.error, isNotNull);
    expect(saved, '{invalid');
    expect(store.ensureToday(), isFalse);
    await store.persist();
    expect(saved, '{invalid');
    store.dispose();
  });
  Future<void> capture(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('preview')),
    );
    await tester.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 2);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final file = File('outputs/previews/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      img.dispose();
    });
  }

  testWidgets(
    'Drawer, exam checks, five daily tasks, and personal plan work on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = PlannerStore(
        now: () => DateTime(2026, 11, 4),
        random: Random(12),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('preview'),
          child: PlannerApp(store: store),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Planning exams'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(tester, 'planning');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('exam-2')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('exam-2')));
      await tester.pumpAndSettle();
      expect(store.exams.firstWhere((t) => t.id == '2').done, isTrue);
      await capture(tester, 'exams-checks');
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await capture(tester, 'menu');
      await tester.tap(find.text('Daily tasks'));
      await tester.pumpAndSettle();
      expect(store.today.ids.length, 5);
      await capture(tester, 'daily');
      final id = store.today.ids.first;
      await tester.tap(find.byKey(ValueKey('daily-$id')));
      await tester.pumpAndSettle();
      expect(store.today.completed.contains(id), isTrue);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter une tâche'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Réviser Data Mining',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -1400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(store.personal.single.title, 'Réviser Data Mining');
      await capture(tester, 'my-plan');
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('personal-${store.personal.single.id}')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('personal-${store.personal.single.id}')),
      );
      await tester.pumpAndSettle();
      expect(store.personal.single.done, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
  testWidgets(
    'Compact screen and large text keep the menu and assessments usable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = PlannerStore(
        now: () => DateTime(2026, 11, 4),
        random: Random(2),
      );
      await tester.pumpWidget(PlannerApp(store: store));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('exam-2')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('My plan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Daily tasks'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
