import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/strings.dart';

/// SplashScreen - Simple splash screen with auto navigation
class SplashScreen extends StatefulWidget {
  final VoidCallback? onComplete;

  const SplashScreen({super.key, this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    // Navigate after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        widget.onComplete?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E88E5),
              Color(0xFF0D47A1),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'SỔ',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 56,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 4,
                  ),
                ),
                const Text(
                  'GIAO',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 56,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 4,
                  ),
                ),
                const Text(
                  'HÀNG',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 56,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 40),
                // Simple motorbike icon using built-in icon
                const Icon(
                  Icons.two_wheeler,
                  size: 80,
                  color: AppColors.white,
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Text(
                    AppStrings.copyright,
                    style: TextStyle(
                      color: AppColors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
