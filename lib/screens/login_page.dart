import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  static const Color mayanoOrange = Color(0xFFFF9800);
  static const Color mayanoOrangeDark = Color(0xFFF57C00);

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✅ ICON APLIKASI
              Image.asset(
                'assets/icon/app_icon.png',
                width: 170,
                height: 170,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: 20),

              // ✅ JUDUL APLIKASI (ORANGE MAYANO)
              const Text(
                "𝐌𝐚𝐲𝐚𝐂𝐡𝐚𝐭",
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: mayanoOrange, // 🔥 ORANGE
                ),
              ),

              const SizedBox(height: 6),

              Text(
                "Simple & Friendly Chat App",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black.withOpacity(0.55),
                ),
              ),

              const SizedBox(height: 44),

              // ✅ TOMBOL LOGIN (ORANGE)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    await authService.signInWithGoogle();
                  },
                  icon: const Icon(Icons.login, color: Colors.white),
                  label: const Text(
                    "Sign in with Google",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: mayanoOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ).copyWith(
                    overlayColor: WidgetStateProperty.all(
                      mayanoOrangeDark.withOpacity(0.2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
