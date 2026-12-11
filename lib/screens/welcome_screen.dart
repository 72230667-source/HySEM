import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color forestGreen = Color(0xFF183D32);
  static const Color cream = Color(0xFFF2EBDD);
  static const Color gold = Color(0xFFB89A58);
  static const Color charcoal = Color(0xFF536057);
  static const Color cardColor = Color(0xFFFAF8F1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final cardHeight = screenHeight * 0.43;

            return Stack(
              children: [
                // Background
                const Positioned.fill(child: ColoredBox(color: cream)),

                // HySEM branding
                Positioned(
                  top: screenHeight * 0.035,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -1.5,
                          ),
                          children: [
                            TextSpan(
                              text: 'Hy',
                              style: TextStyle(color: forestGreen),
                            ),
                            TextSpan(
                              text: 'SEM',
                              style: TextStyle(color: gold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'INTELLIGENT ENERGY. EVERY DAY.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.5,
                          color: forestGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Realistic energy flow illustration
                Positioned(
                  top: screenHeight * 0.22,
                  left: 12,
                  right: 12,
                  bottom: cardHeight + 20,
                  child: Center(
                    child: Image.asset(
                      'assets/images/welcome_energy_flow.webp',
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                ),

                // Welcome card
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: cardHeight,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
                    decoration: const BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(34),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 22,
                          offset: Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Welcome to HySEM',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: forestGreen,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Manage your home energy with ease. '
                          'Monitor solar power, battery levels, and '
                          'electricity consumption in one place.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: charcoal,
                          ),
                        ),

                        const Spacer(),

                        // Create Account
                        SizedBox(
                          height: 49,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SignupScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: forestGreen,
                              foregroundColor: Colors.white,
                              elevation: 0,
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

                        const SizedBox(height: 11),

                        // Login
                        SizedBox(
                          height: 49,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: forestGreen,
                              side: const BorderSide(color: gold, width: 1.3),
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

                        const Text(
                          'HYBRID SMART ENERGY MANAGEMENT',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.1,
                            color: charcoal,
                            fontWeight: FontWeight.w600,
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
