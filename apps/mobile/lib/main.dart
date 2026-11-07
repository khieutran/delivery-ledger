import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/strings.dart';
import 'data/local/database_service.dart';
import 'features/auth/presentation/widgets/auth_gate.dart';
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
  
  final session = SessionController(
    api: HttpApiClient(baseUrl: ApiConfig.resolve()),
    store: SecureSessionStore(),
    app: 'COURIER_APP',
  )..start();

  runApp(SoGiaoHangApp(session: session));
}

class SoGiaoHangApp extends StatelessWidget {
  const SoGiaoHangApp({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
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
      return AuthGate(
        controller: context.read<SessionController>(),
        child: const HomeScreen(),
      );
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
