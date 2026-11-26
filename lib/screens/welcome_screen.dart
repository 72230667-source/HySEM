import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFEDF4F7);
  static const Color muted = Color(0xFF526780);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final cardHeight = screenHeight * 0.40;

            return Stack(
              children: [
                // Background
                const Positioned.fill(child: ColoredBox(color: background)),

                // HySEM branding
                Positioned(
                  top: screenHeight * 0.015,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 37,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -1.5,
                          ),
                          children: [
                            TextSpan(
                              text: 'Hy',
                              style: TextStyle(color: navy),
                            ),
                            TextSpan(
                              text: 'SEM',
                              style: TextStyle(color: teal),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'INTELLIGENT ENERGY. EVERY DAY.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.5,
                          color: navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                // Centered, vertically enlarged energy illustration
                Positioned(
                  top: screenHeight * 0.09,
                  left: 0,
                  right: 0,
                  bottom: cardHeight - 10,
                  child: ClipRect(
                    child: Transform.scale(
                      scaleX: 1.0,
                      scaleY: 1.25,
                      child: Image.asset(
                        'assets/images/hysem_energy_illustration_cropped.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                      ),
                    ),
                  ),
                ),

                // Bottom welcome card
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: cardHeight,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(36),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x180D365D),
                          blurRadius: 24,
                          offset: Offset(0, -6),
                        ),
                      ],
                    ),

                    // Welcome card content
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Welcome heading
                        const Text(
                          'Welcome to HySEM',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: navy,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Description
                        const Text(
                          'Manage your home energy with ease. '
                          'Monitor solar power, battery levels, and '
                          'electricity consumption in one place.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: muted,
                          ),
                        ),

                        const Spacer(),

                        // Create Account button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignupScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: navy,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shadowColor: navy.withValues(alpha: 0.20),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Create Account',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Login button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                              // Login navigation will be added later.
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: navy,
                              side: const BorderSide(color: navy, width: 1.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Footer
                        const Text(
                          'HYBRID SMART ENERGY MANAGEMENT',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 1.1,
                            color: Color(0xFF526780),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
