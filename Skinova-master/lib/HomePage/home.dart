import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Doctors/doctors.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Results/results.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/home_provider.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onSelectTab;

  const HomePage({
    super.key,
    this.showBottomNav = true,
    this.onSelectTab,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  bool? _lastLoggedIn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lastLoggedIn = SessionManager.instance.isLoggedIn;
      context.read<HomeProvider>().loadDashboard();
    });
  }

  String _formatDate(dynamic rawDate) {
    if (rawDate == null) return '';
    final parsed = DateTime.tryParse(rawDate.toString());
    if (parsed == null) return rawDate.toString();
    return DateFormat('MMM d, yyyy').format(parsed.toLocal());
  }

  Color _riskBgColor(String risk) {
    if (risk == 'Low Risk') return const Color(0xFFE4F4E7);
    if (risk == 'High Risk') return const Color(0xFFF9DEDE);
    return const Color(0xFFFCE5CD);
  }

  Color _riskTextColor(String risk) {
    if (risk == 'Low Risk') return const Color(0xFF287C43);
    if (risk == 'High Risk') return const Color(0xFF9B2638);
    return const Color(0xFF8A4F12);
  }

  void selectTab(int index) {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(index);
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainNavigation(initialIndex: index),
      ),
      (route) => false,
    );
  }

  Future<void> _openNotificationsSheet() async {
    final session = context.read<SessionManager>();
    final homeProvider = context.read<HomeProvider>();

    if (!session.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sign in to view your notifications'),
          action: SnackBarAction(
            label: 'Sign In',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const Login()),
              );
            },
          ),
        ),
      );
      return;
    }

    List<Map<String, dynamic>> notifications = [];
    try {
      notifications = List<Map<String, dynamic>>.from(
        await homeProvider.loadNotifications(),
      );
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
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (notifications.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await homeProvider.markAllNotificationsRead();
                            setModalState(() {
                              for (final item in notifications) {
                                item['isRead'] = true;
                              }
                            });
                          },
                          child: Text(
                            'Mark all read',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: primaryColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 10),
                  if (notifications.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'No notifications yet.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final item = notifications[idx];
                          final isRead = item['isRead'] == true;
                          final id = (item['_id'] ?? '').toString();
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              isRead
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: isRead ? Colors.black45 : primaryColor,
                              size: 20,
                            ),
                            title: Text(
                              (item['title'] ?? 'Notification').toString(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              (item['message'] ?? '').toString(),
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, size: 17),
                              onPressed: () async {
                                if (id.isNotEmpty) {
                                  await homeProvider.deleteNotification(id);
                                  setModalState(() {
                                    notifications.removeAt(idx);
                                  });
                                }
                              },
                            ),
                            onTap: () async {
                              if (!isRead && id.isNotEmpty) {
                                await ApiService.markNotificationRead(id);
                                setModalState(() {
                                  item['isRead'] = true;
                                });
                              }
                            },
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

    if (mounted) {
      context.read<HomeProvider>().loadDashboard();
    }
  }

  Widget sectionTitle(
    String title, {
    String? action,
    VoidCallback? onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: onActionTap,
            child: Text(
              action,
              style: TextStyle(
                fontSize: 12,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecentAssessmentCard(
    Map<String, dynamic>? recentAssessment,
    bool isLoggedIn,
  ) {
    if (recentAssessment == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No assessments saved yet',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              isLoggedIn
                  ? 'Capture or upload a skin lesion image to generate your first AI screening & Grad-CAM report.'
                  : 'Sign in and capture a lesion photo to track your skin assessments and follow-up dates.',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => selectTab(1),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                side: const BorderSide(color: Color(0xFFE5DDDF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Text(
                'Run First Scan',
                style: TextStyle(fontSize: 12, color: primaryColor),
              ),
            ),
          ],
        ),
      );
    }

    final item = recentAssessment;
    final risk = (item['riskLevel'] ?? 'Low Risk').toString();
    final confidence = (item['confidenceScore'] ?? '--').toString();
    final title = (item['title'] ?? 'Skin Assessment').toString();
    final location = (item['location'] ?? '').toString();
    final assessedDate = _formatDate(item['assessedAt'] ?? item['createdAt']);
    final followUpDate = _formatDate(item['nextFollowUpDate']);
    final recommendation = (item['recommendation'] ?? '').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5DDDF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  location.isNotEmpty && location != 'Unspecified area'
                      ? '$location • $title'
                      : title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _riskBgColor(risk),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 6, color: _riskTextColor(risk)),
                    const SizedBox(width: 5),
                    Text(
                      risk,
                      style: TextStyle(
                        fontSize: 11,
                        color: _riskTextColor(risk),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$assessedDate  •  $confidence% confidence',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          if (recommendation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              recommendation,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 9),
          const Divider(height: 1, color: Color(0xFFEAE3E5)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                followUpDate.isNotEmpty
                    ? 'Next follow-up: $followUpDate'
                    : 'Monitor regularly',
                style: const TextStyle(fontSize: 11.5, color: Colors.black54),
              ),
              OutlinedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Results(assessment: item),
                    ),
                  );
                  if (mounted) {
                    context.read<HomeProvider>().loadDashboard();
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: const BorderSide(color: Color(0xFFE5DDDF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  'View Analysis',
                  style: TextStyle(fontSize: 12, color: primaryColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionManager>();
    final home = context.watch<HomeProvider>();

    if (_lastLoggedIn != null && _lastLoggedIn != session.isLoggedIn) {
      _lastLoggedIn = session.isLoggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<HomeProvider>().loadDashboard();
        }
      });
    }

    final dailyTip = home.dailySkinTip;
    final tipTitle = (dailyTip?['title'] ?? '').toString();
    final tipDescription = (dailyTip?['description'] ?? '').toString();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryColor,
          onRefresh: () => context.read<HomeProvider>().loadDashboard(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(0xFFE8DDE1),
                            child: Icon(
                              Icons.person,
                              size: 20,
                              color: Color(0xFF451329),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                home.greeting,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                              Text(
                                session.userName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 36,
                            width: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFE5DDDF),
                              ),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              onPressed: _openNotificationsSheet,
                              icon: const Icon(
                                Icons.notifications_none,
                                size: 20,
                              ),
                            ),
                          ),
                          if (home.unreadNotificationsCount > 0)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF9B2638),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  home.unreadNotificationsCount > 9
                                      ? '9+'
                                      : '${home.unreadNotificationsCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F2F3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5DADD)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: primaryColor,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Screening support only: AI predictions are '
                            'preliminary and not a medical diagnosis.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Check a skin spot',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Capture or upload a clear photo for '
                          'EfficientNet triage and Grad-CAM visual insights.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 11),
                        SizedBox(
                          height: 36,
                          child: ElevatedButton.icon(
                            onPressed: () => selectTab(1),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              'Start Skin Scan',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: primaryColor,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  sectionTitle(
                    'Recent assessment',
                    action: 'See all',
                    onActionTap: () => selectTab(2),
                  ),
                  const SizedBox(height: 7),
                  if (home.isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else
                    _buildRecentAssessmentCard(
                      home.recentAssessment,
                      session.isLoggedIn,
                    ),
                  const SizedBox(height: 12),
                  sectionTitle('Quick access'),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: quickAccessCard(
                          Icons.local_hospital_outlined,
                          'Find Doctors',
                          'Nearby clinics & booking',
                          const Color(0xFFF2E7EB),
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Doctors(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: quickAccessCard(
                          Icons.menu_book_outlined,
                          'ABCDE Guide',
                          'Mole warning signs',
                          const Color(0xFFFBEBD9),
                          () => selectTab(3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  sectionTitle('Skin health tip'),
                  const SizedBox(height: 7),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5DDDF)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 78,
                          width: double.infinity,
                          color: const Color(0xFFF5EBDD),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                bottom: -18,
                                child: Container(
                                  height: 55,
                                  width: 190,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD8B78D),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Icon(
                                    Icons.spa,
                                    size: 43,
                                    color: Color(0xFF79543B),
                                  ),
                                  SizedBox(width: 12),
                                  Icon(
                                    Icons.local_florist,
                                    size: 55,
                                    color: Color(0xFF8B6244),
                                  ),
                                  SizedBox(width: 12),
                                  Icon(
                                    Icons.wb_sunny_outlined,
                                    size: 37,
                                    color: Color(0xFFBC8652),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(11),
                          child: tipTitle.isEmpty && home.errorMessage != null
                              ? Text(
                                  home.errorMessage!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tipTitle.isNotEmpty
                                          ? tipTitle
                                          : 'Loading daily tip...',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (tipDescription.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        tipDescription,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const SkinovaBottomNavigationBar(currentIndex: 0)
          : null,
    );
  }

  Widget quickAccessCard(
    IconData icon,
    String title,
    String subtitle,
    Color iconBackground,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 30,
              width: 30,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, size: 17, color: const Color(0xFF451329)),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11.5, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
