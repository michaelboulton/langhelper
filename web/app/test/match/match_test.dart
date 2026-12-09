import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langhelper_app/breakdown/links.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_server.dart';
import '../flashcards/flashcards_test.dart' show address, tap;

/// The pairs of test/api/fixtures/match.json: the study phrase and its
/// English.
const pairs = [
  ('Pijem kavu.', 'I drink coffee.'),
  ('Dobar dan.', 'Good day.'),
  ('Kako si?', 'How are you?'),
  ('Hvala lijepa.', 'Thank you very much.'),
  ('Gdje je kolodvor?', 'Where is the station?'),
];

/// Show the app and open the Match tab.
Future<void> openMatch(WidgetTester tester, FakeServer server) async {
  await tester.binding.setSurfaceSize(const Size(900, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(appOn(server));
  await tester.pumpAndSettle();
  await tap(tester, find.widgetWithText(Tab, 'Match'));
}

Future<void> pair(WidgetTester tester, String first, String second) async {
  await tap(tester, find.text(first));
  await tap(tester, find.text(second));
}

/// The curves of the pairs.
List<LinkLine> lines(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<LinkPainter>()
    .single
    .lines;

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('the last pair shows the result', (tester) async {
    final server = FakeServer();
    await openMatch(tester, server);
    expect(address(tester), '/match');
    expect(server.matchQueries.single, {'language': 'hr', 'kind': 'phrases'});
    // The first round is of a language with a deck.
    expect(find.text('Language:'), findsOne);
    expect(find.text('Croatian'), findsOne);
    // The study language is in the first column.
    expect(
      tester.getCenter(find.text('Pijem kavu.')).dx,
      lessThan(tester.getCenter(find.text('I drink coffee.')).dx),
    );

    for (final (study, english) in pairs.take(3)) {
      await pair(tester, study, english);
    }
    // The other way round: the English first.
    await pair(tester, pairs[4].$2, pairs[3].$1);
    expect(find.text('3 of 5 right'), findsNothing);
    await pair(tester, pairs[4].$1, pairs[3].$2);

    expect(find.text('3 of 5 right'), findsOne);
    expect(find.text('Check'), findsNothing);
    // A dashed curve for each wrong pair.
    expect(lines(tester).map((line) => line.guess), [
      false,
      false,
      false,
      true,
      true,
    ]);
    expect(find.byIcon(Icons.check), findsNWidgets(3));
    expect(find.byIcon(Icons.close), findsNWidgets(2));
    // The number of the pair on both cards.
    expect(find.text('4. Hvala lijepa.'), findsOne);
    expect(find.text('4. Thank you very much.'), findsOne);
  });

  testWidgets('Check before the last pair, and a new round', (tester) async {
    final server = FakeServer();
    await openMatch(tester, server);
    await pair(tester, pairs[0].$1, pairs[1].$2);
    // A phrase has one partner: the new pair replaces the old one.
    await pair(tester, pairs[0].$1, pairs[0].$2);
    await pair(tester, pairs[1].$1, pairs[1].$2);
    expect(lines(tester), hasLength(2));
    // The curve leaves the first card to the side.
    final line = lines(tester).first;
    expect(line.from.dx, lessThan(line.to.dx));

    await tap(tester, find.text('Check'));
    expect(find.text('2 of 5 right'), findsOne);
    expect(find.byIcon(Icons.close), findsNWidgets(3));

    // Each study language is in the list, also one with no deck.
    await tap(tester, find.text('Croatian'));
    await tap(tester, find.text('German').last);
    expect(server.matchQueries.last, {'language': 'de', 'kind': 'phrases'});
    expect(find.text('2 of 5 right'), findsNothing);
    // The columns swap with each round.
    expect(
      tester.getCenter(find.text('I drink coffee.')).dx,
      lessThan(tester.getCenter(find.text('Pijem kavu.')).dx),
    );

    // Single words in place of phrases.
    await tap(tester, find.text('Words'));
    expect(server.matchQueries.last, {'language': 'de', 'kind': 'words'});

    // A new round keeps the language and the kind.
    await tap(tester, find.text('Check'));
    await tap(tester, find.text('New round'));
    expect(server.matchQueries, hasLength(4));
    expect(server.matchQueries.last, {'language': 'de', 'kind': 'words'});
  });
}
