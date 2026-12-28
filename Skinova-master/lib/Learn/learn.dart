import 'package:flutter/material.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/providers/education_provider.dart';
import 'package:provider/provider.dart';

class Learn extends StatefulWidget {
  final bool showBottomNav;

  const Learn({super.key, this.showBottomNav = true});

  @override
  State<Learn> createState() => _LearnState();
}

class _LearnState extends State<Learn> {
  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EducationProvider>().loadEducation();
    });
  }

  Widget abcdeItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 26,
            width: 26,
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              (item['letter'] ?? '').toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (item['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  (item['description'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget sunProtectionCard(String sunTitle, String sunDescription) {
    return Container(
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
            height: 100,
            width: double.infinity,
            decoration: const BoxDecoration(color: Color(0xFFF5ECDD)),
            child: Stack(
              alignment: Alignment.center,
              children: const [
                Positioned(
                  top: 12,
                  right: 38,
                  child: Icon(
                    Icons.wb_sunny,
                    color: Color(0xFFE6AD50),
                    size: 30,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.local_florist,
                      size: 40,
                      color: Color(0xFF75875C),
                    ),
                    SizedBox(width: 5),
                    Icon(Icons.spa, size: 65, color: Color(0xFF754B55)),
                    SizedBox(width: 7),
                    Icon(
                      Icons.wb_sunny_outlined,
                      size: 45,
                      color: Color(0xFFB77D35),
                    ),
                    SizedBox(width: 5),
                    Icon(
                      Icons.beach_access,
                      size: 50,
                      color: Color(0xFF9B683A),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sunTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  sunDescription,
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
    );
  }

  Widget informationCard({
    required String title,
    required String subtitle,
    required List<String> details,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5DDDF)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          iconColor: primaryColor,
          collapsedIconColor: primaryColor,
          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
          title: Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          children: [
            ...details.map(
              (detail) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 6, color: primaryColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        detail,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.black54,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edu = context.watch<EducationProvider>();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryColor,
          onRefresh: () => context.read<EducationProvider>().loadEducation(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Skin Education',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'ABCDE mole guide, warning signs, and sun care',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const Divider(height: 18, color: Color(0xFFEAE3E5)),
                  if (edu.isLoading && edu.abcdeGuide.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (edu.errorMessage != null && edu.abcdeGuide.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE5DDDF)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            edu.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: () =>
                                context.read<EducationProvider>().loadEducation(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text(
                              'Retry',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (edu.abcdeGuide.isNotEmpty) ...[
                      const Text(
                        'ABCDE mole-checking guide',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFFE5DDDF)),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < edu.abcdeGuide.length; i++) ...[
                              abcdeItem(edu.abcdeGuide[i]),
                              if (i != edu.abcdeGuide.length - 1)
                                const Divider(
                                  height: 1,
                                  color: Color(0xFFEAE3E5),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                    ],
                    if (edu.sunTitle.isNotEmpty) ...[
                      const Text(
                        'Sun protection & skin care',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      sunProtectionCard(edu.sunTitle, edu.sunDescription),
                      const SizedBox(height: 15),
                    ],
                    if (edu.conditions.isNotEmpty || edu.faqs.isNotEmpty) ...[
                      const Text(
                        'Conditions & FAQs',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...edu.conditions.map(
                        (c) => informationCard(
                          title: (c['title'] ?? '').toString(),
                          subtitle: (c['subtitle'] ?? '').toString(),
                          details: (c['details'] is List)
                              ? (c['details'] as List)
                                  .map((d) => d.toString())
                                  .toList()
                              : const [],
                        ),
                      ),
                      ...edu.faqs.map(
                        (f) => informationCard(
                          title: (f['title'] ?? '').toString(),
                          subtitle: (f['subtitle'] ?? '').toString(),
                          details: (f['details'] is List)
                              ? (f['details'] as List)
                                  .map((d) => d.toString())
                                  .toList()
                              : const [],
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const SkinovaBottomNavigationBar(currentIndex: 3)
          : null,
    );
  }
}
