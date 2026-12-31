import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'services/ssh_session_manager.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppStateProvider();
  await appState.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider(create: (_) => SshSessionManager()),
      ],
      child: const TerminalApp(),
    ),
  );
}

class TerminalApp extends StatelessWidget {
  const TerminalApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final amoled = appState.settings.amoledMode;
    final bg = amoled ? const Color(0xFF000000) : const Color(0xFF0D1117);
    final surface = amoled ? const Color(0xFF0A0A0A) : const Color(0xFF161B22);

    return MaterialApp(
      title: 'Terminal',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF58A6FF),
          secondary: const Color(0xFF3FB950),
          surface: surface,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: surface,
          foregroundColor: const Color(0xFFE6EDF3),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF30363D)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF30363D)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF58A6FF)),
          ),
        ),
        dialogTheme: DialogThemeData(backgroundColor: surface),
      ),
      home: const HomeScreen(),
    );
  }
}
