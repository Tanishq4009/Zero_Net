import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/Teacher/teacher_dashboard.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() =>
      _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  // MATRIX THEME COLORS
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  // --- LOGIC: AUTO LOGIN CHECK ---
  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    String? role = prefs.getString('user_role');
    String? name = prefs.getString('user_name');

    if (role != null && name != null) {
      if (!mounted) return;
      // Agar data mil gaya toh seedha bhej do dashboard pe
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => role == 'teacher'
              ? const TeacherDashboard()
              : const StudentDashboard(),
        ),
      );
    }
  }

  // --- LOGIC: LOGIN POPUP ---
  void _showLoginSheet(String role) {
    final nameController = TextEditingController();
    final idController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.of(context).viewInsets.bottom + 30,
          left: 24,
          right: 24,
          top: 30,
        ),
        decoration: BoxDecoration(
          color: surfaceDark,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(35),
          ),
          border: Border.all(
            color: emeraldGreen.withOpacity(0.1),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "INITIALIZE ${role.toUpperCase()} NODE",
              style: TextStyle(
                color: emeraldGreen,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
            _buildTextField(
              nameController,
              "Full Name",
              Icons.person_rounded,
            ),
            const SizedBox(height: 15),
            _buildTextField(
              idController,
              role == 'teacher'
                  ? "Admin ID"
                  : "Roll Number / Student ID",
              Icons.badge_rounded,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty &&
                    idController.text.isNotEmpty) {
                  // SAVE DATA TO SHARED PREFERENCES
                  final prefs =
                      await SharedPreferences.getInstance();
                  await prefs.setString('user_role', role);
                  await prefs.setString(
                    'user_name',
                    nameController.text.trim(),
                  );
                  await prefs.setString(
                    'user_id',
                    idController.text.trim(),
                  );

                  if (!context.mounted) return;
                  Navigator.pop(context); // Close sheet
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) =>
                          role == 'teacher'
                          ? const TeacherDashboard()
                          : const StudentDashboard(),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: emeraldGreen,
                foregroundColor: bgDark,
                minimumSize: const Size(
                  double.infinity,
                  60,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text(
                "ESTABLISH UPLINK",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    IconData icon,
  ) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        prefixIcon: Icon(
          icon,
          color: emeraldGreen,
          size: 20,
        ),
        filled: true,
        fillColor: bgDark.withOpacity(0.5),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: emeraldGreen),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24.0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Container
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: emeraldGreen.withOpacity(0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: emeraldGreen.withOpacity(0.2),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/Logo ZeroNet.png',
                  height: 80,
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Welcome',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
              const Text(
                'Choose your role to continue',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white60,
                ),
              ),
              const SizedBox(height: 50),

              // Teacher Card
              _RoleCard(
                title: 'Teacher',
                subtitle:
                    'Create lessons, host quizzes & manage',
                icon: Icons.admin_panel_settings_outlined,
                iconColor: bgDark,
                iconBgColor: const Color(0xFF3B82F6),
                onTap: () => _showLoginSheet('teacher'),
              ),

              const SizedBox(height: 20),

              // Student Card
              _RoleCard(
                title: 'Student',
                subtitle:
                    'Join quizzes, view lessons & learn',
                icon: Icons.school_outlined,
                iconColor: bgDark,
                iconBgColor: emeraldGreen,
                onTap: () => _showLoginSheet('student'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Custom Role Card Helper
class _RoleCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color iconColor, iconBgColor;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withOpacity(0.05),
          ),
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
