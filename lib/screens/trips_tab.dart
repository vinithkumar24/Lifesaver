import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_client.dart';
import '../services/auth_storage.dart';

class TripsTab extends StatefulWidget {
  const TripsTab({super.key});

  @override
  State<TripsTab> createState() => _TripsTabState();
}

class _TripsTabState extends State<TripsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _active = [];
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) return;
    final api = ApiClient();
    try {
      final res = await api.getJson("/api/trips/me", token: token);
      final trips = (res["trips"] as List).cast<Map<String, dynamic>>();

      final now = DateTime.now();
      final active = <Map<String, dynamic>>[];
      final history = <Map<String, dynamic>>[];

      for (final t in trips) {
        final tripId = t["trip_id"]?.toString() ?? "";
        final from = t["source"]?.toString() ?? "";
        final to = t["destination"]?.toString() ?? "";
        final status = t["status"]?.toString() ?? "";

        DateTime? startTime;
        final st = t["start_time"];
        if (st is String && st.isNotEmpty) {
          startTime = DateTime.tryParse(st);
        }
        DateTime? endTime;
        final et = t["end_time"];
        if (et is String && et.isNotEmpty) {
          endTime = DateTime.tryParse(et);
        }

        final durationMinutes = (() {
          if (startTime == null) return null;
          final end = endTime ?? now;
          final diff = end.difference(startTime);
          final minutes = diff.inSeconds ~/ 60;
          return minutes < 0 ? 0 : minutes;
        })();

        final durationLabel =
            durationMinutes == null ? "—" : "${durationMinutes} min";

        if (status == "active") {
          active.add({
            "id": tripId,
            "from": from,
            "to": to,
            "time": startTime?.toLocal().toString().split(".").first ?? "",
            "duration": durationLabel,
            "signals": 4,
            "status": "active",
            "distance": "—",
            "color": AppColors.emergency,
          });
        } else {
          history.add({
            "id": tripId,
            "from": from,
            "to": to,
            "date": startTime == null
                ? ""
                : "${startTime.toLocal().day} ${_monthShort(startTime.month)} ${startTime.toLocal().hour.toString().padLeft(2, '0')}:${startTime.toLocal().minute.toString().padLeft(2, '0')}",
            "duration": durationLabel,
            "signals": 6,
            "status": "Completed",
            "distance": "—",
            "saved": "—",
            "color": AppColors.success,
          });
        }
      }

      if (!mounted) return;
      setState(() {
        _active = active;
        _history = history;
      });
    } catch (_) {
      // keep UI with empty states if backend is unreachable
    }
  }

  String _monthShort(int m) => [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][m];

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
            decoration: const BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Trip History',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'All your emergency trips',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TabBar(
                  controller: _tabCtrl,
                  indicatorColor: Colors.white,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                  tabs: const [
                    Tab(text: 'Active'),
                    Tab(text: 'History'),
                  ],
                ),
              ],
            ),
          ),

          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Active tab
                _active.isEmpty
                    ? _emptyState('No active trips', '🚑')
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _active.length,
                        itemBuilder: (_, i) => _activeTripCard(_active[i]),
                      ),

                // History tab
                _history.isEmpty
                    ? _emptyState('No trip history', '📋')
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _history.length,
                        itemBuilder: (_, i) => _historyCard(_history[i]),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _activeTripCard(Map<String, dynamic> t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emergency.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.emergency.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t['id'],
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.emergency.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: AppColors.emergency),
                    ),
                    const SizedBox(width: 5),
                    const Text('EN ROUTE',
                        style: TextStyle(
                            color: AppColors.emergency,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.my_location_rounded,
                  color: AppColors.secondary, size: 18),
              const SizedBox(width: 8),
              Text(t['from'],
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                      fontSize: 14)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Row(
              children: [
                Container(
                    width: 1, height: 20, color: AppColors.textMuted.withOpacity(0.3)),
              ],
            ),
          ),
          Row(
            children: [
              const Icon(Icons.local_hospital_rounded,
                  color: AppColors.emergency, size: 18),
              const SizedBox(width: 8),
              Text(t['to'],
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                      fontSize: 14)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _tripMetric('🟢', '${t['signals']}', 'Signals'),
              _tripMetric('⏱', t['duration'], 'Duration'),
              _tripMetric('📍', t['distance'], 'Distance'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _historyCard(Map<String, dynamic> t) {
    final bool isDone = t['status'] == 'Completed';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t['id'],
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (t['color'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  t['status'],
                  style: TextStyle(
                      color: t['color'] as Color,
                      fontSize: 10,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t['from']} → ${t['to']}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.textDark)),
                    const SizedBox(height: 3),
                    Text(t['date'],
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
              if (isDone)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(t['saved'],
                          style: const TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800,
                              fontSize: 14)),
                      const Text('saved',
                          style: TextStyle(
                              color: AppColors.success,
                              fontSize: 9)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _tripMetric('🟢', '${t['signals']}', 'Signals'),
              _tripMetric('⏱', t['duration'], 'Time'),
              _tripMetric('📍', t['distance'], 'Distance'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tripMetric(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.textDark)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _emptyState(String msg, String emoji) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(msg,
              style:
                  const TextStyle(color: AppColors.textMuted, fontSize: 15)),
        ],
      ),
    );
  }
}
