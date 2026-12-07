import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/printer_settings.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/auth_state.dart';
import 'widgets/server_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PaperSettings.load();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthState()..boot(),
      child: const RoxyApp(),
    ),
  );
}

final _navKey = GlobalKey<NavigatorState>();

class RoxyApp extends StatelessWidget {
  const RoxyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      builder: (context, child) => CallbackShortcuts(
        bindings: {
          const SingleActivator(
            LogicalKeyboardKey.keyR,
            control: true,
            shift: true,
          ): () {
            final ctx = _navKey.currentContext;
            if (ctx != null) showServerDialog(ctx);
          },
        },
        child: Focus(autofocus: true, child: child ?? const SizedBox()),
      ),
      title: 'Roxy Cell POS',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Consumer<AuthState>(
        builder: (context, auth, _) {
          if (auth.booting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          // Key per user: pindah akun = shell baru, state bersih.
          return auth.loggedIn
              ? HomeShell(key: ValueKey(auth.user!.id))
              : const LoginScreen();
        },
      ),
    );
  }
}
