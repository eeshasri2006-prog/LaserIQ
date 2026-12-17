import 'package:flutter/material.dart';
import 'periodontal_screen.dart';
import 'laser_parameters_screen.dart';
import 'ai_analysis_screen.dart';
import 'explanation_screen.dart';
import 'responsive_shell.dart';
import 'treatment_report_screen.dart';
import 'image_capture_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  Widget _buildGrid(BuildContext context, {required bool isWide}) {
    return GridView.count(
      crossAxisCount: isWide ? 3 : 2,
      shrinkWrap: isWide,
      physics: isWide ? const NeverScrollableScrollPhysics() : null,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: isWide ? 1.25 : 0.85,
      children: [
        reportCard(
          context,
          icon: Icons.camera_alt,
          title: 'Image Capture',
          color: Colors.blue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ImageCaptureScreen(),
              ),
            );
          },
        ),
        reportCard(
          context,
          icon: Icons.health_and_safety,
          title: 'Periodontal Conditions',
          color: Colors.green,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PeriodontalScreen(),
              ),
            );
          },
        ),
        reportCard(
          context,
          icon: Icons.tune,
          title: 'Laser Parameters',
          color: Colors.orange,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const LaserParametersScreen(),
              ),
            );
          },
        ),
        reportCard(
          context,
          icon: Icons.psychology,
          title: 'AI Analysis Result',
          color: Colors.purple,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AIAnalysisScreen(),
              ),
            );
          },
        ),
        reportCard(
          context,
          icon: Icons.menu_book,
          title: 'Explanation',
          color: Colors.teal,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ExplanationScreen(),
              ),
            );
          },
        ),
        reportCard(
          context,
          icon: Icons.description,
          title: 'Treatment Report',
          color: Colors.red,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TreatmentReportScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobileScaffold = Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'Reports',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _buildGrid(context, isWide: false),
      ),
    );

    return WebAppShell(
      title: 'Reports & Clinical Modules',
      activeSection: WebNavSection.reports,
      showBackButton: false,
      mobileScaffold: mobileScaffold,
      webBody: _buildGrid(context, isWide: true),
    );
  }

  Widget reportCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(
                icon,
                color: color,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
