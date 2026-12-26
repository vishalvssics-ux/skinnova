import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:flutter_skinova_/main.dart';
import 'package:flutter_skinova_/services/api_config.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';

Uint8List _buildSamplePng(int fillByte) {
  final header = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
    0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
    0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
    0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D,
    0xB0, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
    0x44, 0xAE, 0x42, 0x60, 0x82,
  ];
  final padding = List<int>.filled(18 * 1024, fillByte);
  return Uint8List.fromList([...header, ...padding]);
}

void main() {
  testWidgets('Skinova splash screen renders app branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Skinova'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  test(
    'Full Flutter ApiService <-> Node/Express/MongoDB live integration',
    () async {
      // Enable real HTTP networking inside flutter_test
      HttpOverrides.global = null;
      ApiConfig.setCustomOrigin('http://127.0.0.1:5000');

      final ts = DateTime.now().millisecondsSinceEpoch;
      final email = 'flutter.test.$ts@example.org';

      // 1. Register & Session
      final reg = await ApiService.register(
        fullName: 'Flutter Integration User',
        email: email,
        password: 'Password123!',
        confirmPassword: 'Password123!',
        agreedToDisclaimer: true,
      );
      expect(reg['success'], isTrue);
      expect(SessionManager.instance.isLoggedIn, isTrue);

      // 2. Login
      final login = await ApiService.login(
        email: email,
        password: 'Password123!',
      );
      expect(login['success'], isTrue);

      // 3. Home Dashboard & Education
      final home = await ApiService.getHomeDashboard();
      expect(home['success'], isTrue);
      expect(home['isGuest'], isFalse);

      final edu = await ApiService.getEducation();
      expect(edu['success'], isTrue);
      expect((edu['education']['abcdeGuide'] as List).length, equals(5));

      // 4. Scan Quality Check & AI Scan Analysis x2
      final xfile1 = XFile.fromData(
        _buildSamplePng(0x33),
        name: 'lesion_a.png',
        mimeType: 'image/png',
      );
      final qc = await ApiService.checkImageQuality(xfile1);
      expect(qc['qualityCheck']['passed'], isTrue);

      final analyze1 = await ApiService.analyzeScan(
        imageFile: xfile1,
        location: 'Left forearm',
        notes: 'First Flutter test scan',
      );
      final scan1Id = analyze1['assessment']['_id'].toString();
      expect(scan1Id, isNotEmpty);

      final xfile2 = XFile.fromData(
        _buildSamplePng(0x77),
        name: 'lesion_b.png',
        mimeType: 'image/png',
      );
      final analyze2 = await ApiService.analyzeScan(
        imageFile: xfile2,
        location: 'Left forearm',
        notes: 'Second Flutter test scan',
      );
      final scan2Id = analyze2['assessment']['_id'].toString();
      expect(scan2Id, isNotEmpty);

      // 5. History, Edit Assessment, Bookmark & Compare Scans
      final updScan = await ApiService.updateAssessment(
        scan1Id,
        notes: 'Edited from Results screen',
      );
      expect(updScan['assessment']['notes'], equals('Edited from Results screen'));

      final bm = await ApiService.toggleBookmark(scan2Id, isBookmarked: true);
      expect(bm['isBookmarked'], isTrue);

      final history = await ApiService.getAssessments(bookmarked: true);
      expect(history['count'], equals(1));

      final cmp = await ApiService.compareScans(
        previousAssessmentId: scan1Id,
        currentAssessmentId: scan2Id,
      );
      expect(cmp['comparison']['observedChangesSummary'], isNotEmpty);

      // 6. Doctors, Slots & Appointment Booking / Reschedule / Cancel
      final docs = await ApiService.getDoctors();
      final firstDoc = (docs['doctors'] as List).first as Map;
      final docId = firstDoc['_id'].toString();

      final slots = await ApiService.getDoctorSlots(docId, '2027-02-10');
      final slot0 = ((slots['slots'] as List)[0] as Map)['timeSlot'].toString();
      final slot1 = ((slots['slots'] as List)[1] as Map)['timeSlot'].toString();

      final appt = await ApiService.createAppointment(
        doctorId: docId,
        visitType: 'In-Person',
        appointmentDate: '2027-02-10',
        timeSlot: slot0,
        shareAiReport: true,
        assessmentId: scan2Id,
        notes: 'Flutter integration appointment',
      );
      final apptId = appt['appointment']['_id'].toString();
      expect(apptId, isNotEmpty);

      final resched = await ApiService.updateAppointment(
        apptId,
        timeSlot: slot1,
        visitType: 'Video Consult',
      );
      expect(resched['appointment']['timeSlot'], equals(slot1));

      final cancelled = await ApiService.cancelAppointment(apptId);
      expect(cancelled['appointment']['status'], equals('cancelled'));

      // 7. Notifications, Profile, Preferences, Feedback & Export
      final notifs = await ApiService.getNotifications();
      expect((notifs['notifications'] as List).isNotEmpty, isTrue);
      await ApiService.markAllNotificationsRead();

      final profUpd = await ApiService.updateProfile(
        fullName: 'Flutter User Updated',
        email: email,
        phone: '555-0100',
      );
      expect(profUpd['user']['fullName'], equals('Flutter User Updated'));

      await ApiService.updateNotificationPreferences(
        assessmentNotification: true,
        followupReminder: false,
      );
      await ApiService.updatePrivacySettings(shareDataForResearch: true);

      await ApiService.submitFeedback(
        rating: 5,
        message: 'End-to-end Flutter test passed!',
      );
      final myFb = await ApiService.getMyFeedback();
      expect(myFb['count'], equals(1));

      final exported = await ApiService.exportUserData();
      expect((exported['data']['assessments'] as List).length, equals(2));

      // 8. Clean up test user & cascaded documents
      final del = await ApiService.deleteAccount();
      expect(del['success'], isTrue);
      expect(SessionManager.instance.isLoggedIn, isFalse);
    },
  );
}
