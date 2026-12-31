import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:terminal_app/main.dart';
import 'package:terminal_app/services/ssh_session_manager.dart';
import 'package:terminal_app/services/storage_service.dart';

void main() {
  testWidgets('Terminal app renders Hosts screen', (WidgetTester tester) async {
    final appState = AppStateProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: appState),
          ChangeNotifierProvider(create: (_) => SshSessionManager()),
        ],
        child: const TerminalApp(),
      ),
    );
    expect(find.text('Terminal'), findsWidgets);
    expect(find.text('New Host'), findsOneWidget);
  });
}
