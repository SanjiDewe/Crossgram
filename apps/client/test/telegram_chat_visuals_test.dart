import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sanovabase_client/src/features/chat/presentation/telegram_chat_background.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_message_bubble_surface.dart';

void main() {
  test('background specs compare by visual state, not object identity', () {
    const first = TelegramChatBackgroundSpec.unigramLightFallback();
    const second = TelegramChatBackgroundSpec.unigramLightFallback();

    expect(first, second);
    expect(first.hashCode, second.hashCode);
  });

  testWidgets('message surface renders incoming and outgoing content', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TelegramMessageBubbleSurface(
                constraints: BoxConstraints(maxWidth: 240),
                margin: EdgeInsets.zero,
                padding: EdgeInsets.all(8),
                isOutgoing: false,
                isSelected: false,
                isBareMedia: false,
                child: Text('incoming'),
              ),
              TelegramMessageBubbleSurface(
                constraints: BoxConstraints(maxWidth: 240),
                margin: EdgeInsets.zero,
                padding: EdgeInsets.all(8),
                isOutgoing: true,
                isSelected: true,
                isBareMedia: false,
                child: Text('outgoing'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('incoming'), findsOneWidget);
    expect(find.text('outgoing'), findsOneWidget);
    expect(find.byType(PhysicalShape), findsNWidgets(2));
  });
}
