import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../main.dart';
import 'active_trip_screen.dart';

class DashboardTab extends StatefulWidget {
  final String username;
  final String vehicleNumber;

  const DashboardTab({
    super.key,
    required this.username,
    required this.vehicleNumber,
  });

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;
  bool _isOnDuty = true;

  final List<Map<String, dynamic>> _tasks = [
    {
      'title': 'Hospital Pickup',
      'time': '10:00 AM',
      'end': '11:00 AM',
      'location': 'Apollo Hospital, Greams Rd',
      'priority': 'HIGH',
      'status': 'pending',
      'color': AppColors.emergency,
    },
    {
      'title': 'Emergency Delivery',
      'time': '12:00 PM',
      'end': '12:45 PM',
      'location': 'MIOT Hospital, Mount Poonamallee',
      'priority': 'MEDIUM',
      'status': 'pending',
      'color': AppColors.warning,
    },
    {
      'title': 'Patient Transfer',
      'time': '02:00 PM',
      'end': '03:00 PM',
      'location': 'Fortis Malar, Adyar',
      'priority': 'LOW',
      'status': 'completed',
      'color': AppColors.success,
    },
    {
      'title': 'ICU Equipment',
      'time': '04:30 PM',
      'end': '05:15 PM',
      'location': 'Sri Ramachandra Hospital',
      'priority': 'HIGH',
      'status': 'pending',
      'color': AppColors.emergency,
    },
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  bool _isFetchingLocation = false;

  Future<void> _startEmergencyTrip() async {
    HapticFeedback.heavyImpact();

    setState(() => _isFetchingLocation = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isFetchingLocation = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location services disabled")));
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _isFetchingLocation = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _isFetchingLocation = false);
      return;
    }

    Position position;
    try {
      position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    } catch (e) {
      setState(() => _isFetchingLocation = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to get high-accuracy location")));
      return;
    }

    final List<Map<String, dynamic>> hospitalsList = [
      {'name': 'Apollo Hospital, Greams Rd', 'lat': 13.0617, 'lng': 80.2520},
      {'name': 'MIOT Hospital, Mount Poonamallee', 'lat': 13.0182, 'lng': 80.1806},
      {'name': 'Fortis Malar, Adyar', 'lat': 13.0084, 'lng': 80.2562},
      {'name': 'Sri Ramachandra Hospital', 'lat': 13.0402, 'lng': 80.1472},
      {'name': 'Rajiv Gandhi General Hospital', 'lat': 13.0805, 'lng': 80.2778}
    ];

    final sortedHospitals = hospitalsList.map((h) {
      double dist = Geolocator.distanceBetween(position.latitude, position.longitude, h['lat'] as double, h['lng'] as double);
      return {...h, 'distance': dist};
    }).toList();

    sortedHospitals.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    if (!mounted) return;
    setState(() => _isFetchingLocation = false);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _HospitalSelectionModal(
        hospitals: sortedHospitals,
        onSelected: (String hospital) {
          Navigator.pop(context); // close modal
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ActiveTripScreen(
                username: widget.username,
                vehicleNumber: widget.vehicleNumber,
                hospitalDestination: hospital,
                startLat: position.latitude,
                startLng: position.longitude,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: CustomScrollView(
        slivers: [
          // ── Header ───────────────────────────────────────────────────────
          SliverToBoxAdapter(child: _buildHeader()),

          // ── Stats row ────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildStatsRow(),
            ),
          ),

          // ── Emergency button ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: _buildEmergencyButton(),
            ),
          ),

          // ── Status banner ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildStatusBanner(),
            ),
          ),

          // ── Section header ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Upcoming Tasks',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    '${_tasks.where((t) => t['status'] == 'pending').length} pending',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Task list ────────────────────────────────────────────────────
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                child: _buildTaskCard(_tasks[i]),
              ),
              childCount: _tasks.length,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      decoration: const BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, ${widget.username} 👋',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.directions_car_outlined,
                          color: Colors.white60, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        widget.vehicleNumber,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Duty toggle
              GestureDetector(
                onTap: () => setState(() => _isOnDuty = !_isOnDuty),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _isOnDuty
                        ? AppColors.success.withOpacity(0.2)
                        : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isOnDuty
                          ? AppColors.success
                          : Colors.white30,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isOnDuty
                              ? AppColors.success
                              : Colors.white38,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isOnDuty ? 'ON DUTY' : 'OFF DUTY',
                        style: TextStyle(
                          color: _isOnDuty
                              ? AppColors.success
                              : Colors.white60,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${DateTime.now().day} ${_monthName(DateTime.now().month)} ${DateTime.now().year}',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ── Stats row ─────────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Transform.translate(
      offset: const Offset(0, 10),
      child: Row(
        children: [
          Expanded(child: _statCard('5', 'Ongoing', Icons.directions_run_rounded, AppColors.warning)),
          const SizedBox(width: 12),
          Expanded(child: _statCard('12', 'Completed', Icons.check_circle_outline_rounded, AppColors.success)),
          const SizedBox(width: 12),
          Expanded(child: _statCard('3', 'Alerts', Icons.notifications_outlined, AppColors.emergency)),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ── Emergency button ──────────────────────────────────────────────────────
  Widget _buildEmergencyButton() {
    return ScaleTransition(
      scale: _pulseAnim,
      child: GestureDetector(
        onTap: _startEmergencyTrip,
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB71C1C), Color(0xFFE53935), Color(0xFFEF5350)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.emergency.withOpacity(0.45),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_hospital_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _isFetchingLocation 
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      ) 
                    : const Text(
                        'START EMERGENCY TRIP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                  Text(
                    _isFetchingLocation ? 'Acquiring GPS Lock (Please Wait)' : 'Tap to activate emergency mode',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white60, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Status banner ─────────────────────────────────────────────────────────
  Widget _buildStatusBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.success.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_outlined,
                color: AppColors.success, size: 20),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'System Operational',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                'All signals responding normally',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
          ),
          const Spacer(),
          const Text('✓', style: TextStyle(color: AppColors.success, fontSize: 18)),
        ],
      ),
    );
  }

