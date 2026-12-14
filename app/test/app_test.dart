import 'package:botbotbot/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the app name', (tester) async {
    await tester.pumpWidget(const BotbotbotApp());
    expect(find.text('botbotbot'), findsOneWidget);
  });
}
