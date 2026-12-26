import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Register/register.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/resetpassword/reset_password.dart';
import 'package:flutter_skinova_/services/api_config.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:flutter_skinova_/welcome%20screen/welcome_screen.dart';

class Profile extends StatefulWidget {
  final bool showBottomNav;

  const Profile({super.key, this.showBottomNav = true});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  bool assessmentNotification = true;
  bool followupReminder = true;

  bool shareDataForResearch = false;
  bool storeImagesInCloud = true;
  bool allowDoctorReportSharing = true;

  int totalAssessments = 0;
  int upcomingAppointments = 0;

  @override
  void initState() {
    super.initState();
    SessionManager.instance.addListener(_onSessionChanged);
    _syncFromSession();
    _loadProfile();
  }

  @override
  void dispose() {
    SessionManager.instance.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) {
      _syncFromSession();
      _loadProfile();
    }
  }

  void _syncFromSession() {
    final user = SessionManager.instance.user;
    if (user == null) return;

    final notif = user['notificationPreferences'];
    if (notif is Map) {
      assessmentNotification = notif['assessmentNotification'] != false;
      followupReminder = notif['followupReminder'] != false;
    }

    final privacy = user['privacySettings'];
    if (privacy is Map) {
      shareDataForResearch = privacy['shareDataForResearch'] == true;
      storeImagesInCloud = privacy['storeImagesInCloud'] != false;
      allowDoctorReportSharing = privacy['allowDoctorReportSharing'] != false;
    }
  }

  Future<void> _loadProfile() async {
    if (!SessionManager.instance.isLoggedIn) {
      if (mounted) setState(() {});
      return;
    }

    try {
      final res = await ApiService.getProfile();
      if (!mounted) return;
      _syncFromSession();
      final stats = res['stats'];
      setState(() {
        if (stats is Map) {
          totalAssessments =
              (stats['totalAssessments'] as num?)?.toInt() ?? 0;
          upcomingAppointments =
              (stats['upcomingAppointments'] as num?)?.toInt() ?? 0;
        }
      });
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  void editProfile() {
    if (!SessionManager.instance.isLoggedIn) return;

    final nameTempController = TextEditingController(
      text: SessionManager.instance.userName,
    );
    final emailTempController = TextEditingController(
      text: SessionManager.instance.userEmail,
    );
    final phoneTempController = TextEditingController(
      text: (SessionManager.instance.user?['phone'] ?? '').toString(),
    );

    showDialog(
      context: context,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: const Text("Edit Profile"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameTempController,
                    decoration: const InputDecoration(labelText: "Full name"),
                  ),
                  TextField(
                    controller: emailTempController,
                    decoration:
                        const InputDecoration(labelText: "Email address"),
                  ),
                  TextField(
                    controller: phoneTempController,
                    decoration: const InputDecoration(
                      labelText: "Phone (optional)",
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          setModalState(() => saving = true);
                          try {
                            await ApiService.updateProfile(
                              fullName: nameTempController.text,
                              email: emailTempController.text,
                              phone: phoneTempController.text,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (!mounted) return;
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Profile updated successfully"),
                              ),
                            );
                          } on ApiException catch (e) {
                            setModalState(() => saving = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                          }
                        },
                  child: Text(saving ? "Saving..." : "Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _toggleNotificationPref({
    bool? assessment,
    bool? followup,
  }) async {
    final prevAssessment = assessmentNotification;
    final prevFollowup = followupReminder;

    setState(() {
      if (assessment != null) assessmentNotification = assessment;
      if (followup != null) followupReminder = followup;
    });

    try {
      await ApiService.updateNotificationPreferences(
        assessmentNotification: assessment,
        followupReminder: followup,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        assessmentNotification = prevAssessment;
        followupReminder = prevFollowup;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _openMyAppointments() async {
    List<Map<String, dynamic>> appts = [];
    try {
      final res = await ApiService.getAppointments();
      if (res['appointments'] is List) {
        appts = (res['appointments'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "My Appointments",
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 14),
                  if (appts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          "No appointments booked yet.",
                          style: TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: appts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final a = appts[idx];
                          final id = (a['_id'] ?? '').toString();
                          final doc = a['doctor'] is Map
                              ? Map<String, dynamic>.from(a['doctor'] as Map)
                              : <String, dynamic>{};
                          final docName =
                              (doc['name'] ?? 'Dermatologist').toString();
                          final status = (a['status'] ?? 'confirmed').toString();
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              "$docName (${a['visitType']})",
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              "${a['appointmentDate']} • ${a['timeSlot']} • ${status.toUpperCase()}",
                              style: const TextStyle(fontSize: 9),
                            ),
                            trailing: status == 'cancelled'
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () async {
                                          final picked = await showDatePicker(
                                            context: ctx,
                                            initialDate: DateTime.tryParse(
                                                  (a['appointmentDate'] ?? '')
                                                      .toString(),
                                                ) ??
                                                DateTime.now().add(
                                                  const Duration(days: 1),
                                                ),
                                            firstDate: DateTime.now(),
                                            lastDate: DateTime.now().add(
                                              const Duration(days: 90),
                                            ),
                                          );
                                          if (picked == null) return;
                                          final newIso =
                                              "${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                                          try {
                                            final upd = await ApiService
                                                .updateAppointment(
                                              id,
                                              appointmentDate: newIso,
                                            );
                                            setModalState(() {
                                              if (upd['appointment'] is Map) {
                                                appts[idx] =
                                                    Map<String, dynamic>.from(
                                                  upd['appointment'] as Map,
                                                );
                                              } else {
                                                a['appointmentDate'] = newIso;
                                              }
                                            });
                                            SessionManager.instance
                                                .notifyDataChanged();
                                          } on ApiException catch (e) {
                                            if (!ctx.mounted) return;
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(e.message),
                                              ),
                                            );
                                          }
                                        },
                                        child: Text(
                                          "Reschedule",
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: primaryColor,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () async {
                                          try {
                                            await ApiService.cancelAppointment(
                                              id,
                                            );
                                            setModalState(() {
                                              a['status'] = 'cancelled';
                                            });
                                            SessionManager.instance
                                                .notifyDataChanged();
                                          } on ApiException catch (e) {
                                            if (!ctx.mounted) return;
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(e.message),
                                              ),
                                            );
                                          }
                                        },
                                        child: const Text(
                                          "Cancel",
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: Color(0xFF9B2638),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openPrivacyDialog() {
    bool localResearch = shareDataForResearch;
    bool localCloud = storeImagesInCloud;
    bool localDocShare = allowDoctorReportSharing;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: const Text(
                "Privacy & Data Settings",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: primaryColor,
                    title: const Text(
                      "Store scan images on server",
                      style: TextStyle(fontSize: 10),
                    ),
                    value: localCloud,
                    onChanged: (v) => setModalState(() => localCloud = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: primaryColor,
                    title: const Text(
                      "Allow sharing AI reports with doctors",
                      style: TextStyle(fontSize: 10),
                    ),
                    value: localDocShare,
                    onChanged: (v) => setModalState(() => localDocShare = v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: primaryColor,
                    title: const Text(
                      "Anonymized research contribution",
                      style: TextStyle(fontSize: 10),
                    ),
                    value: localResearch,
                    onChanged: (v) => setModalState(() => localResearch = v),
                  ),
                  const Divider(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        try {
                          final exported = await ApiService.exportUserData();
                          await Clipboard.setData(
                            ClipboardData(
                              text: const JsonEncoder.withIndent('  ')
                                  .convert(exported),
                            ),
                          );
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Account data JSON copied to clipboard",
                              ),
                            ),
                          );
                        } on ApiException catch (e) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      },
                      icon: Icon(
                        Icons.download_outlined,
                        size: 14,
                        color: primaryColor,
                      ),
                      label: Text(
                        "Export personal data (JSON)",
                        style: TextStyle(fontSize: 9, color: primaryColor),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    try {
                      await ApiService.updatePrivacySettings(
                        shareDataForResearch: localResearch,
                        storeImagesInCloud: localCloud,
                        allowDoctorReportSharing: localDocShare,
                      );
                      setState(() {
                        shareDataForResearch = localResearch;
                        storeImagesInCloud = localCloud;
                        allowDoctorReportSharing = localDocShare;
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Privacy settings saved"),
                        ),
                      );
                    } on ApiException catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openFeedbackDialog() async {
    int selectedRating = 5;
    final messageController = TextEditingController();
    List<Map<String, dynamic>> pastFeedback = [];
    try {
      final res = await ApiService.getMyFeedback();
      if (res['feedback'] is List) {
        pastFeedback = (res['feedback'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        bool sending = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: const Text(
                "Feedback, Rating & Support",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (idx) {
                        final star = idx + 1;
                        return IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            setModalState(() => selectedRating = star);
                          },
                          icon: Icon(
                            star <= selectedRating
                                ? Icons.star
                                : Icons.star_border,
                            color: const Color(0xFFD49B52),
                            size: 22,
                          ),
                        );
                      }),
                    ),
                    TextField(
                      controller: messageController,
                      maxLines: 3,
                      style: const TextStyle(fontSize: 11),
                      decoration: const InputDecoration(
                        hintText:
                            "Share feedback or describe a support issue...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (pastFeedback.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        "Recent submissions:",
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...pastFeedback.take(3).map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            "• (${f['rating'] ?? '-'}★) ${f['message']}",
                            style: const TextStyle(
                              fontSize: 8.5,
                              color: Colors.black54,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: sending ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: sending
                      ? null
                      : () async {
                          if (messageController.text.trim().isEmpty) return;
                          setModalState(() => sending = true);
                          try {
                            final res = await ApiService.submitFeedback(
                              rating: selectedRating,
                              message: messageController.text,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  (res['message'] as String?) ??
                                      "Thank you for your feedback!",
                                ),
                              ),
                            );
                          } on ApiException catch (e) {
                            setModalState(() => sending = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                          }
                        },
                  child: Text(sending ? "Sending..." : "Submit"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openServerUrlDialog() {
    final controller = TextEditingController(
      text: ApiConfig.customOrigin ?? ApiConfig.serverOrigin,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          "Backend Server URL",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(fontSize: 11),
          decoration: const InputDecoration(
            labelText: "Server Origin",
            hintText: "http://192.168.1.10:5000",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await SessionManager.instance.setCustomServerOrigin(null);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text("Default"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await SessionManager.instance.setCustomServerOrigin(
                controller.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void showConfirmation(
    String title,
    String message,
    String action,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);

                if (action == "Sign Out") {
                  await ApiService.logout();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const Login()),
                    (route) => false,
                  );
                  return;
                }

                if (action == "Delete") {
                  try {
                    final res = await ApiService.deleteAccount();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          (res['message'] as String?) ?? "Account deleted",
                        ),
                      ),
                    );
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WelcomeScreen(),
                      ),
                      (route) => false,
                    );
                  } on ApiException catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.message)),
                    );
                  }
                }
              },
              child: Text(action, style: TextStyle(color: primaryColor)),
            ),
          ],
        );
      },
    );
  }

  Widget accountOption(String title, VoidCallback onTap, {String? trailingText}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 10, color: Colors.black87),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(Icons.chevron_right, size: 16, color: Colors.black54),
          ],
        ),
      ),
    );
  }

  Widget notificationOption(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: Icon(
              value ? Icons.check_circle : Icons.radio_button_unchecked,
              color: value ? primaryColor : Colors.grey,
              size: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = SessionManager.instance.isLoggedIn;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryColor,
          onRefresh: _loadProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "My Profile",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (loggedIn)
                        OutlinedButton(
                          onPressed: editProfile,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 25),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            side: const BorderSide(color: Color(0xFFE5DDDF)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            "Edit Profile",
                            style:
                                TextStyle(fontSize: 8, color: Colors.black87),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!loggedIn) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Sign in to your Skinova account",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            "Save skin assessments, manage follow-up reminders, and book dermatologist visits.",
                            style: TextStyle(
                              fontSize: 9,
                              color: Colors.black54,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const Login(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    "Sign In",
                                    style: TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const Register(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "Create Account",
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: accountOption(
                        "Backend server URL (${ApiConfig.serverOrigin})",
                        _openServerUrlDialog,
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: const Color(0xFFE8DDE1),
                            child: Icon(
                              Icons.person,
                              color: primaryColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  SessionManager.instance.userName,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  SessionManager.instance.userEmail,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "$totalAssessments scans  •  $upcomingAppointments upcoming visits",
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: primaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: sectionHeading("Notifications & Reminders"),
                          ),
                          notificationOption(
                            "Assessment completion",
                            "Notify when AI results are ready",
                            assessmentNotification,
                            (value) =>
                                _toggleNotificationPref(assessment: value),
                          ),
                          const Divider(
                            height: 1,
                            indent: 9,
                            endIndent: 9,
                            color: Color(0xFFEAE3E5),
                          ),
                          notificationOption(
                            "Follow-up reminders",
                            "30-day mole re-check alerts",
                            followupReminder,
                            (value) => _toggleNotificationPref(followup: value),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: sectionHeading("Account & Support"),
                          ),
                          accountOption(
                            "My booked appointments",
                            _openMyAppointments,
                            trailingText: upcomingAppointments > 0
                                ? "$upcomingAppointments"
                                : null,
                          ),
                          const Divider(
                            height: 1,
                            indent: 9,
                            endIndent: 9,
                            color: Color(0xFFEAE3E5),
                          ),
                          accountOption(
                            "Change password",
                            () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ResetPassword(
                                    isChangePasswordMode: true,
                                  ),
                                ),
                              );
                            },
                          ),
                          const Divider(
                            height: 1,
                            indent: 9,
                            endIndent: 9,
                            color: Color(0xFFEAE3E5),
                          ),
                          accountOption(
                            "Privacy & data settings",
                            _openPrivacyDialog,
                          ),
                          const Divider(
                            height: 1,
                            indent: 9,
                            endIndent: 9,
                            color: Color(0xFFEAE3E5),
                          ),
                          accountOption(
                            "Feedback, rating & support",
                            _openFeedbackDialog,
                          ),
                          const Divider(
                            height: 1,
                            indent: 9,
                            endIndent: 9,
                            color: Color(0xFFEAE3E5),
                          ),
                          accountOption(
                            "Backend server URL",
                            _openServerUrlDialog,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                showConfirmation(
                                  "Sign Out",
                                  "Are you sure you want to sign out?",
                                  "Sign Out",
                                );
                              },
                              icon: const Icon(Icons.logout, size: 12),
                              label: const Text(
                                "Sign Out",
                                style: TextStyle(fontSize: 9),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black87,
                                side: const BorderSide(
                                  color: Color(0xFFE5DDDF),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextButton(
                            onPressed: () {
                              showConfirmation(
                                "Delete Account",
                                "Are you sure you want to delete your "
                                "Skinova account? This action cannot "
                                "be undone.",
                                "Delete",
                              );
                            },
                            child: const Text(
                              "Delete Account",
                              style: TextStyle(
                                fontSize: 8,
                                color: Color(0xFF9B2638),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const SkinovaBottomNavigationBar(currentIndex: 4)
          : null,
    );
  }
}
