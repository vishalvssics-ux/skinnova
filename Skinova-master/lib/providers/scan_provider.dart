import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:image_picker/image_picker.dart';

/// Manages lesion image selection, backend quality check, and AI scan analysis.
class ScanProvider extends ChangeNotifier {
  final ImagePicker _picker = ImagePicker();

  XFile? _selectedXFile;
  Uint8List? _previewBytes;

  bool _isCheckingQuality = false;
  bool _isAnalyzing = false;

  String _qualityStatus = 'No image selected';
  bool _qualityPassed = false;
  String _lighting = '-';
  String _clarity = '-';
  String _framing = '-';
  String _qualityMessage = 'Select or capture a lesion photo to begin.';
  String? _errorMessage;

  XFile? get selectedXFile => _selectedXFile;
  Uint8List? get previewBytes => _previewBytes;
  bool get isCheckingQuality => _isCheckingQuality;
  bool get isAnalyzing => _isAnalyzing;
  String get qualityStatus => _qualityStatus;
  bool get qualityPassed => _qualityPassed;
  String get lighting => _lighting;
  String get clarity => _clarity;
  String get framing => _framing;
  String get qualityMessage => _qualityMessage;
  String? get errorMessage => _errorMessage;

  Future<void> pickImage(ImageSource source) async {
    _errorMessage = null;
    final XFile? image = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (image == null) return;

    _selectedXFile = image;
    _previewBytes = await image.readAsBytes();
    _qualityStatus = 'Checking...';
    _qualityPassed = false;
    _qualityMessage = 'Validating photo lighting, clarity, and framing...';
    notifyListeners();

    if (SessionManager.instance.isLoggedIn) {
      await _verifyQualityWithBackend(image);
    } else {
      _qualityStatus = 'Selected';
      _qualityPassed = true;
      _lighting = 'Pending';
      _clarity = 'Pending';
      _framing = 'Pending';
      _qualityMessage =
          'Image selected. Sign in when ready to run AI lesion screening.';
      notifyListeners();
    }
  }

  Future<void> _verifyQualityWithBackend(XFile image) async {
    _isCheckingQuality = true;
    notifyListeners();

    try {
      final res = await ApiService.checkImageQuality(image);
      final qc = res['qualityCheck'] as Map<String, dynamic>?;
      if (qc != null) {
        _qualityPassed = qc['passed'] != false;
        _qualityStatus = (qc['status'] ?? 'Quality Checked').toString();
        _lighting = (qc['lighting'] ?? '-').toString();
        _clarity = (qc['clarity'] ?? '-').toString();
        _framing = (qc['framing'] ?? '-').toString();
        _qualityMessage = (qc['message'] ??
                'Image validated. Confirm that the lesion is clearly visible.')
            .toString();
      }
    } on ApiException catch (e) {
      _qualityStatus = 'Check Unavailable';
      _qualityPassed = true;
      _qualityMessage = e.message;
    } finally {
      _isCheckingQuality = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> analyzeScan({
    required String location,
    required String notes,
  }) async {
    if (_selectedXFile == null) {
      _errorMessage = 'Please capture or upload a lesion image first.';
      notifyListeners();
      return null;
    }

    _isAnalyzing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.analyzeScan(
        imageFile: _selectedXFile!,
        location: location,
        notes: notes,
      );
      SessionManager.instance.notifyDataChanged();
      return res['assessment'] is Map
          ? Map<String, dynamic>.from(res['assessment'] as Map)
          : null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void reset() {
    _selectedXFile = null;
    _previewBytes = null;
    _isCheckingQuality = false;
    _isAnalyzing = false;
    _qualityStatus = 'No image selected';
    _qualityPassed = false;
    _lighting = '-';
    _clarity = '-';
    _framing = '-';
    _qualityMessage = 'Select or capture a lesion photo to begin.';
    _errorMessage = null;
    notifyListeners();
  }
}
