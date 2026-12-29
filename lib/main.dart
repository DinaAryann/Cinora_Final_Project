import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'services/app_settings.dart';
import 'services/auth_service.dart';
import 'services/game_stats.dart';
import 'services/l10n.dart';
import 'services/theme_controller.dart';
import 'services/user_data.dart';
import 'services/user_session.dart';
import 'theme.dart';
import 'screens/role_router.dart';
import 'services/admin_data.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'server_config.dart';
import 'services/cinema_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  await ThemeController.instance.load();
  await L10n.instance.load();
  await GameStats.instance.load();
  await AuthService.instance.restoreSession(); // who is signed in?
  await UserData.instance.load();              // that person's data
  await AppSettings.instance.load();
  await CinemaData.load();

    await AdminData.instance.load();
  runApp(const CinoraApp());
}

class CinoraApp extends StatelessWidget {
  const CinoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ThemeController.instance, L10n.instance]),
      builder: (context, _) => MaterialApp(
        title: 'Cinora',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeController.instance.mode,
        builder: (context, child) => Directionality(
          textDirection:
              L10n.instance.isKurdish ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
                home: UserSession.email.isNotEmpty
            ? homeForSession()
            : const SplashScreen(),
      ),
    );
  }
}