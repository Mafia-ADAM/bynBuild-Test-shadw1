import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/game_data.dart';
import 'screens/lobby_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final progress = PlayerProgress();
  await progress.load();

  runApp(ShadowCastleApp(progress: progress));
}

class ShadowCastleApp extends StatelessWidget {
  final PlayerProgress progress;

  const ShadowCastleApp({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'قلعة الظلال',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E0B1A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF8E54E9),
          secondary: Color(0xFFF5B041),
          surface: Color(0xFF1A142D),
        ),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: LobbyScreen(progress: progress),
    );
  }
}
