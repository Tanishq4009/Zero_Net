import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // NAYA IMPORT
import 'package:shared_preferences/shared_preferences.dart'; // NAYA IMPORT
import 'package:zero_net_final/content_database.dart';
import 'dart:io';

class SyncStatusScreen extends StatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  State<SyncStatusScreen> createState() =>
      _SyncStatusScreenState();
}

class _SyncStatusScreenState
    extends State<SyncStatusScreen> {
  bool _isSyncing = false;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance; // Firestore Instance

  // Theme Palette
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color pendingOrange = const Color(0xFFF59E0B);

  // --- LOGIC: INTERNET CHECK ---
  Future<bool> _checkInternet() async {
    try {
      final List<ConnectivityResult> connectivityResult =
          await (Connectivity().checkConnectivity());
      if (connectivityResult.contains(
        ConnectivityResult.none,
      ))
        return false;

      // Ping google to verify actual internet access
      final result = await InternetAddress.lookup(
        'google.com',
      );
      return result.isNotEmpty &&
          result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // --- LOGIC: FIREBASE SYNC PROCESS ---
  Future<void> _startSyncProcess() async {
    bool hasNet = await _checkInternet();
    if (!hasNet) {
      _showSnack(
        "UPLINK ERROR: No active internet connection!",
        Colors.redAccent,
      );
      return;
    }

    setState(() => _isSyncing = true);

    try {
      // 1. Fetch pending lessons from local SQLite
      final pendingItems = await ContentDatabase.instance
          .getUnsyncedData();

      if (pendingItems.isEmpty) {
        _showSnack(
          "All nodes are already archived in cloud.",
          Colors.white38,
        );
      } else {
        final prefs = await SharedPreferences.getInstance();
        String teacherId =
            prefs.getString('user_id') ?? "UNKNOWN_TEACHER";

        int successCount = 0;

        for (var item in pendingItems) {
          final dynamic rawId = item['content_id'];
          if (rawId != null) {
            int cId = int.parse(rawId.toString());

            // 2. FIREBASE UPLOAD LOGIC
            // Hum 'lessons' collection mein data bhej rahe hain
            await _firestore
                .collection('lessons')
                .doc("LID_$cId")
                .set({
                  'lesson_id': cId,
                  'teacher_id': teacherId,
                  'title': item['title'],
                  'content_type': item['content_type'],
                  'content_data':
                      item['content_data'], // PDF URL, Video URL or Text
                  'sync_time': FieldValue.serverTimestamp(),
                });

            // 3. Update local SQLite status to 'Synced' (1)
            await ContentDatabase.instance.updateSyncStatus(
              cId,
            );
            successCount++;
          }
        }

        _showSnack(
          "SYNC COMPLETE: $successCount lessons secured to cloud.",
          emeraldGreen,
        );
        setState(() {}); // Refresh UI list
      }
    } catch (e) {
      _showSnack("CLOUD FAULT: $e", Colors.redAccent);
      debugPrint("Sync Error: $e");
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Sync Hub',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ContentDatabase.instance
            .getAllLessonsWithContent(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            );
          }

          final allData = snapshot.data!;
          final pending = allData
              .where((i) => i['sync_status'] == 0)
              .toList();
          final synced = allData
              .where((i) => i['sync_status'] == 1)
              .toList();

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildConnectivityCard(pending.length),
                    const SizedBox(height: 32),
                    _buildSection(
                      'PENDING QUEUE',
                      pending,
                      true,
                    ),
                    const SizedBox(height: 32),
                    _buildSection(
                      'SYNCED ARCHIVE',
                      synced,
                      false,
                    ),
                  ],
                ),
              ),
              _buildSyncButton(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSyncButton() => Padding(
    padding: const EdgeInsets.all(24),
    child: ElevatedButton(
      onPressed: _isSyncing ? null : _startSyncProcess,
      style: ElevatedButton.styleFrom(
        backgroundColor: emeraldGreen,
        foregroundColor: bgDark,
        disabledBackgroundColor: surfaceDark,
        minimumSize: const Size(double.infinity, 60),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 8,
      ),
      child: _isSyncing
          ? const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                color: Color(0xFF0F172A),
                strokeWidth: 3,
              ),
            )
          : const Text(
              'INITIALIZE CLOUD SYNC',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
    ),
  );

  Widget _buildSection(
    String title,
    List<Map<String, dynamic>> items,
    bool isPending,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: isPending ? pendingOrange : emeraldGreen,
          letterSpacing: 2,
        ),
      ),
      const SizedBox(height: 16),
      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            "No items found",
            style: TextStyle(
              color: Colors.white24,
              fontSize: 13,
            ),
          ),
        ),
      ...items.map(
        (i) => _buildSyncItem(
          i['title'],
          isPending
              ? i['content_type'].toString().toUpperCase()
              : 'CLOUD SECURE',
          isPending,
        ),
      ),
    ],
  );

  Widget _buildSyncItem(
    String t,
    String info,
    bool p,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: Colors.white.withOpacity(0.05),
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: p ? pendingOrange : emeraldGreen,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (p ? pendingOrange : emeraldGreen)
                    .withOpacity(0.4),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                info,
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        Icon(
          p
              ? Icons.cloud_upload_outlined
              : Icons.check_circle_outline_rounded,
          color: p ? pendingOrange : emeraldGreen,
          size: 20,
        ),
      ],
    ),
  );

  Widget _buildConnectivityCard(int count) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [surfaceDark, surfaceDark.withOpacity(0.8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: (count > 0 ? pendingOrange : emeraldGreen)
            .withOpacity(0.2),
      ),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                (count > 0 ? pendingOrange : emeraldGreen)
                    .withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            count > 0
                ? Icons.cloud_off_rounded
                : Icons.cloud_done_rounded,
            color: count > 0 ? pendingOrange : emeraldGreen,
            size: 32,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count > 0
                    ? 'Sync Required'
                    : 'Database Synced',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count > 0
                    ? '$count items awaiting upload'
                    : 'All local lessons are secured in cloud',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
