import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';

class _AppConfig {
  const _AppConfig._();

  static const appTitle = 'Open-Close App';
  static const loginRoute = '/login';
  static const homeRoute = '/home';
  static const seedColor = Colors.deepPurple;
  static const preferredOrientations = [DeviceOrientation.portraitUp];
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(_AppConfig.preferredOrientations);

  final token = await AuthService.getToken();
  final isLoggedIn = token != null;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _AppConfig.appTitle,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _AppConfig.seedColor),
        useMaterial3: true,
      ),
      initialRoute: isLoggedIn ? _AppConfig.homeRoute : _AppConfig.loginRoute,
      routes: {
        _AppConfig.loginRoute: (context) => const LoginScreen(),
        _AppConfig.homeRoute: (context) => const HomeScreen(),
      },
    );
  }
}
