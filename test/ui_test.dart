import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:victory_view/features/ticket_editor.dart';
import 'package:victory_view/data/espn.dart';
import 'package:victory_view/domain/game.dart';
import 'package:victory_view/domain/ticket.dart';

class Fixture extends Espn {
  final item = Game(
    'g',
    'Scheduled',
    DateTime.now(),
    Phase.scheduled,
    [(id: '30', name: 'CHA', score: null)],
    [(id: '1', name: 'Brandon Miller', team: 'CHA', values: {})],
  );
  @override
  Future<List<Game>> schedule(DateTime day) async => [item];
  @override
  Future<Game> game(String id) async => item;
}

void main() {
  testWidgets('manually add a pregame player condition', (tester) async {
    final feed = Fixture();
    addTearDown(feed.close);
    await tester.pumpWidget(MaterialApp(home: TicketEditor(feed)));
    Future<void> tap(String label) async {
      await tester.tap(find.textContaining(label).last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byType(DropdownButtonFormField<BetSource>));
    await tester.pumpAndSettle();
    await tap('DraftKings');
    await tap('Add NBA entry');
    await tester.tap(find.byType(DropdownButtonFormField<Game>));
    await tester.pumpAndSettle();
    await tap('Scheduled');
    await tester.tap(find.text('Player'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'nobody');
    await tester.pumpAndSettle();
    expect(find.text('No matching players'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'miLL');
    await tester.pumpAndSettle();
    await tap('Brandon Miller');
    await tester.enterText(find.byType(TextField).last, '17,5');
    await tap('Add entry');
    expect(find.textContaining('PTS O 17.5'), findsOneWidget);
    expect(find.text('DraftKings'), findsOneWidget);
  });
}
