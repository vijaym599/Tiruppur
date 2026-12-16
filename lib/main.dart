import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/repositories.dart';
import 'data/repositories/session_store.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/app_shell.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState(
    auth: AuthRepository(),
    sessionStore: SessionStore(),
  );
  await appState.initialize();
  runApp(TiruppurApp(appState: appState));
}

class TiruppurApp extends StatelessWidget {
  final AppState appState;
  const TiruppurApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: appState,
      child: Consumer<AppState>(
        builder: (context, app, _) {
          return MaterialApp(
            title: 'Tiruppur Line Manager',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: app.themeMode,
            locale: app.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: app.isLoggedIn ? const AppShell() : const LoginScreen(),
          );
        },
      ),
    );
  }
}
