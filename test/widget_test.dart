import 'package:flutter/widgets.dart' show CustomPaint;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:space_game/game/game_painter.dart';
import 'package:space_game/game/space_game_screen.dart';
import 'package:space_game/game/game_save_data.dart';
import 'package:space_game/game/game_types.dart';
import 'package:space_game/main.dart';
import 'package:space_game/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('SpaceGameApp displays the game screen', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SpaceGameApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(SpaceGameScreen), findsOneWidget);
  });

  testWidgets('keyboard movement stops accelerating after key release', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SpaceGameApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('LAUNCH MISSION'));
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final customPaint = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is GamePainter,
      ),
    );
    final engine = (customPaint.painter as GamePainter).engine;
    expect(engine.player.x, lessThan(engine.width - engine.player.radius - 1));
  });

  testWidgets('changing the language to Thai keeps settings dialog localized', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SpaceGameApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('LAUNCH MISSION'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.settings).first);
    await tester.pump();
    await tester.tap(find.text('ไทย'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('ตั้งค่าการควบคุม'), findsOneWidget);
  });

  testWidgets('the main menu opens local records', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SpaceGameApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('MY RECORDS'));
    await tester.pump();

    expect(find.text('TOP SCORES'), findsOneWidget);
    expect(find.text('No completed runs yet'), findsNWidgets(2));
  });

  test('Thai and English localization labels differ', () {
    expect(AppStrings(AppLanguage.english).launchMission, 'LAUNCH MISSION');
    expect(AppStrings(AppLanguage.thai).launchMission, 'เริ่มภารกิจ');
  });

  test('game progress and preferences survive a save/load cycle', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = GameSaveRepository();
    final data = GameSaveData(
      highScore: 1200,
      sparks: 45,
      hullLevel: 2,
      controlScheme: TouchControlScheme.virtualDpad,
      autoFire: false,
    );
    data.recordRun(
      GameRunRecord(
        score: 1200,
        wave: 5,
        kills: 18,
        sparksEarned: 24,
        playedAt: DateTime.utc(2026, 1, 2),
      ),
    );

    await repository.save(data);
    final loaded = await repository.load();

    expect(loaded.highScore, 1200);
    expect(loaded.sparks, 45);
    expect(loaded.hullLevel, 2);
    expect(loaded.controlScheme, TouchControlScheme.virtualDpad);
    expect(loaded.autoFire, isFalse);
    expect(loaded.recentRuns.single.score, 1200);
    expect(loaded.topScores.single.kills, 18);
    expect(loaded.completedRuns, 1);
    expect(loaded.totalSparksEarned, 24);
    expect(loaded.achievements, contains('first_run'));
  });

  test('local leaderboards and run history keep only ten records', () {
    final data = GameSaveData();
    for (var score = 1; score <= 12; score++) {
      data.recordRun(
        GameRunRecord(
          score: score,
          wave: 1,
          kills: 0,
          sparksEarned: 0,
          playedAt: DateTime.utc(2026, 1, score),
        ),
      );
    }

    expect(data.topScores, hasLength(10));
    expect(data.topScores.first.score, 12);
    expect(data.topScores.last.score, 3);
    expect(data.recentRuns, hasLength(10));
    expect(data.recentRuns.first.score, 12);
    expect(data.recentRuns.last.score, 3);
  });
}
