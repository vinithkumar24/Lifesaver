import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_client.dart';
import '../services/auth_storage.dart';
import 'login_screen.dart';

class ProfileTab extends StatelessWidget {
  final String username;
  final String vehicleNumber;

  const ProfileTab({
    super.key,
    required this.username,
    required this.vehicleNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 32),
              decoration: const BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        username.isNotEmpty
                            ? username[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    username,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      vehicleNumber,
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          letterSpacing: 1),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Senior Paramedic · TN Region',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Performance stats
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FutureBuilder<Map<String, dynamic>?>(
                future: _fetchStats(),
                builder: (context, snapshot) {
                  final stats = snapshot.data;
                  final totalTrips = (stats?['total_trips'] as int?) ?? 0;
                  final completedTrips = (stats?['completed_trips'] as int?) ?? 0;
                  final signalsCleared = (stats?['signals_cleared'] as int?) ?? 0;
                  final timeSavedMinutes = (stats?['time_saved_minutes'] as int?) ?? 0;

                  final onTimePct = totalTrips == 0
                      ? 0
                      : ((completedTrips / totalTrips) * 100).round();

                  final timeSavedHours = timeSavedMinutes / 60;

                  final totalTripsLabel = snapshot.connectionState == ConnectionState.waiting
                      ? '—'
                      : totalTrips.toString();
                  final onTimeLabel = snapshot.connectionState == ConnectionState.waiting
                      ? '—%'
                      : '${onTimePct}%';
                  final signalsClearedLabel = snapshot.connectionState == ConnectionState.waiting
                      ? '—'
                      : signalsCleared.toString();
                  final timeSavedLabel = snapshot.connectionState == ConnectionState.waiting
                      ? '—'
                      : '${timeSavedHours.toStringAsFixed(1)}h';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Performance'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _perfCard(
                              totalTripsLabel,
                              'Total Trips',
                              AppColors.secondary,
                              Icons.route_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _perfCard(
                              onTimeLabel,
                              'On-Time Rate',
                              AppColors.success,
                              Icons.timer_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _perfCard(
                              signalsClearedLabel,
                              'Signals Cleared',
                              AppColors.accent,
                              Icons.traffic_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _perfCard(
                              timeSavedLabel,
                              'Time Saved',
                              AppColors.warning,
                              Icons.bolt_rounded,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Vehicle info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Vehicle Info'),
                  const SizedBox(height: 12),
                  _infoCard([
                    _infoRow(Icons.directions_car_outlined, 'Vehicle Number', vehicleNumber),
                    _divider(),
                    _infoRow(Icons.local_hospital_outlined, 'Vehicle Type', 'Advanced Life Support'),
                    _divider(),
                    _infoRow(Icons.shield_outlined, 'License Class', 'Heavy Vehicle (HMV)'),
                    _divider(),
                    _infoRow(Icons.calendar_today_outlined, 'Joined', 'March 2022'),
                  ]),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Settings
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Settings'),
                  const SizedBox(height: 12),
                  _infoCard([
                    _settingRow(context, Icons.notifications_outlined, 'Notifications', () {}),
                    _divider(),
                    _settingRow(context, Icons.volume_up_outlined, 'Siren Alert Sound', () {}),
                    _divider(),
                    _settingRow(context, Icons.language_outlined, 'Language', () {}),
                    _divider(),
                    _settingRow(context, Icons.help_outline_rounded, 'Help & Support', () {}),
                    _divider(),
                    _settingRow(context, Icons.info_outline_rounded, 'About Lifesaver', () {}),
                  ]),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Logout
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmLogout(context),
                  icon: const Icon(Icons.logout_rounded,
                      color: AppColors.emergency),
                  label: const Text(
                    'LOGOUT',
                    style: TextStyle(
                      color: AppColors.emergency,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.emergency),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _fetchStats() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final api = ApiClient();
      final res = await api.getJson("/api/profile/me", token: token);
      return (res["stats"] as Map?)?.cast<String, dynamic>();
    } catch (_) {
      return null;
    }
  }

  Widget _sectionTitle(String t) => Text(
        t,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      );

  Widget _perfCard(
      String value, String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(children: children),
      );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.secondary, size: 20),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 13)),
            const Spacer(),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textDark)),
          ],
        ),
      );

  Widget _settingRow(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.secondary, size: 20),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textDark)),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(
        height: 1,
        indent: 52,
        color: Color(0xFFF0F2F8),
      );

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('You will be signed out of Lifesaver.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const LoginScreen(),
                  transitionsBuilder: (_, anim, __, child) =>
                      FadeTransition(opacity: anim, child: child),
                  transitionDuration: const Duration(milliseconds: 500),
                ),
                (_) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emergency,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
