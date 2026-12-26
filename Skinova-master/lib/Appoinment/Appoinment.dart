import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';

class Appointment extends StatefulWidget {
  final Map<String, dynamic>? doctor;
  final Map<String, dynamic>? sharedAssessment;

  const Appointment({
    super.key,
    this.doctor,
    this.sharedAssessment,
  });

  @override
  State<Appointment> createState() => _AppointmentState();
}

class _AppointmentState extends State<Appointment> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  Map<String, dynamic>? activeDoctor;
  Map<String, dynamic>? activeAssessment;

  int selectedVisit = 0;
  int selectedDate = 0;
  int selectedTime = 0;
  bool shareReport = true;
  final TextEditingController notesController = TextEditingController();

  bool isInitializing = true;
  bool isLoadingSlots = false;
  bool isSubmitting = false;

  List<Map<String, String>> dates = [];
  List<Map<String, dynamic>> slots = [];

  @override
  void initState() {
    super.initState();
    _initAppointmentScreen();
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  Future<void> _initAppointmentScreen() async {
    activeDoctor = widget.doctor != null
        ? Map<String, dynamic>.from(widget.doctor!)
        : null;
    activeAssessment = widget.sharedAssessment != null
        ? Map<String, dynamic>.from(widget.sharedAssessment!)
        : null;

    try {
      if (activeDoctor == null) {
        final docRes = await ApiService.getDoctors();
        final list = docRes['doctors'];
        if (list is List && list.isNotEmpty && list.first is Map) {
          activeDoctor = Map<String, dynamic>.from(list.first as Map);
        }
      }

      if (activeAssessment == null && SessionManager.instance.isLoggedIn) {
        final recentRes = await ApiService.getRecentAssessment();
        if (recentRes['assessment'] is Map) {
          activeAssessment = Map<String, dynamic>.from(
            recentRes['assessment'] as Map,
          );
        }
      }
    } catch (_) {
      // Handled gracefully with UI fallbacks
    }

    _generateUpcomingDates();

    if (!mounted) return;
    setState(() {
      shareReport = activeAssessment != null;
      isInitializing = false;
    });

    await _loadSlotsForSelectedDate();
  }

  void _generateUpcomingDates() {
    final availableDaysRaw = activeDoctor?['availableDays'];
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

    dates = generated;
    selectedDate = 0;
  }

  Future<void> _loadSlotsForSelectedDate() async {
    final docId = (activeDoctor?['_id'] ?? '').toString();
    if (docId.isEmpty || dates.isEmpty) {
      setState(() {
        slots = [
          {'timeSlot': '09:30 AM', 'isAvailable': true},
          {'timeSlot': '11:15 AM', 'isAvailable': true},
          {'timeSlot': '02:00 PM', 'isAvailable': true},
          {'timeSlot': '04:15 PM', 'isAvailable': true},
        ];
      });
      return;
    }

    setState(() {
      isLoadingSlots = true;
    });

    try {
      final res = await ApiService.getDoctorSlots(
        docId,
        dates[selectedDate]['iso']!,
      );
      final rawSlots = res['slots'];
      if (!mounted) return;

      final parsed = rawSlots is List
          ? rawSlots
              .whereType<Map>()
              .map((s) => Map<String, dynamic>.from(s))
              .toList()
          : <Map<String, dynamic>>[];

      int firstAvailable = parsed.indexWhere((s) => s['isAvailable'] != false);
      if (firstAvailable < 0) firstAvailable = 0;

      setState(() {
        slots = parsed;
        selectedTime = firstAvailable;
        isLoadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        slots = [
          {'timeSlot': '09:30 AM', 'isAvailable': true},
          {'timeSlot': '11:15 AM', 'isAvailable': true},
          {'timeSlot': '02:00 PM', 'isAvailable': true},
          {'timeSlot': '04:15 PM', 'isAvailable': true},
        ];
        selectedTime = 0;
        isLoadingSlots = false;
      });
    }
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget doctorCard() {
    final category =
        (activeDoctor?['category'] ?? 'Board-Certified Dermatologist')
            .toString();
    final name = (activeDoctor?['name'] ?? 'Dr. Karthik S, MD').toString();
    final address =
        (activeDoctor?['address'] ?? '420 Oakridge Medical Plaza, Suite 3B')
            .toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE5DDDF)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 8,
                    color: Color(0xFF66526B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                ),
              ],
            ),
          ),
          Container(
            height: 35,
            width: 35,
            decoration: BoxDecoration(
              color: const Color(0xFFF4E3E8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.medical_services_outlined,
              color: primaryColor,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget visitTypeCard({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = selectedVisit == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedVisit = index;
          });
        },
        child: Container(
          height: 65,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected ? primaryColor : const Color(0xFFE5DDDF),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : Colors.black87,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 8,
                  color: isSelected ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget dateCard(int index) {
    final bool isSelected = selectedDate == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedDate = index;
          });
          _loadSlotsForSelectedDate();
        },
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? primaryColor : const Color(0xFFE5DDDF),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dates[index]["day"]!,
                style: TextStyle(
                  fontSize: 8,
                  color: isSelected ? Colors.white : Colors.black54,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dates[index]["date"]!,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget timeCard(int index) {
    final slot = slots[index];
    final label = (slot['timeSlot'] ?? '').toString();
    final available = slot['isAvailable'] != false;
    final bool isSelected = selectedTime == index && available;

    return Expanded(
      child: GestureDetector(
        onTap: !available
            ? null
            : () {
                setState(() {
                  selectedTime = index;
                });
              },
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: !available
                ? const Color(0xFFF0EDEE)
                : isSelected
                    ? const Color(0xFFF4E1E7)
                    : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFB98A9E)
                  : const Color(0xFFE5DDDF),
            ),
          ),
          child: Text(
            available ? label : "$label (Booked)",
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
              color: available ? Colors.black87 : Colors.black38,
            ),
          ),
        ),
      ),
    );
  }

  Widget screeningCard() {
    if (activeAssessment == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: const Text(
          "No saved AI screening report available to attach yet.",
          style: TextStyle(fontSize: 9, color: Colors.black54),
        ),
      );
    }

    final title =
        (activeAssessment?['title'] ?? 'Skin Screening Report').toString();
    final risk = (activeAssessment?['riskLevel'] ?? 'Moderate Risk').toString();
    final rawDate =
        activeAssessment?['assessedAt'] ?? activeAssessment?['createdAt'];
    final parsed =
        rawDate != null ? DateTime.tryParse(rawDate.toString()) : null;
    final dateStr =
        parsed != null ? DateFormat('MMM d').format(parsed.toLocal()) : '';

    return GestureDetector(
      onTap: () {
        setState(() {
          shareReport = !shareReport;
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: Row(
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFEAD5C4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.image_outlined,
                size: 18,
                color: Color(0xFF8B634D),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr.isNotEmpty ? "$dateStr  ·  $risk" : risk,
                    style: const TextStyle(fontSize: 8, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(
              shareReport ? Icons.check_circle : Icons.circle_outlined,
              color: shareReport ? primaryColor : Colors.black38,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  void confirmAppointment() {
    if (!SessionManager.instance.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Please sign in to book an appointment."),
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

    if (activeDoctor == null || dates.isEmpty || slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Doctor schedule is not available yet.")),
      );
      return;
    }

    final chosenSlot = slots[selectedTime];
    if (chosenSlot['isAvailable'] == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an available time slot.")),
      );
      return;
    }

    final doctorName = (activeDoctor?['name'] ?? 'Dermatologist').toString();
    final visitType = selectedVisit == 0 ? "In-Person" : "Video Consult";
    final dateDisplay =
        "${dates[selectedDate]["day"]}, ${dates[selectedDate]["date"]}";
    final isoDate = dates[selectedDate]["iso"]!;
    final slotLabel = (chosenSlot['timeSlot'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Confirm Appointment",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Your appointment details:",
                style: TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 10),
              Text(
                "Doctor: $doctorName",
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 6),
              Text(
                "Visit: $visitType",
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 6),
              Text(
                "Date: $dateDisplay",
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 6),
              Text(
                "Time: $slotLabel",
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 6),
              Text(
                "Share AI report: ${shareReport && activeAssessment != null ? "Yes" : "No"}",
                style: const TextStyle(fontSize: 10),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text("Cancel", style: TextStyle(color: primaryColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _submitAppointment(
                  doctorId: (activeDoctor?['_id'] ?? '').toString(),
                  visitType: visitType,
                  appointmentDate: isoDate,
                  timeSlot: slotLabel,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text("Confirm", style: TextStyle(fontSize: 10)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitAppointment({
    required String doctorId,
    required String visitType,
    required String appointmentDate,
    required String timeSlot,
  }) async {
    setState(() {
      isSubmitting = true;
    });

    try {
      final res = await ApiService.createAppointment(
        doctorId: doctorId,
        visitType: visitType,
        appointmentDate: appointmentDate,
        timeSlot: timeSlot,
        shareAiReport: shareReport && activeAssessment != null,
        assessmentId: activeAssessment?['_id']?.toString(),
        notes: notesController.text.trim(),
      );

      SessionManager.instance.notifyDataChanged();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] as String?) ??
                "Appointment request submitted successfully.",
          ),
        ),
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      _loadSlotsForSelectedDate();
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clinicSubtitle =
        (activeDoctor?['clinic'] ?? 'City Dermatology & Laser Center')
            .toString();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFEAE3E5))),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      height: 29,
                      width: 29,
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
                          "Book Appointment",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          clinicSubtitle,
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
            ),
            Expanded(
              child: isInitializing
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          doctorCard(),
                          const SizedBox(height: 15),
                          sectionTitle("Visit type"),
                          Row(
                            children: [
                              visitTypeCard(
                                index: 0,
                                icon: Icons.medical_services_outlined,
                                title: "In-Person",
                                subtitle: "Dermoscopy exam",
                              ),
                              const SizedBox(width: 8),
                              visitTypeCard(
                                index: 1,
                                icon: Icons.video_call_outlined,
                                title: "Video Consult",
                                subtitle: "Initial review",
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          sectionTitle("Select date & time"),
                          Row(
                            children: [
                              for (int i = 0; i < dates.length; i++) ...[
                                dateCard(i),
                                if (i != dates.length - 1)
                                  const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (isLoadingSlots)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            for (int i = 0; i < slots.length; i += 2) ...[
                              Row(
                                children: [
                                  timeCard(i),
                                  const SizedBox(width: 7),
                                  if (i + 1 < slots.length)
                                    timeCard(i + 1)
                                  else
                                    const Expanded(child: SizedBox()),
                                ],
                              ),
                              if (i + 2 < slots.length)
                                const SizedBox(height: 7),
                            ],
                          ],
                          const SizedBox(height: 16),
                          sectionTitle("Share AI screening with doctor"),
                          screeningCard(),
                          const SizedBox(height: 12),
                          sectionTitle("Reason or notes (optional)"),
                          TextField(
                            controller: notesController,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 9.5),
                            decoration: InputDecoration(
                              hintText:
                                  "Describe symptoms, duration, or changes noticed...",
                              hintStyle: const TextStyle(
                                fontSize: 8.5,
                                color: Colors.black54,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.all(10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5DDDF),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5DDDF),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            height: 41,
                            child: ElevatedButton.icon(
                              onPressed:
                                  isSubmitting ? null : confirmAppointment,
                              icon: isSubmitting
                                  ? const SizedBox(
                                      height: 14,
                                      width: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.calendar_month_outlined,
                                      size: 14,
                                    ),
                              label: Text(
                                isSubmitting
                                    ? "Booking..."
                                    : "Confirm Appointment",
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
                          const SizedBox(height: 15),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const SkinovaBottomNavigationBar(currentIndex: 0),
    );
  }
}
