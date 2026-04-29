import 'package:flutter/material.dart';

class MainPage extends StatelessWidget {
  final String username;
  final String vehicleNumber;

  const MainPage({super.key, required this.username, required this.vehicleNumber});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top gradient header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF003366), Color(0xFF0f52ba)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Hi, $username 👋",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Vehicle: $vehicleNumber",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Stats cards
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatCard("Ongoing Trips", 5, Colors.white),
                      _buildStatCard("Completed", 12, Colors.white),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Emergency Start Button
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // TODO: Implement start trip logic
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Emergency Trip Started!")),
                        );
                      },
                      icon: const Icon(Icons.local_hospital, color: Colors.white),
                      label: const Text(
                        "Start Emergency Trip",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        backgroundColor: const Color(0xFF0f52ba),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Map / Tasks placeholder
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView(
                  children: [
                    // Map placeholder
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: const Center(
                        child: Text(
                          "Map / Ambulance Tracking Here",
                          style: TextStyle(
                              color: Color(0xFF003366),
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Task / Schedule list
                    const Text(
                      "Upcoming Tasks",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF003366)),
                    ),
                    const SizedBox(height: 8),
                    _buildTaskCard("Hospital Pickup", "10:00 AM - 11:00 AM"),
                    _buildTaskCard("Emergency Delivery", "12:00 PM - 12:45 PM"),
                    _buildTaskCard("Patient Transfer", "02:00 PM - 03:00 PM"),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Stat card builder
  Widget _buildStatCard(String title, int count, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      width: 150,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "$count",
            style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(fontSize: 14, color: textColor),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Task card builder
  Widget _buildTaskCard(String title, String time) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(time,
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
        ],
      ),
    );
  }
}