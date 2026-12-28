import 'package:flutter/material.dart';
import 'package:flutter_skinova_/Login/login.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/appointment_provider.dart';
import 'package:flutter_skinova_/services/session_manager.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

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

  final TextEditingController notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().initAppointment(
            doctor: widget.doctor,
            sharedAssessment: widget.sharedAssessment,
          );
    });
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget doctorCard(Map<String, dynamic>? activeDoctor) {
    final category = (activeDoctor?['category'] ?? 'Dermatology').toString();
    final name = (activeDoctor?['name'] ?? 'Select Dermatologist').toString();
    final address = (activeDoctor?['address'] ?? '').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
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
                    fontSize: 12,
                    color: Color(0xFF66526B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    address,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF4E3E8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.medical_services_outlined,
              color: primaryColor,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget visitTypeCard({
    required AppointmentProvider provider,
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = provider.selectedVisit == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => provider.setSelectedVisit(index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected ? primaryColor : const Color(0xFFE5DDDF),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.black87,
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isSelected ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget dateCard(AppointmentProvider provider, int index) {
    final bool isSelected = provider.selectedDate == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => provider.selectDate(index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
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
                provider.dates[index]['day']!,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isSelected ? Colors.white : Colors.black54,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                provider.dates[index]['date']!,
                style: TextStyle(
                  fontSize: 12.5,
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

  Widget timeCard(AppointmentProvider provider, int index) {
    final slot = provider.slots[index];
    final label = (slot['timeSlot'] ?? '').toString();
    final available = slot['isAvailable'] != false;
    final bool isSelected = provider.selectedTime == index && available;

    return Expanded(
      child: GestureDetector(
        onTap: !available ? null : () => provider.setSelectedTime(index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
            available ? label : '$label (Booked)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: available ? Colors.black87 : Colors.black38,
            ),
          ),
        ),
      ),
    );
  }

  Widget screeningCard(AppointmentProvider provider) {
    final activeAssessment = provider.activeAssessment;
    if (activeAssessment == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: const Text(
          'No saved AI screening report available to attach yet.',
          style: TextStyle(fontSize: 12.5, color: Colors.black54),
        ),
      );
    }

    final title =
        (activeAssessment['title'] ?? 'Skin Screening Report').toString();
    final risk = (activeAssessment['riskLevel'] ?? 'Moderate Risk').toString();
    final rawDate =
        activeAssessment['assessedAt'] ?? activeAssessment['createdAt'];
    final parsed =
        rawDate != null ? DateTime.tryParse(rawDate.toString()) : null;
    final dateStr =
        parsed != null ? DateFormat('MMM d').format(parsed.toLocal()) : '';

    return GestureDetector(
      onTap: () => provider.setShareReport(!provider.shareReport),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DDDF)),
        ),
        child: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFEAD5C4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.image_outlined,
                size: 20,
                color: Color(0xFF8B634D),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr.isNotEmpty ? '$dateStr  ·  $risk' : risk,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(
              provider.shareReport ? Icons.check_circle : Icons.circle_outlined,
              color: provider.shareReport ? primaryColor : Colors.black38,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void confirmAppointment(AppointmentProvider provider) {
    final session = context.read<SessionManager>();
    if (!session.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please sign in to book an appointment.'),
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

    if (provider.activeDoctor == null ||
        provider.dates.isEmpty ||
        provider.slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor schedule is not available yet.')),
      );
      return;
    }

    final chosenSlot = provider.slots[provider.selectedTime];
    if (chosenSlot['isAvailable'] == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an available time slot.')),
      );
      return;
    }

    final doctorName =
        (provider.activeDoctor?['name'] ?? 'Dermatologist').toString();
    final visitType =
        provider.selectedVisit == 0 ? 'In-Person' : 'Video Consult';
    final dateDisplay =
        '${provider.dates[provider.selectedDate]['day']}, ${provider.dates[provider.selectedDate]['date']}';
    final slotLabel = (chosenSlot['timeSlot'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Confirm Appointment',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your appointment details:',
                style: TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 10),
              Text('Doctor: $doctorName', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Text('Visit: $visitType', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Text('Date: $dateDisplay', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Text('Time: $slotLabel', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Text(
                'Share AI report: ${provider.shareReport && provider.activeAssessment != null ? 'Yes' : 'No'}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: primaryColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final res = await provider.submitAppointment(
                  visitType: visitType,
                  notes: notesController.text.trim(),
                );
                if (!mounted) return;
                if (res != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        (res['message'] as String?) ??
                            'Appointment request submitted successfully.',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        provider.errorMessage ??
                            'Unable to submit appointment.',
                      ),
                    ),
                  );
                  provider.loadSlotsForSelectedDate();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm', style: TextStyle(fontSize: 13)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();
    final clinicSubtitle =
        (provider.activeDoctor?['clinic'] ?? 'Dermatology Clinic').toString();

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
                          'Book Appointment',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          clinicSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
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
              child: provider.isInitializing
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          doctorCard(provider.activeDoctor),
                          const SizedBox(height: 16),
                          sectionTitle('Visit type'),
                          Row(
                            children: [
                              visitTypeCard(
                                provider: provider,
                                index: 0,
                                icon: Icons.medical_services_outlined,
                                title: 'In-Person',
                                subtitle: 'Dermoscopy exam',
                              ),
                              const SizedBox(width: 8),
                              visitTypeCard(
                                provider: provider,
                                index: 1,
                                icon: Icons.video_call_outlined,
                                title: 'Video Consult',
                                subtitle: 'Initial review',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          sectionTitle('Select date & time'),
                          Row(
                            children: [
                              for (int i = 0; i < provider.dates.length; i++) ...[
                                dateCard(provider, i),
                                if (i != provider.dates.length - 1)
                                  const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (provider.isLoadingSlots)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            )
                          else if (provider.slotsError != null &&
                              provider.slots.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                provider.slotsError!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.black54,
                                ),
                              ),
                            )
                          else ...[
                            for (int i = 0; i < provider.slots.length; i += 2) ...[
                              Row(
                                children: [
                                  timeCard(provider, i),
                                  const SizedBox(width: 7),
                                  if (i + 1 < provider.slots.length)
                                    timeCard(provider, i + 1)
                                  else
                                    const Expanded(child: SizedBox()),
                                ],
                              ),
                              if (i + 2 < provider.slots.length)
                                const SizedBox(height: 7),
                            ],
                          ],
                          const SizedBox(height: 16),
                          sectionTitle('Share AI screening with doctor'),
                          screeningCard(provider),
                          const SizedBox(height: 14),
                          sectionTitle('Reason or notes (optional)'),
                          TextField(
                            controller: notesController,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText:
                                  'Describe symptoms, duration, or changes noticed...',
                              hintStyle: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.all(11),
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
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: provider.isSubmitting
                                  ? null
                                  : () => confirmAppointment(provider),
                              icon: provider.isSubmitting
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.calendar_month_outlined,
                                      size: 17,
                                    ),
                              label: Text(
                                provider.isSubmitting
                                    ? 'Booking...'
                                    : 'Confirm Appointment',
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
