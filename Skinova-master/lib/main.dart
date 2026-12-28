import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Results/splash%20screen/splash_screen.dart';
import 'package:flutter_skinova_/providers/appointment_provider.dart';
import 'package:flutter_skinova_/providers/assessment_provider.dart';
import 'package:flutter_skinova_/providers/auth_provider.dart';
import 'package:flutter_skinova_/providers/doctor_provider.dart';
import 'package:flutter_skinova_/providers/education_provider.dart';
import 'package:flutter_skinova_/providers/home_provider.dart';
import 'package:flutter_skinova_/providers/profile_provider.dart';
import 'package:flutter_skinova_/providers/scan_provider.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      primaryColor: const Color(0xFF451329),
      scaffoldBackgroundColor: const Color(0xFFFAF7F8),
      fontFamily: GoogleFonts.poppins().fontFamily,
      useMaterial3: true,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessionManager>.value(
          value: SessionManager.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<HomeProvider>(
          create: (_) => HomeProvider(),
        ),
        ChangeNotifierProvider<ScanProvider>(
          create: (_) => ScanProvider(),
        ),
        ChangeNotifierProvider<AssessmentProvider>(
          create: (_) => AssessmentProvider(),
        ),
        ChangeNotifierProvider<DoctorProvider>(
          create: (_) => DoctorProvider(),
        ),
        ChangeNotifierProvider<AppointmentProvider>(
          create: (_) => AppointmentProvider(),
        ),
        ChangeNotifierProvider<EducationProvider>(
          create: (_) => EducationProvider(),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Skinova',
        theme: baseTheme.copyWith(
          textTheme: GoogleFonts.poppinsTextTheme(baseTheme.textTheme),
          primaryTextTheme: GoogleFonts.poppinsTextTheme(
            baseTheme.primaryTextTheme,
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
