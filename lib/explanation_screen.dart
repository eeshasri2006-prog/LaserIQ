import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'patient_analysis.dart';
import 'responsive_shell.dart';

class ExplanationScreen extends StatefulWidget {
  const ExplanationScreen({super.key});

  @override
  State<ExplanationScreen> createState() => _ExplanationScreenState();
}

class _ExplanationScreenState extends State<ExplanationScreen> {
  Map<String, dynamic>? selectedPatient;
  HealingAnalysis? analysis;
  int selectedIndex = -1;
  bool isSaving = false;

  void _onPatientSelected(Map<String, dynamic> p) {
    if (p.isEmpty) {
      setState(() {
        selectedPatient = null;
        analysis = null;
      });
      return;
    }
    setState(() {
      selectedPatient = p;
      analysis = analyzePatient(p);
    });
  }

  Future<void> _save() async {
    if (selectedPatient == null || analysis == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }

    final key =
        (selectedPatient!['id'] ?? selectedPatient!['name']).toString();
    setState(() => isSaving = true);
    try {
      await PatientStorage.updatePatient(key, {
        'explanationViewed': true,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Explanation saved for patient!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save explanation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Select Patient'),
        PatientSearchWidget(
          onPatientSelected: _onPatientSelected,
        ),
        const SizedBox(height: 24),
        if (analysis == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Select a patient to view their personalized explanation.',
              style: TextStyle(color: Colors.black54),
            ),
          )
        else ...[
          explanationCard(
            index: 0,
            title: 'Patient Risk Factors',
            icon: Icons.warning_amber_rounded,
            color: Colors.orange,
            content:
                '${analysis!.riskFactors.join('\n\n')}\n\n'
                'Impact:\nHigher risk scores reduce predicted healing '
                'rate and may require lower energy doses or additional sessions.',
          ),
          explanationCard(
            index: 1,
            title: 'Disease Severity Impact',
            icon: Icons.health_and_safety,
            color: Colors.red,
            content:
                'Overall severity classified as: ${analysis!.severity}.\n\n'
                '${analysis!.severity == 'Severe' ? 'Significant bone loss and/or deep periodontal pockets may delay tissue regeneration. Advanced periodontal involvement increases treatment duration and reduces healing efficiency.' : analysis!.severity == 'Moderate' ? 'Moderate periodontal involvement present. Healing is expected to proceed steadily with standard monitoring.' : 'Mild periodontal involvement. Favorable healing conditions expected.'}\n\n'
                'Expected healing rate: ${analysis!.healingRate}, over approximately ${analysis!.estimatedWeeks} weeks across ${analysis!.sessions} sessions.',
          ),
          explanationCard(
            index: 2,
            title: 'Dosage Adjustments',
            icon: Icons.tune,
            color: Colors.blue,
            content:
                'This patient is classified as ${analysis!.severity}, so the AI selected: '
                '${analysis!.severity == 'Severe' ? 'Higher energy with controlled exposure' : analysis!.severity == 'Moderate' ? 'Medium energy dosage' : 'Lower energy dosage'}.\n\n'
                'Reference scale:\n'
                '• Mild Cases → Lower Energy\n'
                '• Moderate Cases → Medium Energy\n'
                '• Severe Cases → Higher Energy with controlled exposure',
          ),
          explanationCard(
            index: 3,
            title: 'Safety Constraints',
            icon: Icons.security,
            color: Colors.green,
            content:
                'Recommended Safety Limits for this patient:\n\n'
                '• Exposure Time Per Site: ${analysis!.severity == 'Severe' ? '45-60' : analysis!.severity == 'Moderate' ? '35-45' : '20-30'} seconds\n\n'
                '• Minimum Interval Between Sessions: 5-7 days\n\n'
                '• Avoid overheating tissue\n\n'
                '• Monitor tissue response after every session',
          ),
        ],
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
            onPressed: isSaving ? null : _save,
            icon: isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save, color: Colors.white),
            label: Text(
              isSaving ? 'Saving...' : 'Save Explanation',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 30),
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
          'Explanation',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _buildBody(),
      ),
    );

    return WebAppShell(
      title: 'Explanation',
      activeSection: WebNavSection.reports,
      maxWidth: 880,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(),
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
