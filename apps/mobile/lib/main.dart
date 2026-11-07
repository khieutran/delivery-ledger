import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/strings.dart';
import 'data/local/database_service.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/screens/delivery/delivery_viewmodel.dart';
import 'presentation/screens/income/income_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  await DatabaseService.instance.initialize();
  
  runApp(const SoGiaoHangApp());
}

class SoGiaoHangApp extends StatelessWidget {
  const SoGiaoHangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DeliveryViewModel(),
        ),
        ChangeNotifierProvider(
          create: (_) => IncomeViewModel(),
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const _AppRouter(),
      ),
    );
  }
}

/// Handles routing from splash to home
class _AppRouter extends StatefulWidget {
  const _AppRouter();

  @override
  State<_AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<_AppRouter> {
  bool _showHome = false;

  @override
  Widget build(BuildContext context) {
    if (_showHome) {
      return const HomeScreen();
    }

    return SplashScreen(
      onComplete: () {
        setState(() {
          _showHome = true;
        });
      },
    );
  }
}
