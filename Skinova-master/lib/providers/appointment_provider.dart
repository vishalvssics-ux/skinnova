import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:intl/intl.dart';

/// Manages appointment booking state, doctor slots, and submission via API.
class AppointmentProvider extends ChangeNotifier {
  Map<String, dynamic>? _activeDoctor;
  Map<String, dynamic>? _activeAssessment;
  List<Map<String, String>> _dates = [];
  List<Map<String, dynamic>> _slots = [];

  int _selectedVisit = 0;
  int _selectedDate = 0;
  int _selectedTime = 0;
  bool _shareReport = true;

  bool _isInitializing = false;
  bool _isLoadingSlots = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _slotsError;

  Map<String, dynamic>? get activeDoctor => _activeDoctor;
  Map<String, dynamic>? get activeAssessment => _activeAssessment;
  List<Map<String, String>> get dates => _dates;
  List<Map<String, dynamic>> get slots => _slots;
  int get selectedVisit => _selectedVisit;
  int get selectedDate => _selectedDate;
  int get selectedTime => _selectedTime;
  bool get shareReport => _shareReport;
  bool get isInitializing => _isInitializing;
  bool get isLoadingSlots => _isLoadingSlots;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get slotsError => _slotsError;

  void setSelectedVisit(int index) {
    _selectedVisit = index;
    notifyListeners();
  }

  void setSelectedTime(int index) {
    _selectedTime = index;
    notifyListeners();
  }

  void setShareReport(bool value) {
    _shareReport = value;
    notifyListeners();
  }

  Future<void> initAppointment({
    Map<String, dynamic>? doctor,
    Map<String, dynamic>? sharedAssessment,
  }) async {
    _isInitializing = true;
    _errorMessage = null;
    _slotsError = null;
    _selectedVisit = 0;
    _selectedDate = 0;
    _selectedTime = 0;

    _activeDoctor = doctor != null ? Map<String, dynamic>.from(doctor) : null;
    _activeAssessment = sharedAssessment != null
        ? Map<String, dynamic>.from(sharedAssessment)
        : null;
    notifyListeners();

    try {
      if (_activeDoctor == null) {
        final docRes = await ApiService.getDoctors();
        final list = docRes['doctors'];
        if (list is List && list.isNotEmpty && list.first is Map) {
          _activeDoctor = Map<String, dynamic>.from(list.first as Map);
        }
      }

      if (_activeAssessment == null && SessionManager.instance.isLoggedIn) {
        final recentRes = await ApiService.getRecentAssessment();
        if (recentRes['assessment'] is Map) {
          _activeAssessment = Map<String, dynamic>.from(
            recentRes['assessment'] as Map,
          );
        }
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Unable to load appointment details.';
    }

    _generateUpcomingDates();
    _shareReport = _activeAssessment != null;
    _isInitializing = false;
    notifyListeners();

    await loadSlotsForSelectedDate();
  }

  void _generateUpcomingDates() {
    final availableDaysRaw = _activeDoctor?['availableDays'];
    final Set<String> allowedDays = availableDaysRaw is List
        ? availableDaysRaw.map((e) => e.toString()).toSet()
        : {'Mon', 'Tue', 'Wed', 'Thu', 'Fri'};

    final generated = <Map<String, String>>[];
    DateTime cursor = DateTime.now().add(const Duration(days: 1));
    int safety = 0;

    while (generated.length < 4 && safety < 21) {
      final dayShort = DateFormat('EEE').format(cursor);
      if (allowedDays.isEmpty || allowedDays.contains(dayShort)) {
        generated.add({
          'day': dayShort,
          'date': DateFormat('MMM d').format(cursor),
          'iso': DateFormat('yyyy-MM-dd').format(cursor),
        });
      }
      cursor = cursor.add(const Duration(days: 1));
      safety++;
    }

    _dates = generated;
    _selectedDate = 0;
  }

  Future<void> selectDate(int index) async {
    if (index < 0 || index >= _dates.length) return;
    _selectedDate = index;
    _selectedTime = 0;
    notifyListeners();
    await loadSlotsForSelectedDate();
  }

  Future<void> loadSlotsForSelectedDate() async {
    final docId = (_activeDoctor?['_id'] ?? '').toString();
    if (docId.isEmpty || _dates.isEmpty) {
      _slots = [];
      _slotsError = 'Select a dermatologist to view available slots.';
      notifyListeners();
      return;
    }

    _isLoadingSlots = true;
    _slotsError = null;
    notifyListeners();

    try {
      final res = await ApiService.getDoctorSlots(
        docId,
        _dates[_selectedDate]['iso']!,
      );
      final rawSlots = res['slots'];
      final parsed = rawSlots is List
          ? rawSlots
              .whereType<Map>()
              .map((s) => Map<String, dynamic>.from(s))
              .toList()
          : <Map<String, dynamic>>[];

      _slots = parsed;
      final firstAvailable = parsed.indexWhere((s) => s['isAvailable'] == true);
      _selectedTime = firstAvailable >= 0 ? firstAvailable : 0;
    } on ApiException catch (e) {
      _slots = [];
      _slotsError = e.message;
    } catch (_) {
      _slots = [];
      _slotsError = 'Unable to load available time slots.';
    } finally {
      _isLoadingSlots = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> submitAppointment({
    required String visitType,
    String? notes,
  }) async {
    final docId = (_activeDoctor?['_id'] ?? '').toString();
    if (docId.isEmpty) {
      _errorMessage = 'Please select a dermatologist first.';
      notifyListeners();
      return null;
    }

    if (_dates.isEmpty || _slots.isEmpty) {
      _errorMessage = 'No available date or time slot selected.';
      notifyListeners();
      return null;
    }

    final slot = _slots[_selectedTime];
    if (slot['isAvailable'] != true) {
      _errorMessage = 'Selected time slot is already booked.';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.createAppointment(
        doctorId: docId,
        assessmentId: _shareReport
            ? (_activeAssessment?['_id']?.toString())
            : null,
        visitType: visitType,
        appointmentDate: _dates[_selectedDate]['iso']!,
        timeSlot: (slot['timeSlot'] ?? '').toString(),
        shareAiReport: _shareReport && _activeAssessment != null,
        notes: notes,
      );
      SessionManager.instance.notifyDataChanged();
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
