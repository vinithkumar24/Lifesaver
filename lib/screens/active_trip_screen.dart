import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../services/api_client.dart';
import '../services/auth_storage.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class ActiveTripScreen extends StatefulWidget {
  final String username;
  final String vehicleNumber;
  final String hospitalDestination;
  final double startLat;
  final double startLng;
  
  const ActiveTripScreen({
    super.key,
    required this.username,
    required this.vehicleNumber,
    required this.hospitalDestination,
    required this.startLat,
    required this.startLng,
  });

  @override
  State<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _sirenCtrl;
  late Animation<Color?> _sirenAnim;

  int _elapsedSeconds = 0;
  Timer? _timer;

  // ✅ NEW: Traffic Signal State
  String _currentSignal = 'red';

  // ✅ NEW: Live location
  late LatLng _currentPosition;
  StreamSubscription<Position>? _positionStream;
  
  final TextEditingController _sourceController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();

  bool _tripStartRequested = false;
  String? _tripId;


  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();

    _sourceController.text = "Current GPS Location";
    _destinationController.text = widget.hospitalDestination;

    _currentPosition = LatLng(widget.startLat, widget.startLng);

    _sirenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _sirenAnim = ColorTween(
      begin: const Color(0xFFB71C1C),
      end: const Color(0xFFEF9A9A),
    ).animate(_sirenCtrl);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
      
      // ✅ 10-SECOND BEEP ALERT (Only if NOT green)
      if (_elapsedSeconds % 10 == 0 && _currentSignal != 'green') {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      }
    });

    // ✅ START LIVE TRACKING
    _startLiveTracking();

    // Start backend immediately for fast admin alert.
    if (!_tripStartRequested) {
      _tripStartRequested = true;
      _startEmergencyTrip();
    }
  }

  // ✅ NEW FUNCTION
  Future<void> _startLiveTracking() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
      });

      // Start backend emergency trip once we get the first real GPS fix.
      if (!_tripStartRequested) {
        _tripStartRequested = true;
        _startEmergencyTrip();
      }
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel(); // ✅ important
    _sirenCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _startEmergencyTrip() async {
    final token = await AuthStorage.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login again to start an emergency trip.")),
      );
      _tripStartRequested = false;
      return;
    }

    final api = ApiClient();
    try {
      final res = await api.postJson(
        "/api/emergencies/start",
        token: token,
        body: {
          "source": _sourceController.text.trim(),
          "destination": _destinationController.text.trim(),
          "lat": _currentPosition.latitude,
          "lng": _currentPosition.longitude,
        },
      );

      final tripId = res["trip_id"]?.toString();
      if (!mounted) return;
      setState(() => _tripId = tripId);
    } catch (_) {
      // Keep UI working even if backend is temporarily unavailable.
    }
  }

  Future<void> _endEmergencyTrip() async {
    final token = await AuthStorage.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) return;
    final tripId = _tripId;
    if (tripId == null || tripId.isEmpty) return;

    final api = ApiClient();
    try {
      await api.postJson(
        "/api/emergencies/end",
        token: token,
        body: {"trip_id": tripId},
      );
    } catch (_) {
      // Keep end-trip UI working even if backend call fails.
    }
  }

  String get _elapsed {
    final m = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _endTrip() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('End Emergency Trip?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'Are you sure you want to end this trip and restore all signals?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _endEmergencyTrip();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emergency,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('End Trip'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          // ── HEADER ─────────────────────────────────────────
          AnimatedBuilder(
            animation: _sirenAnim,
            builder: (context, _) => Container(
              color: _sirenAnim.value,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_rounded,
                            color: Colors.white),
                        onPressed: _endTrip,
                      ),
                      const Expanded(
                        child: Text(
                          '🚨 EMERGENCY MODE ACTIVE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _liveMetric('⏱', _elapsed, 'Elapsed'),
                      _liveMetric('📍', 'LIVE', 'Tracking'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 🗺️ REAL LIVE MAP
          Container(
            height: 250,
            width: double.infinity,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _currentPosition,
                initialZoom: 15,
              ),
              children: [
                TileLayer(
                    urlTemplate:
                      "https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=wvlBFSrntkvLoyo8wGJm",
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition,
                      width: 60,
                      height: 60,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.emergency,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text('🚑',
                              style: TextStyle(fontSize: 24)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 📍 SOURCE & DESTINATION SECTION
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // 🔹 SOURCE FIELD
                Row(
                  children: [
                    const Text("🟢"),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _sourceController,
                        readOnly: true,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 1),
                // 🔹 DESTINATION FIELD
                Row(
                  children: [
                    const Text("🔴"),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _destinationController,
                        readOnly: true,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // ── SIMPLE ACTION ─────────────────────── 
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                children: [
                  const Text(
                    'Ambulance is moving in real-time',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  // TRAFFIC LIGHT UI
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black87, width: 2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLightBulb('red', Colors.red),
                            const SizedBox(width: 10),
                            _buildLightBulb('yellow', Colors.amber),
                            const SizedBox(width: 10),
                            _buildLightBulb('green', Colors.green),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            if (_currentSignal == 'red') _currentSignal = 'yellow';
                            else if (_currentSignal == 'yellow') _currentSignal = 'green';
                            else _currentSignal = 'red';
                          });
                        },
                        icon: const Icon(Icons.traffic_rounded, size: 18),
                        label: const Text("OVERRIDE"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey.shade800,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _endTrip,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emergency,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('END TRIP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _liveMetric(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        Text(
          value,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildLightBulb(String signal, Color color) {
    bool isOn = _currentSignal == signal;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOn ? color : color.withOpacity(0.15),
        boxShadow: isOn
            ? [BoxShadow(color: color.withOpacity(0.8), blurRadius: 12, spreadRadius: 3)]
            : [],
      ),
    );
  }
}