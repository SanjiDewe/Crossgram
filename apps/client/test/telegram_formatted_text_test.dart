import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_formatted_text.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  testWidgets('renders formatting and link entities over the original text', (
    WidgetTester tester,
  ) async {
    const text = 'Bold and link';
    const entities = [
      TelegramTextEntity(
        offset: 0,
        length: 4,
        kind: TelegramTextEntityKind.bold,
        typeName: 'textEntityTypeBold',
      ),
      TelegramTextEntity(
        offset: 9,
        length: 4,
        kind: TelegramTextEntityKind.textUrl,
        typeName: 'textEntityTypeTextUrl',
        argument: 'https://example.com',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TelegramFormattedText(text: text, entities: entities),
        ),
      ),
    );

    final selectable = tester.widget<SelectableText>(
      find.byType(SelectableText),
    );
    final spans = selectable.textSpan!.children!.cast<TextSpan>();
    expect(spans.map((span) => span.text).join(), text);
    expect(spans.first.style?.fontWeight, FontWeight.bold);
    expect(spans.last.style?.decoration, TextDecoration.underline);
    expect(spans.last.recognizer, isNotNull);
  });

  testWidgets('ignores malformed entity ranges without losing message text', (
    WidgetTester tester,
  ) async {
    const text = 'Visible';
    const entities = [
      TelegramTextEntity(
        offset: 5,
        length: 10,
        kind: TelegramTextEntityKind.bold,
        typeName: 'textEntityTypeBold',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TelegramFormattedText(text: text, entities: entities),
        ),
      ),
    );
    expect(find.text(text), findsOneWidget);
  });

  testWidgets('spoiler entity is hidden until tapped', (
    WidgetTester tester,
  ) async {
    const text = 'secret';
    const spoiler = TelegramTextEntity(
      offset: 0,
      length: 6,
      kind: TelegramTextEntityKind.spoiler,
      typeName: 'textEntityTypeSpoiler',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TelegramFormattedText(text: text, entities: [spoiler]),
        ),
      ),
    );
    SelectableText selectable() => tester.widget(find.byType(SelectableText));
    var span = selectable().textSpan!.children!.single as TextSpan;
    expect(span.style?.color, span.style?.backgroundColor);

    await tester.tap(find.byType(SelectableText));
    await tester.pump();
    span = selectable().textSpan!.children!.single as TextSpan;
    expect(span.style?.color, isNot(span.style?.backgroundColor));
  });
}
