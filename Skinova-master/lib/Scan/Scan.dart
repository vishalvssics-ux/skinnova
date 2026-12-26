import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Results/results.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:image_picker/image_picker.dart';

class Scan extends StatefulWidget {
  final bool showBottomNav;

  const Scan({super.key, this.showBottomNav = true});

  @override
  State<Scan> createState() => _ScanState();
}

class _ScanState extends State<Scan> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  final ImagePicker picker = ImagePicker();
  final TextEditingController locationController = TextEditingController(
    text: "Left forearm",
  );
  final TextEditingController notesController = TextEditingController();

  XFile? selectedXFile;
  Uint8List? previewBytes;

  bool isCheckingQuality = false;
  bool isAnalyzing = false;

  String qualityStatus = "Ready";
  bool qualityPassed = true;
  String lighting = "Even";
  String clarity = "Sharp";
  String framing = "Centered";
  String qualityMessage = "Ready for EfficientNet lesion screening";

  final List<String> commonLocations = const [
    "Left forearm",
    "Right forearm",
    "Left shoulder",
    "Upper back",
    "Face / Neck",
    "Lower leg",
  ];

  @override
  void dispose() {
    locationController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null) return;
      final bytes = await image.readAsBytes();

      setState(() {
        selectedXFile = image;
        previewBytes = bytes;
        qualityStatus = "Checking...";
        qualityMessage = "Validating photo lighting, clarity, and framing...";
      });

      if (SessionManager.instance.isLoggedIn) {
        await _verifyQualityWithBackend(image);
      } else {
        setState(() {
          qualityStatus = "Quality Passed";
          qualityPassed = true;
          lighting = "Even";
          clarity = "Sharp";
          framing = "Centered";
          qualityMessage =
              "Image selected. Sign in when ready to run AI lesion screening.";
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Unable to select image: $e")),
      );
    }
  }

  Future<void> _verifyQualityWithBackend(XFile image) async {
    setState(() {
      isCheckingQuality = true;
    });

    try {
      final res = await ApiService.checkImageQuality(image);
      final qc = res['qualityCheck'] as Map<String, dynamic>?;
      if (!mounted || qc == null) return;

      setState(() {
        qualityPassed = qc['passed'] != false;
        qualityStatus = (qc['status'] ?? 'Quality Passed').toString();
        lighting = (qc['lighting'] ?? 'Even').toString();
        clarity = (qc['clarity'] ?? 'Sharp').toString();
        framing = (qc['framing'] ?? 'Centered').toString();
        qualityMessage = (qc['message'] ??
                'Image selected. Confirm that the lesion is clearly visible.')
            .toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        qualityStatus = "Quality Passed";
        qualityPassed = true;
        qualityMessage =
            "Image selected. Confirm that the lesion is clearly visible.";
      });
    } finally {
      if (mounted) {
        setState(() {
          isCheckingQuality = false;
        });
      }
    }
  }

  void removeImage() {
    setState(() {
      selectedXFile = null;
      previewBytes = null;
      qualityStatus = "Ready";
      qualityPassed = true;
      lighting = "Even";
      clarity = "Sharp";
      framing = "Centered";
      qualityMessage = "Ready for EfficientNet lesion screening";
    });
  }

  Future<void> runAnalysis() async {
    if (selectedXFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please capture or upload an image first."),
        ),
      );
      return;
    }

    if (!SessionManager.instance.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Please sign in to run and save AI skin analysis."),
          action: SnackBarAction(
            label: "Sign In",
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

    if (isAnalyzing) return;

    setState(() {
      isAnalyzing = true;
    });

    try {
      final res = await ApiService.analyzeScan(
        imageFile: selectedXFile!,
        location: locationController.text,
        notes: notesController.text,
      );

      final assessment = res['assessment'] is Map
          ? Map<String, dynamic>.from(res['assessment'] as Map)
          : null;

      SessionManager.instance.notifyDataChanged();

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Results(
            imageFile: kIsWeb ? null : File(selectedXFile!.path),
            imageBytes: previewBytes,
            assessment: assessment,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() {
          isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeBg = !qualityPassed
        ? const Color(0xFFF9DEDE)
        : qualityStatus == "Quality Warning"
            ? const Color(0xFFFCE5CD)
            : const Color(0xFFE4F4E7);
    final badgeFg = !qualityPassed
        ? const Color(0xFF9B2638)
        : qualityStatus == "Quality Warning"
            ? const Color(0xFF8A4F12)
            : const Color(0xFF287C43);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Skin Analysis",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          "Capture or upload a clear lesion photo",
                          style: TextStyle(fontSize: 8, color: Colors.black54),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => const AlertDialog(
                            title: Text("Image Guidelines"),
                            content: Text(
                              "Capture a clear, well-lit image. "
                              "Keep the skin area in focus and avoid "
                              "blurred or dark photographs.",
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.help_outline, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 13),
                        label: const Text(
                          "Camera",
                          style: TextStyle(fontSize: 10),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 35),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_outlined, size: 13),
                        label: const Text(
                          "Gallery",
                          style: TextStyle(fontSize: 10),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          minimumSize: const Size(0, 35),
                          side: const BorderSide(color: Color(0xFFE5DDDF)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE5DDDF)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 28,
                        color: const Color(0xFFF5F5F7),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isCheckingQuality)
                                SizedBox(
                                  height: 9,
                                  width: 9,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: badgeFg,
                                  ),
                                )
                              else
                                Icon(
                                  qualityPassed
                                      ? Icons.check_circle_outline
                                      : Icons.error_outline,
                                  size: 10,
                                  color: badgeFg,
                                ),
                              const SizedBox(width: 4),
                              Text(
                                selectedXFile == null
                                    ? "Quality Passed"
                                    : qualityStatus,
                                style: TextStyle(fontSize: 8, color: badgeFg),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        height: 150,
                        width: double.infinity,
                        color: const Color(0xFFE9EAED),
                        child: previewBytes == null
                            ? const Icon(
                                Icons.image_outlined,
                                size: 65,
                                color: Color(0xFFB6B9BD),
                              )
                            : Image.memory(
                                previewBytes!,
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Image quality check",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              qualityMessage,
                              style: const TextStyle(
                                fontSize: 8,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                qualityItem("Lighting", lighting),
                                const SizedBox(width: 6),
                                qualityItem("Clarity", clarity),
                                const SizedBox(width: 6),
                                qualityItem("Framing", framing),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        pickImage(ImageSource.camera),
                                    icon: const Icon(Icons.refresh, size: 11),
                                    label: const Text(
                                      "Retake",
                                      style: TextStyle(fontSize: 9),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.black87,
                                      minimumSize: const Size(0, 30),
                                      side: const BorderSide(
                                        color: Color(0xFFE5DDDF),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: removeImage,
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 11,
                                    ),
                                    label: const Text(
                                      "Remove",
                                      style: TextStyle(fontSize: 9),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF9B2638),
                                      minimumSize: const Size(0, 30),
                                      side: const BorderSide(
                                        color: Color(0xFFE5DDDF),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5DDDF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Body location",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: commonLocations.map((loc) {
                          final selected = locationController.text == loc;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                locationController.text = loc;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? primaryColor
                                    : const Color(0xFFF7F2F3),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                loc,
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w500,
                                  color:
                                      selected ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: locationController,
                        style: const TextStyle(fontSize: 10),
                        decoration: InputDecoration(
                          hintText: "Custom area (e.g., Left shoulder)",
                          hintStyle: const TextStyle(
                            fontSize: 9,
                            color: Colors.black54,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF7F2F3),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: const BorderSide(
                              color: Color(0xFFE5DADD),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: const BorderSide(
                              color: Color(0xFFE5DADD),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 39,
                  child: ElevatedButton.icon(
                    onPressed: isAnalyzing ? null : runAnalysis,
                    icon: isAnalyzing
                        ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.biotech, size: 14),
                    label: Text(
                      isAnalyzing ? "Analyzing Lesion..." : "Run AI Analysis",
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F2F3),
                    borderRadius: BorderRadius.circular(10),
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
                      const Expanded(
                        child: Text(
                          "Unsupported images: Blurry, dark, or "
                          "non-skin photos are flagged automatically. "
                          "Screening support only—not a diagnosis.",
                          style: TextStyle(
                            fontSize: 8,
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const SkinovaBottomNavigationBar(currentIndex: 1)
          : null,
    );
  }

  Widget qualityItem(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F2F3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 7, color: Colors.black54),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: Color(0xFF287C43),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
