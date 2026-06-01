import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';

class ExplanationScreen extends StatefulWidget {
  const ExplanationScreen({super.key});

  @override
  State<ExplanationScreen> createState() => _ExplanationScreenState();
}

class _ExplanationScreenState extends State<ExplanationScreen> {
  Map<String, dynamic>? selectedPatient;
  int selectedIndex = -1;

  void _save() {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }

    PatientStorage.updatePatient(selectedPatient!['name'], {
      'explanationViewed': true,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Explanation saved for patient!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'Explanation',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            sectionTitle('Select Patient'),
            PatientSearchWidget(
              onPatientSelected: (p) =>
                  setState(() => selectedPatient = p),
            ),

            const SizedBox(height: 24),

            explanationCard(
              index: 0,
              title: 'Patient Risk Factors',
              icon: Icons.warning_amber_rounded,
              color: Colors.orange,
              content:
                  'No significant risk factors identified.\n\n'
                  'Patient has favorable healing conditions.\n\n'
                  'Impact:\nHigher risk scores reduce predicted healing '
                  'rate and may require lower energy doses or additional sessions.',
            ),

            explanationCard(
              index: 1,
              title: 'Disease Severity Impact',
              icon: Icons.health_and_safety,
              color: Colors.red,
              content:
                  'Severe bone loss and deep periodontal pockets may '
                  'delay tissue regeneration.\n\n'
                  'Advanced periodontal involvement can increase treatment '
                  'duration and reduce healing efficiency.\n\n'
                  'AI recommends closer monitoring for severe defects.',
            ),

            explanationCard(
              index: 2,
              title: 'Dosage Adjustments',
              icon: Icons.tune,
              color: Colors.blue,
              content:
                  'Recommended dosage adjustments based on tissue severity:\n\n'
                  '• Mild Cases → Lower Energy\n'
                  '• Moderate Cases → Medium Energy\n'
                  '• Severe Cases → Higher Energy with controlled exposure\n\n'
                  'AI dynamically optimizes fluence and exposure time.',
            ),

            explanationCard(
              index: 3,
              title: 'Safety Constraints',
              icon: Icons.security,
              color: Colors.green,
              content:
                  'Recommended Safety Limits:\n\n'
                  '• Exposure Time Per Site: 30–60 seconds\n\n'
                  '• Minimum Interval Between Sessions: 5–7 days\n\n'
                  '• Avoid overheating tissue\n\n'
                  '• Monitor tissue response after every session',
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _save,
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  'Save Explanation',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget explanationCard({
    required int index,
    required String title,
    required IconData icon,
    required Color color,
    required String content,
  }) {
    final bool expanded = selectedIndex == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              setState(() {
                selectedIndex = expanded ? -1 : index;
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.07),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Text(
                content,
                style: const TextStyle(fontSize: 15, height: 1.6),
              ),
            ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}