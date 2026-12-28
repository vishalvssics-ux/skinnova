import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/Results/results.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/scan_provider.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class Scan extends StatefulWidget {
  final bool showBottomNav;

  const Scan({super.key, this.showBottomNav = true});

  @override
  State<Scan> createState() => _ScanState();
}

class _ScanState extends State<Scan> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  final TextEditingController locationController = TextEditingController(
    text: 'Left forearm',
  );
  final TextEditingController notesController = TextEditingController();

  final List<String> commonLocations = const [
    'Left forearm',
    'Right forearm',
    'Left shoulder',
    'Upper back',
    'Face / Neck',
    'Lower leg',
  ];

  @override
  void dispose() {
    locationController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      await context.read<ScanProvider>().pickImage(source);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to select image: $e')),
      );
    }
  }

  Future<void> runAnalysis() async {
    final scanProvider = context.read<ScanProvider>();
    final session = context.read<SessionManager>();

    if (scanProvider.selectedXFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture or upload an image first.'),
        ),
      );
      return;
    }

    if (!session.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please sign in to run and save AI skin analysis.'),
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

    if (scanProvider.isAnalyzing) return;

    final selectedFile = scanProvider.selectedXFile!;
    final bytes = scanProvider.previewBytes;

    final assessment = await scanProvider.analyzeScan(
      location: locationController.text,
      notes: notesController.text,
    );

    if (!mounted) return;

    if (assessment != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Results(
            imageFile: kIsWeb ? null : File(selectedFile.path),
            imageBytes: bytes,
            assessment: assessment,
          ),
        ),
      );
    } else if (scanProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(scanProvider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scan = context.watch<ScanProvider>();

    final badgeBg = scan.selectedXFile == null
        ? const Color(0xFFF0EDF0)
        : !scan.qualityPassed
            ? const Color(0xFFF9DEDE)
            : scan.qualityStatus == 'Quality Warning'
                ? const Color(0xFFFCE5CD)
                : const Color(0xFFE4F4E7);
    final badgeFg = scan.selectedXFile == null
        ? Colors.black54
        : !scan.qualityPassed
            ? const Color(0xFF9B2638)
            : scan.qualityStatus == 'Quality Warning'
                ? const Color(0xFF8A4F12)
                : const Color(0xFF287C43);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                          'Skin Analysis',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Capture or upload a clear lesion photo',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => const AlertDialog(
                            title: Text('Image Guidelines'),
                            content: Text(
                              'Capture a clear, well-lit image. '
                              'Keep the skin area in focus and avoid '
                              'blurred or dark photographs.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.help_outline, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 17),
                        label: const Text(
                          'Camera',
                          style: TextStyle(fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 40),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_outlined, size: 17),
                        label: const Text(
                          'Gallery',
                          style: TextStyle(fontSize: 13),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          minimumSize: const Size(0, 40),
                          side: const BorderSide(color: Color(0xFFE5DDDF)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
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
                        height: 34,
                        color: const Color(0xFFF5F5F7),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (scan.isCheckingQuality)
                                SizedBox(
                                  height: 11,
                                  width: 11,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: badgeFg,
                                  ),
                                )
                              else
                                Icon(
                                  scan.selectedXFile == null
                                      ? Icons.info_outline
                                      : scan.qualityPassed
                                          ? Icons.check_circle_outline
                                          : Icons.error_outline,
                                  size: 13,
                                  color: badgeFg,
                                ),
                              const SizedBox(width: 5),
                              Text(
                                scan.qualityStatus,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: badgeFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        height: 160,
                        width: double.infinity,
                        color: const Color(0xFFE9EAED),
                        child: scan.previewBytes == null
                            ? const Icon(
                                Icons.image_outlined,
                                size: 65,
                                color: Color(0xFFB6B9BD),
                              )
                            : Image.memory(
                                scan.previewBytes!,
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Image quality check',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              scan.qualityMessage,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 9),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                qualityItem('Lighting', scan.lighting),
                                const SizedBox(width: 6),
                                qualityItem('Clarity', scan.clarity),
                                const SizedBox(width: 6),
                                qualityItem('Framing', scan.framing),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        pickImage(ImageSource.camera),
                                    icon: const Icon(Icons.refresh, size: 15),
                                    label: const Text(
                                      'Retake',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.black87,
                                      minimumSize: const Size(0, 36),
                                      side: const BorderSide(
                                        color: Color(0xFFE5DDDF),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        context.read<ScanProvider>().reset(),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Remove',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF9B2638),
                                      minimumSize: const Size(0, 36),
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
                const SizedBox(height: 11),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5DDDF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Body location',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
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
                                horizontal: 11,
                                vertical: 6,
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
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color:
                                      selected ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 9),
                      TextField(
                        controller: locationController,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'Custom area (e.g., Left shoulder)',
                          hintStyle: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF7F2F3),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 10,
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
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: scan.isAnalyzing ? null : runAnalysis,
                    icon: scan.isAnalyzing
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.biotech, size: 17),
                    label: Text(
                      scan.isAnalyzing
                          ? 'Analyzing Lesion...'
                          : 'Run AI Analysis',
                      style: const TextStyle(
                        fontSize: 13.5,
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
                const SizedBox(height: 11),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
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
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Unsupported images: Blurry, dark, or '
                          'non-skin photos are flagged automatically. '
                          'Screening support only—not a diagnosis.',
                          style: TextStyle(
                            fontSize: 11.5,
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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F2F3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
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
