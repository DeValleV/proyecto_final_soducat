import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/game_provider.dart';
import 'screens/game_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, GameProvider>(
          create: (_) => GameProvider(),
          update: (_, AuthProvider auth, GameProvider? game) {
            final GameProvider instance = game ?? GameProvider();
            instance.syncPlayer(auth.player);
            return instance;
          },
        ),
      ],
      child: const CatQueensApp(),
    ),
  );
}

class CatQueensApp extends StatelessWidget {
  const CatQueensApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
      routes: <String, WidgetBuilder>{
        AppConstants.routeLogin: (BuildContext context) => const LoginScreen(),
        AppConstants.routeRegister: (BuildContext context) =>
            const RegisterScreen(),
        AppConstants.routeGame: (BuildContext context) => const GameScreen(),
        AppConstants.routeLeaderboard: (BuildContext context) =>
            const LeaderboardScreen(),
      },
    );
  }
}

/// Wrapper reactivo que escucha los cambios de sesión en Firebase Auth
/// y redirige automáticamente entre [LoginScreen] y [GameScreen].
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (BuildContext context, AsyncSnapshot<User?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return const GameScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
