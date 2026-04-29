import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_client.dart';
import '../services/auth_storage.dart';

class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  Timer? _ticker;
  int _tick = 0;

  // Live signal grid from backend
  List<Map<String, dynamic>> _signals = [];

  @override
  void initState() {
    super.initState();
    _loadSignals();
    _ticker = Timer.periodic(const Duration(seconds: 6), (_) => _loadSignals());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _loadSignals() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) return;
    try {
      final api = ApiClient();
      final res = await api.getJson("/api/signals", token: token);
      final signals = (res["signals"] as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _signals = signals;
      });
    } catch (_) {
      // Keep last known state if backend is unreachable.
    }
  }

  Color _stateColor(String state) {
    switch (state) {
      case 'green':    return AppColors.success;
      case 'red':      return AppColors.emergency;
      case 'amber':    return AppColors.warning;
      case 'override': return AppColors.accent;
      default:         return AppColors.textMuted;
    }
  }

  String _stateLabel(String state) {
    switch (state) {
      case 'green':    return 'CLEAR';
      case 'red':      return 'STOP';
      case 'amber':    return 'YIELD';
      case 'override': return '⚡ OVERRIDE';
      default:         return '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    final overrideCount = _signals.where((s) => s['state'] == 'override').length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
            decoration: const BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Signal Map',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('$overrideCount signals overridden for emergency',
                    style: TextStyle(
                        color: overrideCount > 0
                            ? AppColors.accent
                            : Colors.white60,
                        fontSize: 13,
                        fontWeight: overrideCount > 0
                            ? FontWeight.w600
                            : FontWeight.normal)),
                const SizedBox(height: 16),
                // Legend
                Row(
                  children: [
                    _legendDot(AppColors.success, 'Clear'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.emergency, 'Stop'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.warning, 'Yield'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.accent, 'Override'),
                  ],
                ),
              ],
            ),
          ),

          // Map placeholder
          Container(
            height: 180,
            width: double.infinity,
            color: const Color(0xFFE1E8F5),
            child: Stack(
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 180),
                  painter: _RoadMapPainter(),
                ),
                if (overrideCount > 0)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('⚡ ',
                              style: TextStyle(fontSize: 12)),
                          Text(
                            '$overrideCount ACTIVE CORRIDORS',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Center(
                  child: Text(
                    'Integrate google_maps_flutter here',
                    style: TextStyle(
                        color: AppColors.textMuted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // Signal grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.88,
              ),
              itemCount: _signals.length,
              itemBuilder: (_, i) => _signalCell(_signals[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signalCell(Map<String, dynamic> sig) {
    final color = _stateColor(sig['state']);
    final isOverride = sig['state'] == 'override';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: isOverride ? color.withOpacity(0.12) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverride ? color : color.withOpacity(0.3),
          width: isOverride ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(isOverride ? 0.2 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Signal light
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: isOverride ? 14 : 6,
                  spreadRadius: isOverride ? 3 : 0,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            sig['id'],
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 10,
                color: AppColors.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            sig['name'],
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 10,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 4),
          Text(
            _stateLabel(sig['state']),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
          if (sig['wait'] > 0)
            Text(
              '${sig['wait']}s',
              style: const TextStyle(
                  fontSize: 9, color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(label,
            style:
                const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}

class _RoadMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFDDE5F2);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final road = Paint()..color = Colors.white..strokeWidth = 10;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), road);
    canvas.drawLine(Offset(size.width * 0.3, 0), Offset(size.width * 0.3, size.height), road);
    canvas.drawLine(Offset(size.width * 0.7, 0), Offset(size.width * 0.7, size.height), road);

    // Emergency corridor
    final corridor = Paint()
      ..color = AppColors.accent.withOpacity(0.4)
      ..strokeWidth = 12;
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width * 0.3, size.height * 0.5),
      corridor,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}
