import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_skinova_/Doctors/doctors.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/services/api_config.dart';
import 'package:flutter_skinova_/services/api_service.dart';

class CompareScans extends StatefulWidget {
  final String? previousAssessmentId;
  final String? currentAssessmentId;

  const CompareScans({
    super.key,
    this.previousAssessmentId,
    this.currentAssessmentId,
  });

  @override
  State<CompareScans> createState() => _CompareScansState();
}

class _CompareScansState extends State<CompareScans> {
  final Color primaryColor = const Color(0xFF451329);

  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic>? comparison;

  @override
  void initState() {
    super.initState();
    _loadComparison();
  }

  Future<void> _loadComparison() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final res = await ApiService.compareScans(
        previousAssessmentId: widget.previousAssessmentId,
        currentAssessmentId: widget.currentAssessmentId,
      );

      if (!mounted) return;
      setState(() {
        comparison = res['comparison'] is Map
            ? Map<String, dynamic>.from(res['comparison'] as Map)
            : null;
        isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.message;
        isLoading = false;
      });
    }
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return "";
    final dt = DateTime.tryParse(raw.toString());
    if (dt == null) return raw.toString();
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  Widget _scanThumbnail(Map<String, dynamic> scan, bool current) {
    final imageUrl = ApiConfig.resolveImageUrl(
      scan['originalImageUrl']?.toString(),
    );

    if (imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 90,
          width: double.infinity,
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallbackIllustration(current),
          ),
        ),
      );
    }

    return _fallbackIllustration(current);
  }

  Widget _fallbackIllustration(bool current) {
    return Container(
      height: 90,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1DFCF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 55,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFEBC9AD),
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          if (current)
            Container(
              height: 22,
              width: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF9B4B21),
                border: Border.all(
                  color: const Color(0xFFD49B52),
                  width: 4,
                ),
              ),
            )
          else
            Container(
              height: 8,
              width: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF70402A),
              ),
            ),
        ],
      ),
    );
  }

  Widget riskBadge(String risk) {
    final Color bg = risk == "Low Risk"
        ? const Color(0xFFE2F3E5)
        : risk == "High Risk"
            ? const Color(0xFFF9DEDE)
            : const Color(0xFFFCE5CD);
    final Color fg = risk == "Low Risk"
        ? const Color(0xFF287C43)
        : risk == "High Risk"
            ? const Color(0xFF9B2638)
            : const Color(0xFF8A4F12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        risk,
        style: TextStyle(
          fontSize: 8,
          color: fg,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget comparisonCard({
    required String label,
    required Map<String, dynamic> scan,
    required bool current,
  }) {
    final date = _formatDate(scan['assessedAt'] ?? scan['createdAt']);
    final risk = (scan['riskLevel'] ?? 'Low Risk').toString();
    final confidence = "${scan['confidenceScore'] ?? 80}%";

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _scanThumbnail(scan, current),
            const SizedBox(height: 7),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              date,
              style: const TextStyle(fontSize: 8, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            riskBadge(risk),
            const SizedBox(height: 5),
            Text(
              "$confidence conf.",
              style: const TextStyle(fontSize: 8, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  void findDermatologist(Map<String, dynamic>? currentScan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Doctors(sharedAssessment: currentScan),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prevScan = comparison?['previousScan'] is Map
        ? Map<String, dynamic>.from(comparison!['previousScan'] as Map)
        : null;
    final currScan = comparison?['currentScan'] is Map
        ? Map<String, dynamic>.from(comparison!['currentScan'] as Map)
        : null;
    final location = (comparison?['location'] ?? 'Skin area').toString();
    final intervalLabel = (comparison?['intervalLabel'] ?? '').toString();
    final observedChanges =
        (comparison?['observedChangesSummary'] ?? '').toString();
    final disclaimer = (comparison?['disclaimer'] ??
            'Screening support only: Comparison highlights visual changes for your clinician and is not a medical diagnosis.')
        .toString();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F8),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        height: 30,
                        width: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE5DDDF)),
                        ),
                        child: const Icon(Icons.arrow_back, size: 16),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Compare Scans",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            intervalLabel.isNotEmpty
                                ? "$location • $intervalLabel"
                                : location,
                            style: const TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (errorMessage != null ||
                    prevScan == null ||
                    currScan == null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5DDDF)),
                    ),
                    child: Text(
                      errorMessage ?? "Unable to compare scans.",
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black87,
                      ),
                    ),
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      comparisonCard(
                        label: "Previous",
                        scan: prevScan,
                        current: false,
                      ),
                      const SizedBox(width: 9),
                      comparisonCard(
                        label: "Current",
                        scan: currScan,
                        current: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFFE5DDDF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Observed changes",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFF9B741F),
                              size: 15,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                observedChanges,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: Colors.black87,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 36,
                          child: ElevatedButton.icon(
                            onPressed: () => findDermatologist(currScan),
                            icon: const Icon(Icons.add_box_outlined, size: 13),
                            label: const Text(
                              "Find Nearby Dermatologist",
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F2F3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5DDDF)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: primaryColor,
                        size: 13,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          disclaimer,
                          style: const TextStyle(
                            fontSize: 8,
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const SkinovaBottomNavigationBar(currentIndex: 2),
    );
  }
}
