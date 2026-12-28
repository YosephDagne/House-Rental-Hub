import 'dart:async';
import 'package:flutter/material.dart';
import '../../home/screens/main_navigation_shell.dart';
import '../controllers/auth_controller.dart';

class SplashScreen extends StatefulWidget {
  final AuthController authController;
  final bool autoNavigate;

  const SplashScreen({
    super.key,
    required this.authController,
    this.autoNavigate = true,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    _animController.forward();

    if (widget.autoNavigate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _navigateImmediately();
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _navigateImmediately() {
    // Restore session silently in the background so startup never blocks
    // on network calls or server auto-discovery timeouts.
    unawaited(widget.authController.checkAuthStatus());

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => MainNavigationShell(
          authController: widget.authController,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Image.asset(
              'assets/images/logo.png',
              width: 112,
              height: 112,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
