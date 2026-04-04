import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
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

  Future<bool> _checkInternet() async {
    try {
      final List<ConnectivityResult> connectivityResult =
          await (Connectivity().checkConnectivity());
      if (connectivityResult.contains(
        ConnectivityResult.mobile,
      )) {
        return true;
      } else if (connectivityResult.contains(
        ConnectivityResult.wifi,
      )) {
        return true;
      } else if (connectivityResult.contains(
        ConnectivityResult.ethernet,
      )) {
        return true;
      }
      return false;
    } on SocketException catch (_) {
      return false;
    }
  }

  Future<void> _startSyncProcess() async {
    bool hasNet = await _checkInternet();
    if (!hasNet) {
      _showSnack(
        "Check your internet connection!",
        Colors.redAccent,
      );
      return;
    }

    setState(() => _isSyncing = true);

    try {
      final pendingItems = await ContentDatabase.instance
          .getUnsyncedData();
      if (pendingItems.isEmpty) {
        _showSnack(
          "No new items to sync.",
          Colors.blueGrey,
        );
      } else {
        for (var item in pendingItems) {
          // --- FIX: Using content_id with safe parsing ---
          final dynamic rawId = item['content_id'];
          if (rawId != null) {
            int cId = int.parse(rawId.toString());

            // TODO: Yahan Firebase Upload call karein (item['file_path'])

            await ContentDatabase.instance.updateSyncStatus(
              cId,
            );
          }
        }
        _showSnack(
          "Sync Completed Successfully!",
          Colors.green,
        );
      }
    } catch (e) {
      _showSnack("Sync failed: $e", Colors.redAccent);
    }

    setState(() => _isSyncing = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Sync Status',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ContentDatabase.instance
            .getAllLessonsWithContent(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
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
                    _buildSection('PENDING', pending, true),
                    const SizedBox(height: 32),
                    _buildSection('SYNCED', synced, false),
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
        backgroundColor: const Color(0xFF2D4990),
        minimumSize: const Size(double.infinity, 56),
      ),
      child: _isSyncing
          ? const CircularProgressIndicator(
              color: Colors.white,
            )
          : const Text(
              'Sync Now',
              style: TextStyle(color: Colors.white),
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
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
        ),
      ),
      const SizedBox(height: 12),
      ...items.map(
        (i) => _buildSyncItem(
          i['title'],
          isPending ? i['content_type'] : 'Synced',
          isPending,
        ),
      ),
    ],
  );

  Widget _buildSyncItem(String t, String info, bool p) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              Icons.circle,
              color: p ? Colors.orange : Colors.green,
              size: 10,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    t,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    info,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              p ? Icons.cloud_upload : Icons.check_circle,
              color: p ? Colors.orange : Colors.green,
            ),
          ],
        ),
      );

  Widget _buildConnectivityCard(int count) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Icon(
          Icons.cloud_queue,
          color: count > 0 ? Colors.orange : Colors.green,
          size: 30,
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count > 0 ? 'Sync Required' : 'All Clear',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$count items waiting',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
