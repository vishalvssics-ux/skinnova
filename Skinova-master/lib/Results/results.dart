import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Doctors/doctors.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/assessment_provider.dart';
import 'package:flutter_skinova_/services/api_config.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class Results extends StatefulWidget {
  final File? imageFile;
  final Uint8List? imageBytes;
  final Map<String, dynamic>? assessment;

  const Results({
    super.key,
    this.imageFile,
    this.imageBytes,
    this.assessment,
  });

  @override
  State<Results> createState() => _ResultsState();
}

class _ResultsState extends State<Results> {
  final Color primaryColor = const Color(0xFF451329);
  bool showGradCAM = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AssessmentProvider>();
      if (widget.assessment != null) {
        provider.setCurrentAssessment(widget.assessment);
        final id = (widget.assessment?['_id'] ?? '').toString();
        if (id.isNotEmpty) {
          provider.refreshAssessmentById(id);
        }
      } else {
        provider.loadRecentAsCurrent();
      }
    });
  }

  void _editAssessmentDialog(Map<String, dynamic> currentAssessment) {
    final id = (currentAssessment['_id'] ?? '').toString();
    if (id.isEmpty) return;

    final locCtrl = TextEditingController(
      text: (currentAssessment['location'] ?? '').toString(),
    );
    final notesCtrl = TextEditingController(
      text: (currentAssessment['notes'] ?? '').toString(),
    );

    showDialog(
      context: context,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            title: const Text(
              'Edit Assessment Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: locCtrl,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(labelText: 'Body location'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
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
                        final provider = context.read<AssessmentProvider>();
                        final ok = await provider.updateAssessment(
                          id,
                          location: locCtrl.text,
                          notes: notesCtrl.text,
                        );
                        if (!mounted) return;
                        if (ok) {
                          if (ctx.mounted) Navigator.pop(ctx);
                        } else {
                          setModalState(() => saving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                provider.errorMessage ?? 'Unable to update.',
                              ),
                            ),
                          );
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _toggleBookmark(Map<String, dynamic> currentAssessment) async {
    final id = (currentAssessment['_id'] ?? '').toString();
    if (id.isEmpty) return;

    final provider = context.read<AssessmentProvider>();
    if (provider.isTogglingBookmark) return;

    final ok = await provider.toggleBookmark(id);
    if (!mounted) return;

    if (ok) {
      final isNowBookmarked =
          provider.currentAssessment?['isBookmarked'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isNowBookmarked ? 'Assessment bookmarked' : 'Bookmark removed',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Unable to update bookmark'),
        ),
      );
    }
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString());
    if (dt == null) return raw.toString();
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  Widget _buildImagePreview(Map<String, dynamic>? currentAssessment) {
    final targetPath = showGradCAM
        ? (currentAssessment?['gradCamImageUrl'] ??
                currentAssessment?['originalImageUrl'])
            ?.toString()
        : currentAssessment?['originalImageUrl']?.toString();

    final resolvedUrl = ApiConfig.resolveImageUrl(targetPath);

    Widget baseImage;
    if (widget.imageBytes != null) {
      baseImage = Image.memory(
        widget.imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (widget.imageFile != null) {
      baseImage = Image.file(
        widget.imageFile!,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (resolvedUrl.isNotEmpty) {
      baseImage = Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, _, _) => _placeholderBox(),
      );
    } else {
      baseImage = _placeholderBox();
    }

    if (!showGradCAM) return baseImage;

    return Stack(
      fit: StackFit.expand,
      children: [
        baseImage,
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: const [
                  Color(0x88FF3D00),
                  Color(0x55FFC107),
                  Color(0x2200E5FF),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.35, 0.7, 1.0],
                radius: 0.65,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _placeholderBox() {
    return Container(
      color: const Color(0xFFF1DFCF),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 48,
        color: Color(0xFF9D8A7B),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AssessmentProvider>();
    final data = provider.currentAssessment ?? widget.assessment;

    if (provider.isLoadingDetail && data == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFAF7F8),
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (data == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAF7F8),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    height: 32,
                    width: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE5DDDF)),
                    ),
                    child: const Icon(Icons.arrow_back, size: 17),
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'No assessment data available. Run a scan to view AI results.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: Colors.black54),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: const SkinovaBottomNavigationBar(currentIndex: 1),
      );
    }

    final isBookmarked = data['isBookmarked'] == true;
    final risk = (data['riskLevel'] ?? 'Unknown').toString();
    final title = (data['title'] ?? 'Skin Assessment').toString();
    final location = (data['location'] ?? '').toString();
    final confidenceNum = (data['confidenceScore'] as num?)?.toDouble() ?? 0.0;
    final modelName = (data['modelName'] ?? '').toString();
    final gradCamExplanation = (data['gradCamExplanation'] ?? '').toString();
    final recommendation = (data['recommendation'] ?? '').toString();
    final disclaimer = (data['disclaimer'] ??
            'Medical disclaimer: AI predictions are preliminary screening support, not a medical diagnosis.')
        .toString();
    final assessedDate = _formatDate(data['assessedAt'] ?? data['createdAt']);
    final followUpDate = _formatDate(data['nextFollowUpDate']);

    final Color riskBg = risk == 'Low Risk'
        ? const Color(0xFFE4F4E7)
        : risk == 'High Risk'
            ? const Color(0xFFF9DEDE)
            : const Color(0xFFFCE5CD);

    final Color riskFg = risk == 'Low Risk'
        ? const Color(0xFF287C43)
        : risk == 'High Risk'
            ? const Color(0xFF9B2638)
            : const Color(0xFF8A4F12);

    final IconData riskIcon = risk == 'Low Risk'
        ? Icons.check_circle_outline
        : risk == 'High Risk'
            ? Icons.priority_high
            : Icons.access_time;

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
                        height: 32,
                        width: 32,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE5DDDF)),
                        ),
                        child: const Icon(Icons.arrow_back, size: 17),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AI Results',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (location.isNotEmpty) location,
                              if (assessedDate.isNotEmpty) assessedDate,
                            ].join(' • '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if ((data['_id'] ?? '').toString().isNotEmpty)
                      IconButton(
                        tooltip: 'Edit location & notes',
                        onPressed: () => _editAssessmentDialog(data),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: primaryColor,
                        ),
                      ),
                    IconButton(
                      onPressed: () => _toggleBookmark(data),
                      icon: Icon(
                        isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        size: 22,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5DDDF)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 165,
                        width: double.infinity,
                        child: _buildImagePreview(data),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Container(
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F2F3),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          showGradCAM = true;
                                        });
                                      },
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: showGradCAM
                                              ? primaryColor
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          'Grad-CAM',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: showGradCAM
                                                ? Colors.white
                                                : Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          showGradCAM = false;
                                        });
                                      },
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: !showGradCAM
                                              ? primaryColor
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          'Original Photo',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: !showGradCAM
                                                ? Colors.white
                                                : Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              showGradCAM
                                  ? gradCamExplanation
                                  : 'Original uploaded skin lesion image.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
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
                              modelName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: riskBg,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              children: [
                                Icon(riskIcon, size: 13, color: riskFg),
                                const SizedBox(width: 5),
                                Text(
                                  risk,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: riskFg,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Model confidence',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            '${confidenceNum.round()}%',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: (confidenceNum / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: const Color(0xFFEAE3E5),
                          valueColor: AlwaysStoppedAnimation(riskFg),
                        ),
                      ),
                      if (recommendation.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: riskBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Recommended next step',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: riskFg,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                recommendation,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: riskFg,
                                  height: 1.5,
                                ),
                              ),
                              if (followUpDate.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Recommended follow-up by: $followUpDate',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: riskFg,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    Doctors(sharedAssessment: data),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_box_outlined, size: 16),
                          label: const Text(
                            'Find Nearby Dermatologist',
                            style: TextStyle(
                              fontSize: 12.5,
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
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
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
                        size: 16,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          disclaimer,
                          style: const TextStyle(
                            fontSize: 11.5,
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
      bottomNavigationBar: const SkinovaBottomNavigationBar(currentIndex: 1),
    );
  }
}
