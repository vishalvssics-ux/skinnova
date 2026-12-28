import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_skinova_/Appoinment/Appoinment.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/doctor_provider.dart';
import 'package:provider/provider.dart';

class Doctors extends StatefulWidget {
  final Map<String, dynamic>? sharedAssessment;

  const Doctors({
    super.key,
    this.sharedAssessment,
  });

  @override
  State<Doctors> createState() => _DoctorsState();
}

class _DoctorsState extends State<Doctors> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  final TextEditingController searchController = TextEditingController();

  final List<String> visitFilters = const [
    'All',
    'In-Person',
    'Video Consult',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadDoctors();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors({String? query, String? visitFilter}) async {
    await context.read<DoctorProvider>().loadDoctors(
          query: query ?? searchController.text.trim(),
          visitFilter: visitFilter,
        );
  }

  void openClinicWebsite(Map<String, dynamic> doctor) {
    final name = (doctor['name'] ?? 'Clinic').toString();
    final website = (doctor['website'] ?? '').toString().trim();

    if (website.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Website link for $name is not listed.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name, style: const TextStyle(fontSize: 16)),
        content: Text(
          'Clinic website:\n$website',
          style: const TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: website));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Website link copied')),
              );
            },
            child: Text('Copy URL', style: TextStyle(color: primaryColor)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget doctorCard(Map<String, dynamic> doctor) {
    final category = (doctor['category'] ?? 'Dermatology').toString();
    final name = (doctor['name'] ?? '').toString();
    final clinic = (doctor['clinic'] ?? '').toString();
    final address = (doctor['address'] ?? '').toString();
    final phone = (doctor['phone'] ?? '').toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFB8A3C9), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF66526B),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            name,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            clinic,
            style: const TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Colors.black54,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  address,
                  style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.call_outlined, size: 16, color: Colors.black54),
              const SizedBox(width: 6),
              Text(
                phone,
                style: const TextStyle(fontSize: 12.5, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => Appointment(
                            doctor: doctor,
                            sharedAssessment: widget.sharedAssessment,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Book Visit',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: OutlinedButton(
                    onPressed: () => openClinicWebsite(doctor),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: Color(0xFFE5DDDF)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Clinic Website',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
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
    final doctorProvider = context.watch<DoctorProvider>();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFEAE3E5))),
              ),
              child: Column(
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
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Find Doctors',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Dermatologists & nearby clinics',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: searchController,
                    style: const TextStyle(fontSize: 13.5),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (val) => _loadDoctors(query: val.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search dermatologist or clinic...',
                      hintStyle: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                      ),
                      prefixIcon: IconButton(
                        icon: const Icon(Icons.search, size: 18),
                        onPressed: () =>
                            _loadDoctors(query: searchController.text.trim()),
                      ),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 17),
                              onPressed: () {
                                searchController.clear();
                                _loadDoctors(query: '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE5DDDF)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE5DDDF)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: visitFilters.map((vf) {
                      final active = doctorProvider.selectedVisitFilter == vf;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _loadDoctors(visitFilter: vf),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: active ? primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active
                                    ? primaryColor
                                    : const Color(0xFFE5DDDF),
                              ),
                            ),
                            child: Text(
                              vf,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: doctorProvider.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : RefreshIndicator(
                      color: primaryColor,
                      onRefresh: () =>
                          _loadDoctors(query: searchController.text.trim()),
                      child: doctorProvider.errorMessage != null &&
                              doctorProvider.doctors.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 100),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: Text(
                                    doctorProvider.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : doctorProvider.doctors.isEmpty
                              ? ListView(
                                  children: const [
                                    SizedBox(height: 120),
                                    Center(
                                      child: Text(
                                        'No doctors found.',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  itemCount: doctorProvider.doctors.length,
                                  itemBuilder: (context, index) {
                                    return doctorCard(
                                      doctorProvider.doctors[index],
                                    );
                                  },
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
