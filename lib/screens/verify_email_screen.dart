import 'package:flutter/material.dart';

import '../main.dart';
import '../services/api_client.dart';
import 'login_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final String? devToken;

  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.devToken,
  });

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isLoading = false;
  String? _lastError;

  Future<void> _checkVerified() async {
    setState(() {
      _isLoading = true;
      _lastError = null;
    });
    try {
      final api = ApiClient();
      final res = await api.getJson(
        "/api/auth/verify-status",
        query: {"email": widget.email},
      );
      final ok = res["is_verified"] == true;
      if (!mounted) return;
      if (ok) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      } else {
        setState(() => _lastError = "Not verified yet. Check your email and try again.");
      }
    } catch (e) {
      setState(() => _lastError = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyUsingDevToken() async {
    if (widget.devToken == null || widget.devToken!.isEmpty) return;
    setState(() {
      _isLoading = true;
      _lastError = null;
    });
    try {
      final api = ApiClient();
      await api.getJson(
        "/api/auth/verify-email",
        query: {"token": widget.devToken!},
      );
      await _checkVerified();
    } catch (e) {
      setState(() => _lastError = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -40,
            right: -40,
            child: Container(
              height: 320,
              decoration: const BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(48)),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    const Text('📧', style: TextStyle(fontSize: 52)),
                    const SizedBox(height: 12),
                    const Text(
                      "Verify your email",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.email,
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 38),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.12),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "After clicking verification link, come back and press below.",
                            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                          ),
                          const SizedBox(height: 18),
                          if (widget.devToken != null && widget.devToken!.isNotEmpty)
                            ElevatedButton(
                              onPressed: _isLoading ? null : _verifyUsingDevToken,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text(
                                "Verify using dev token",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          if (widget.devToken != null && widget.devToken!.isNotEmpty)
                            const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _isLoading ? null : _checkVerified,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    "I have verified",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                          if (_lastError != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _lastError!,
                              style: const TextStyle(color: AppColors.emergency, fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                            ),
                            child: const Text("Back to login"),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

