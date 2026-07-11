import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'screens/home_shell.dart';
import 'screens/program_settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProgressHubApp());
}

class ProgressHubApp extends StatefulWidget {
  const ProgressHubApp({super.key});
  @override
  State<ProgressHubApp> createState() => _ProgressHubAppState();
}

class _ProgressHubAppState extends State<ProgressHubApp> {
  final AppState appState = AppState();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    appState.load().then((_) => setState(() => _loading = false));
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final accent = state.accentColor;
          return MaterialApp(
            title: '110 → 80 kg — Progress Hub',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0A0D12),
              colorScheme: ColorScheme.fromSeed(
                seedColor: accent,
                brightness: Brightness.dark,
              ).copyWith(
                primary: accent,
                surface: const Color(0xFF10141B),
              ),
              // Inter: sans modern, netral & sangat mudah dibaca di ukuran
              // kecil — dipakai untuk semua teks UI (mirip nuansa font pada
              // Komoot/Strava/Whoop). Angka statistik besar pakai Sora lewat
              // AppFonts.stat() supaya terasa lebih tegas & "sport-tech".
              textTheme: GoogleFonts.interTextTheme(
                ThemeData(brightness: Brightness.dark).textTheme,
              ),
              navigationBarTheme: NavigationBarThemeData(
                labelTextStyle: MaterialStateProperty.resolveWith((states) {
                  final selected = states.contains(MaterialState.selected);
                  return GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF8B97A8),
                  );
                }),
              ),
            ),
            home: _loading
                ? const Scaffold(
                    backgroundColor: Color(0xFF0A0D12),
                    body: Center(child: CircularProgressIndicator()),
                  )
                : (state.hasCompletedSetup
                    ? const HomeShell()
                    : const ProgramSettingsScreen(isOnboarding: true)),
          );
        },
      ),
    );
  }
}
