import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/quiz_screen.dart';
import 'package:zero_net_final/Student/settings.dart';
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/Student/sync_status.dart';
import 'package:zero_net_final/result_database.dart';

class MyProgressScreen extends StatefulWidget {
  const MyProgressScreen({super.key});

  @override
  State<MyProgressScreen> createState() =>
      _MyProgressScreenState();
}

class _MyProgressScreenState
    extends State<MyProgressScreen> {
  String _selectedSubject = "ALL"; // Default Filter
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: FETCH DATA ---
  Future<List<Map<String, dynamic>>> _fetchData() async {
    final prefs = await SharedPreferences.getInstance();
    String id = prefs.getString('user_id') ?? "";
    return await ResultDatabase.instance
        .getPublishedResults(id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: bgDark,
            body: Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState();
        }

        List<Map<String, dynamic>> allResults =
            snapshot.data!;

        // 1. Extract Unique Subjects for Filter Bar
        Set<String> subjects = {"ALL"};
        for (var r in allResults) {
          if (r['subject'] != null)
            subjects.add(r['subject']);
        }

        // 2. Filter list based on selection
        List<Map<String, dynamic>> filteredResults =
            _selectedSubject == "ALL"
            ? allResults
            : allResults
                  .where(
                    (r) => r['subject'] == _selectedSubject,
                  )
                  .toList();

        // 3. Calculate Global Stats
        int totalQuizzes = allResults.length;
        double avgScore = allResults.isEmpty
            ? 0
            : (allResults.fold(
                        0.0,
                        (sum, item) =>
                            sum +
                            (item['total_marks'] as int),
                      ) /
                      allResults.fold(
                        0.0,
                        (sum, item) =>
                            sum +
                            (item['max_marks'] as int),
                      )) *
                  100;

        return Scaffold(
          backgroundColor: bgDark,
          appBar: _buildAppBar(context),
          body: Column(
            children: [
              // --- TOP PERFORMANCE HUD ---
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  24,
                  10,
                  24,
                  25,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        totalQuizzes.toString().padLeft(
                          2,
                          '0',
                        ),
                        "QUIZZES",
                        emeraldGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        "${avgScore.toStringAsFixed(1)}%",
                        "AVG SCORE",
                        const Color(0xFF3B82F6),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTrophyCard(
                        avgScore >= 80,
                      ),
                    ),
                  ],
                ),
              ),

              // --- 🔥 DYNAMIC SUBJECT FILTER BAR ---
              _buildFilterBar(subjects.toList()),

              // --- FILTERED RESULTS LIST ---
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: filteredResults.length,
                  itemBuilder: (context, index) {
                    var res = filteredResults[index];
                    int tMarks = res['total_marks'] ?? 0;
                    int mMarks = res['max_marks'] ?? 10;
                    int pct = mMarks == 0
                        ? 0
                        : ((tMarks / mMarks) * 100).toInt();

                    return Column(
                      children: [
                        _buildQuizItem(
                          res['quiz_title'] ??
                              "Untitled Quiz",
                          "${res['subject'] ?? 'General'} · ${res['submission_time']?.toString().substring(0, 10) ?? ''}",
                          "$tMarks/$mMarks",
                          "$pct%",
                          pct >= 75
                              ? emeraldGreen
                              : (pct >= 40
                                    ? Colors.orange
                                    : Colors.redAccent),
                        ),
                        if (index !=
                            filteredResults.length - 1)
                          _buildDivider(),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      leadingWidth: 70,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: surfaceDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: emeraldGreen.withOpacity(0.2),
              ),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: emeraldGreen,
              size: 18,
            ),
          ),
        ),
      ),
      title: const Text(
        "Performance Terminal",
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildFilterBar(List<String> subjects) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          bool isSelected =
              _selectedSubject == subjects[index];
          return GestureDetector(
            onTap: () => setState(
              () => _selectedSubject = subjects[index],
            ),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? emeraldGreen
                    : surfaceDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? emeraldGreen
                      : Colors.white10,
                ),
              ),
              child: Text(
                subjects[index].toUpperCase(),
                style: TextStyle(
                  color: isSelected
                      ? bgDark
                      : Colors.white38,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    Color color,
  ) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              color: Colors.white38,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophyCard(bool isActive) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? emeraldGreen.withOpacity(0.2)
              : Colors.white10,
        ),
      ),
      child: Icon(
        isActive
            ? Icons.emoji_events_rounded
            : Icons.lock_outline_rounded,
        color: isActive ? emeraldGreen : Colors.white10,
        size: 28,
      ),
    );
  }

  Widget _buildQuizItem(
    String title,
    String sub,
    String score,
    String pct,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          height: 45,
          width: 45,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withOpacity(0.2),
            ),
          ),
          child: Center(
            child: Text(
              score,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.white30,
                ),
              ),
            ],
          ),
        ),
        Text(
          pct,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() => Divider(
    height: 30,
    color: Colors.white.withOpacity(0.05),
  );

  Widget _buildEmptyState() {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: _buildAppBar(context),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 80,
              color: emeraldGreen.withOpacity(0.1),
            ),
            const Text(
              "NO ARCHIVED DATA",
              style: TextStyle(
                color: Colors.white24,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Sync published results to view metrics.",
              style: TextStyle(
                color: Colors.white10,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.05),
            width: 1,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: 3,
        onTap: (index) {
          if (index == 0)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const StudentDashboard(),
              ),
            );
          if (index == 1)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const LessonLibrary(),
              ),
            );
          if (index == 2)
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const JoinQuizScreen(),
              ),
            );
          if (index == 4)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const SettingsScreen(),
              ),
            );
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: bgDark,
        selectedItemColor: emeraldGreen,
        unselectedItemColor: Colors.white24,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Terminal',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.book_rounded),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: emeraldGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bolt_rounded,
                color: bgDark,
                size: 20,
              ),
            ),
            label: '',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.analytics_rounded),
            label: 'Stats',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
