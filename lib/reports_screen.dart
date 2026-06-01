import 'package:flutter/material.dart';
import 'periodontal_screen.dart';
import 'laser_parameters_screen.dart';
import 'ai_analysis_screen.dart';
import 'explanation_screen.dart';
import 'treatment_report_screen.dart';
import 'complete_summary_screen.dart';
import 'image_capture_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          "Reports",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: 0.85,
          children: [

            reportCard(
              context,
              icon: Icons.camera_alt,
              title: "Image Capture",
              color: Colors.blue,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const ImageCaptureScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.health_and_safety,
              title: "Periodontal Conditions",
              color: Colors.green,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const PeriodontalScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.tune,
              title: "Laser Parameters",
              color: Colors.orange,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const LaserParametersScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.psychology,
              title: "AI Analysis Result",
              color: Colors.purple,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const AIAnalysisScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.menu_book,
              title: "Explanation",
              color: Colors.teal,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const ExplanationScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.description,
              title: "Treatment Report",
              color: Colors.red,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const TreatmentReportScreen(),
                ));
              },
            ),

            reportCard(
              context,
              icon: Icons.summarize,
              title: "Complete Summary",
              color: Colors.indigo,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => const CompleteSummaryScreen(),
                ));
              },
            ),

          ],
        ),
      ),
    );
  }

  Widget reportCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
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