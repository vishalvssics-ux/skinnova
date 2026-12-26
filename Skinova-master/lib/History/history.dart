import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_skinova_/Comparescans/compare_scans.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Results/results.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/services/api_config.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';

class History extends StatefulWidget {
  final bool showBottomNav;

  const History({super.key, this.showBottomNav = true});

  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  List<Map<String, dynamic>> assessments = [];
  final Set<String> selectedForCompare = {};
  bool isLoading = true;
  String activeFilter = "All";

  final List<String> filters = const [
    "All",
    "Bookmarked",
    "High Risk",
    "Moderate Risk",
    "Low Risk",
  ];

  @override
  void initState() {
    super.initState();
    SessionManager.instance.addListener(_onSessionChanged);
    _loadAssessments();
  }

  @override
  void dispose() {
    SessionManager.instance.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) {
      _loadAssessments();
    }
  }

  Future<void> _loadAssessments() async {
    if (!SessionManager.instance.isLoggedIn) {
      if (!mounted) return;
      setState(() {
        assessments = [];
        selectedForCompare.clear();
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final res = await ApiService.getAssessments(
        bookmarked: activeFilter == "Bookmarked" ? true : null,
        riskLevel: (activeFilter == "High Risk" ||
                activeFilter == "Moderate Risk" ||
                activeFilter == "Low Risk")
            ? activeFilter
            : null,
      );
      final rawList = res['assessments'];
      if (!mounted) return;
      setState(() {
        assessments = rawList is List
            ? rawList
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
        selectedForCompare.removeWhere(
          (id) => !assessments.any((a) => a['_id']?.toString() == id),
        );
        isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return "";
    final dt = DateTime.tryParse(raw.toString());
    if (dt == null) return raw.toString();
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  Color _riskBg(String risk) {
    if (risk == "Low Risk") return const Color(0xFFE2F3E5);
    if (risk == "High Risk") return const Color(0xFFF9DEDE);
    return const Color(0xFFFCE5CD);
  }

  Color _riskFg(String risk) {
    if (risk == "Low Risk") return const Color(0xFF287C43);
    if (risk == "High Risk") return const Color(0xFF9B2638);
    return const Color(0xFF8A4F12);
  }

  void _openAssessmentResults(Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Results(assessment: item),
      ),
    );
  }

  void deleteAssessment(int index) {
    final item = assessments[index];
    final id = (item['_id'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text("Delete Assessment"),
          content: const Text(
            "Are you sure you want to delete this assessment?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                if (id.isEmpty) return;

                try {
                  await ApiService.deleteAssessment(id);
                  if (!mounted) return;
                  setState(() {
                    assessments.removeAt(index);
                    selectedForCompare.remove(id);
                  });
                  SessionManager.instance.notifyDataChanged();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Assessment deleted")),
                  );
                } on ApiException catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message)),
                  );
                }
              },
              child: const Text(
                "Delete",
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openCompare() {
    if (assessments.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Save at least 2 skin assessments to compare scans over time.",
          ),
        ),
      );
      return;
    }

    String? previousId;
    String? currentId;

    if (selectedForCompare.length == 2) {
      final ids = selectedForCompare.toList();
      previousId = ids[0];
      currentId = ids[1];
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompareScans(
          previousAssessmentId: previousId,
          currentAssessmentId: currentId,
        ),
      ),
    );
  }

  void _toggleCompareSelection(String id) {
    setState(() {
      if (selectedForCompare.contains(id)) {
        selectedForCompare.remove(id);
      } else {
        if (selectedForCompare.length >= 2) {
          selectedForCompare.remove(selectedForCompare.first);
        }
        selectedForCompare.add(id);
      }
    });
  }

  Widget riskBadge(String risk) {
    final bg = _riskBg(risk);
    final fg = _riskFg(risk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            risk == "Low Risk"
                ? Icons.check_circle_outline
                : risk == "High Risk"
                    ? Icons.priority_high
                    : Icons.access_time,
            color: fg,
            size: 10,
          ),
          const SizedBox(width: 4),
          Text(
            risk,
            style: TextStyle(
              fontSize: 8,
              color: fg,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget assessmentCard(int index) {
    final item = assessments[index];
    final id = (item['_id'] ?? '').toString();
    final risk = (item['riskLevel'] ?? 'Low Risk').toString();
    final title = (item['title'] ?? 'Skin Assessment').toString();
    final location = (item['location'] ?? 'Unspecified area').toString();
    final confidence = (item['confidenceScore'] ?? 80).toString();
    final date = _formatDate(item['assessedAt'] ?? item['createdAt']);
    final imageUrl = ApiConfig.resolveImageUrl(
      item['originalImageUrl']?.toString(),
    );
    final isSelected = selectedForCompare.contains(id);

    return GestureDetector(
      onLongPress: id.isEmpty ? null : () => _toggleCompareSelection(id),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: isSelected ? primaryColor : const Color(0xFFE5DDDF),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 46,
                  width: 43,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E6DE),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.image_outlined,
                            color: Color(0xFF9D8A7B),
                            size: 22,
                          ),
                        )
                      : const Icon(
                          Icons.image_outlined,
                          color: Color(0xFF9D8A7B),
                          size: 22,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          riskBadge(risk),
                          if (item['isBookmarked'] == true) ...[
                            const SizedBox(width: 5),
                            Icon(Icons.bookmark, size: 12, color: primaryColor),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "$date  •  $confidence% confidence",
                        style: const TextStyle(
                          fontSize: 8,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    InkWell(
                      onTap: () => deleteAssessment(index),
                      child: const Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (id.isNotEmpty)
                      InkWell(
                        onTap: () => _toggleCompareSelection(id),
                        child: Icon(
                          isSelected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 15,
                          color: isSelected ? primaryColor : Colors.black38,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFEAE3E5)),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  location,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                ),
                GestureDetector(
                  onTap: () => _openAssessmentResults(item),
                  child: Text(
                    "View Details",
                    style: TextStyle(
                      fontSize: 8,
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "History",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        selectedForCompare.isNotEmpty
                            ? "${selectedForCompare.length}/2 selected for comparison"
                            : "${assessments.length} saved skin assessments",
                        style: const TextStyle(
                          fontSize: 8,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: _openCompare,
                    icon: const Icon(Icons.compare, size: 13),
                    label: Text(
                      selectedForCompare.length == 2
                          ? "Compare (2)"
                          : "Compare",
                      style: const TextStyle(fontSize: 9),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      minimumSize: const Size(0, 30),
                      side: const BorderSide(color: Color(0xFFE5DDDF)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 14, color: Color(0xFFEAE3E5)),
              if (loggedIn)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    height: 26,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final label = filters[idx];
                        final selected = activeFilter == label;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              activeFilter = label;
                            });
                            _loadAssessments();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? primaryColor
                                    : const Color(0xFFE5DDDF),
                              ),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: selected ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              Expanded(
                child: !loggedIn
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              "Sign in to view and compare your saved skin scans.",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(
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
                          ],
                        ),
                      )
                    : isLoading
                        ? const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : RefreshIndicator(
                            color: primaryColor,
                            onRefresh: _loadAssessments,
                            child: assessments.isEmpty
                                ? ListView(
                                    children: const [
                                      SizedBox(height: 140),
                                      Center(
                                        child: Text(
                                          "No saved assessments yet.",
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : ListView.builder(
                                    itemCount: assessments.length,
                                    itemBuilder: (context, index) {
                                      return assessmentCard(index);
                                    },
                                  ),
                          ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const SkinovaBottomNavigationBar(currentIndex: 2)
          : null,
    );
  }
}