  // ── Task card ─────────────────────────────────────────────────────────────
  Widget _buildTaskCard(Map<String, dynamic> task) {
    final bool isDone = task['status'] == 'completed';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDone ? AppColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone
              ? AppColors.textMuted.withOpacity(0.15)
              : (task['color'] as Color).withOpacity(0.2),
        ),
        boxShadow: isDone
            ? []
            : [
                BoxShadow(
                  color: (task['color'] as Color).withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          // Left color bar
          Container(
            width: 4,
            height: 56,
            decoration: BoxDecoration(
              color: isDone
                  ? AppColors.textMuted.withOpacity(0.3)
                  : task['color'] as Color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 14),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      task['title'],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDone
                            ? AppColors.textMuted
                            : AppColors.textDark,
                        decoration: isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    _priorityChip(task['priority'], task['color'], isDone),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time_outlined,
                        size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${task['time']} – ${task['end']}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        task['location'],
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priorityChip(String label, Color color, bool isDone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDone
            ? AppColors.textMuted.withOpacity(0.08)
            : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: isDone ? AppColors.textMuted : color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  String _monthName(int m) => [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m];
}

class _HospitalSelectionModal extends StatelessWidget {
  final List<Map<String, dynamic>> hospitals;
  final Function(String) onSelected;

  const _HospitalSelectionModal({required this.hospitals, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Destination Hospital',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 16),
          ...hospitals.map((h) {
            double km = (h['distance'] as double) / 1000.0;
            return ListTile(
              leading: const Icon(Icons.local_hospital_rounded, color: AppColors.emergency),
              title: Text(h['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${km.toStringAsFixed(1)} km away', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
              onTap: () => onSelected(h['name'].toString()),
              contentPadding: EdgeInsets.zero,
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
