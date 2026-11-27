import 'package:flutter_test/flutter_test.dart';
import 'package:space_game/game/space_game_screen.dart';
import 'package:space_game/main.dart';

void main() {
  testWidgets('SpaceGameApp displays the game screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SpaceGameApp());

    expect(find.byType(SpaceGameScreen), findsOneWidget);
  });
}
