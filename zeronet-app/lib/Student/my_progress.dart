import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/result_database.dart'; // Apna DB path check kar lena

class MyProgressScreen extends StatelessWidget {
  const MyProgressScreen({super.key});

  // --- LOGIC: FETCH DATA DYNAMICALLY ---
  Future<List<Map<String, dynamic>>>
  _getStudentIdAndFetchResults() async {
    final prefs = await SharedPreferences.getInstance();
    String id = prefs.getString('user_id') ?? "";
    // Sirf published results fetch honge
    return await ResultDatabase.instance
        .getPublishedResults(id);
  }

  @override
  Widget build(BuildContext context) {
    // MATRIX THEME PALETTE
    const Color bgDark = Color(0xFF0F172A);
    const Color surfaceDark = Color(0xFF1E293B);
    const Color emeraldGreen = Color(0xFF10B981);

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getStudentIdAndFetchResults(),
      builder: (context, snapshot) {
        // 1. Loading State
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: bgDark,
            body: Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            ),
          );
        }

        // 2. Error or Empty State
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState(
            bgDark,
            surfaceDark,
            emeraldGreen,
          );
        }

        // 3. Success State (Data Received)
        var results = snapshot.data!;

        // --- DYNAMIC CALCULATIONS ---
        int totalQuizzes = results.length;

        // Calculate total marks and max marks for all quizzes
        int totalScored = results.fold(
          0,
          (sum, item) => sum + (item['total_marks'] as int),
        );
        int totalPossible = results.fold(
          0,
          (sum, item) => sum + (item['max_marks'] as int),
        );

        double avgScore = totalPossible == 0
            ? 0
            : (totalScored / totalPossible) * 100;

        return Scaffold(
          backgroundColor: bgDark,
          appBar: AppBar(
            backgroundColor: bgDark,
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 70,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: emeraldGreen.withOpacity(0.2),
                  ),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: emeraldGreen,
                    size: 18,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            title: const Text(
              "Performance Terminal",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Stats Row (Cyber Analytics Style)
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        totalQuizzes.toString().padLeft(
                          2,
                          '0',
                        ),
                        "QUIZZES",
                        emeraldGreen,
                        surfaceDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        "${avgScore.toStringAsFixed(1)}%",
                        "AVG SCORE",
                        const Color(
                          0xFF3B82F6,
                        ), // Neon Blue
                        surfaceDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTrophyCard(
                        surfaceDark,
                        emeraldGreen,
                        avgScore >=
                            80, // Show active trophy if score > 80%
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                // Section Label
                Text(
                  "HISTORICAL DATA NODES",
                  style: TextStyle(
                    color: emeraldGreen.withOpacity(0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 16),

                // Quiz List Container (Slate Surface)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: surfaceDark,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.05),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(
                          0.2,
                        ),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: results.asMap().entries.map((
                      entry,
                    ) {
                      int idx = entry.key;
                      var res = entry.value;

                      // Individual Percent Calculation
                      int tMarks = res['total_marks'] ?? 0;
                      int mMarks = res['max_marks'] ?? 10;
                      int pct = ((tMarks / mMarks) * 100)
                          .toInt();

                      return Column(
                        children: [
                          _buildQuizItem(
                            res['quiz_title'] ??
                                "Untitled Quiz",
                            "${res['subject'] ?? 'General'} · ${res['submission_time'].toString().substring(0, 10)}",
                            "$tMarks/$mMarks",
                            "$pct%",
                            pct >= 75
                                ? emeraldGreen
                                : (pct >= 40
                                      ? Colors.orange
                                      : Colors.redAccent),
                          ),
                          if (idx != results.length - 1)
                            _buildDivider(),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- HELPER UI METHODS ---

  Widget _buildStatCard(
    String value,
    String label,
    Color color,
    Color surface,
  ) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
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
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: color,
              shadows: [
                Shadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white38,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophyCard(
    Color surface,
    Color emerald,
    bool isActive,
  ) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isActive
              ? emerald.withOpacity(0.2)
              : Colors.white10,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isActive
                ? Icons.emoji_events_rounded
                : Icons.lock_outline_rounded,
            color: isActive ? emerald : Colors.white10,
            size: 30,
          ),
          const SizedBox(height: 6),
          Text(
            isActive ? "ELITE" : "LOCKED",
            style: TextStyle(
              fontSize: 9,
              color: isActive
                  ? Colors.white70
                  : Colors.white10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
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
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11,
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
              fontSize: 15,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() => Divider(
    height: 32,
    thickness: 1,
    color: Colors.white.withOpacity(0.03),
  );

  Widget _buildEmptyState(
    Color bg,
    Color surface,
    Color emerald,
  ) {
    return Scaffold(
      backgroundColor: bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 80,
              color: emerald.withOpacity(0.1),
            ),
            const SizedBox(height: 20),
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
              "Results will sync once host publishes evaluation.",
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
}
