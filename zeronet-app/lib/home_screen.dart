import 'package:flutter/material.dart';
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/Teacher/teacher_dashboard.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  // Dark Theme Colors
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark, // Midnight Blue Background
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 24.0,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Top Icon Container (Modern Dark Look)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                // LIGHT COLOR ADDED HERE
                color: Colors.white.withOpacity(
                  0.9,
                ), // 90% White taaki Dark Blue logo chamke
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: emeraldGreen.withOpacity(
                    0.5,
                  ), // Thoda solid green border
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: emeraldGreen.withOpacity(
                      0.2,
                    ), // Neon glow thoda badha diya
                    blurRadius: 30,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/Logo ZeroNet.png',
                height: 80,
                // Logo agar dark blue hai toh is light background par killer lagega
              ),
            ),
            const SizedBox(height: 40),

            const Text(
              'Welcome',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white, // White Text
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Choose your role to continue',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white60, // Dimmed Text
              ),
            ),
            const SizedBox(height: 50),

            // Teacher Role Card
            _RoleCard(
              title: 'Teacher',
              subtitle:
                  'Create lessons, host quizzes & manage',
              icon: Icons.admin_panel_settings_outlined,
              iconColor: bgDark,
              iconBgColor: const Color(
                0xFF3B82F6,
              ), // Neon Blue for Teacher
              borderColor: Colors.white.withOpacity(0.05),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        const TeacherDashboard(),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Student Role Card
            _RoleCard(
              title: 'Student',
              subtitle:
                  'Join quizzes, view lessons & learn',
              icon: Icons.school_outlined,
              iconColor: bgDark,
              iconBgColor:
                  emeraldGreen, // Neon Green for Student
              borderColor: Colors.white.withOpacity(0.05),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        const StudentDashboard(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color iconColor, iconBgColor, borderColor;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B), // Slate Surface
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon Background
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: iconBgColor.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white38,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white24,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
