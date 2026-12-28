import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Register/register.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  void openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Login()),
    );
  }

  void openRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Register()),
    );
  }

  void openHome(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainNavigation()),
    );
  }

  Widget featureItem(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: primaryColor),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    height: 28,
                    width: 28,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    "Skinova",
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => openHome(context),
                    child: const Text(
                      "Explore app",
                      style: TextStyle(fontSize: 12.5, color: Colors.black87),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 45),
              Container(
                height: 139,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E5D0),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFE3D5C0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/welcome_illustration.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Icon(
                        Icons.health_and_safety_outlined,
                        size: 75,
                        color: primaryColor,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Early skin checks,\nmade calm and clear",
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                "Screen skin spots in seconds with AI-guided photo "
                "checks, visual Grad-CAM insights, and nearby "
                "dermatologist referrals.",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFE5DDDF)),
                ),
                child: Column(
                  children: [
                    featureItem(
                      Icons.camera_alt_outlined,
                      "Guided photo quality & clarity check",
                    ),
                    const Divider(height: 1, color: Color(0xFFEAE3E5)),
                    featureItem(
                      Icons.biotech_outlined,
                      "Risk-based triage with Grad-CAM explanation",
                    ),
                    const Divider(height: 1, color: Color(0xFFEAE3E5)),
                    featureItem(
                      Icons.add_box_outlined,
                      "Direct clinic & dermatologist booking",
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 39,
                child: ElevatedButton(
                  onPressed: () => openRegister(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    "Create Account",
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              SizedBox(
                width: double.infinity,
                height: 43,
                child: OutlinedButton(
                  onPressed: () => openLogin(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE5DDDF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    "Sign In",
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 11),
              const Text(
                "Preliminary AI screening support only · Not a medical diagnosis",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
