import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

class TreatmentReportScreen extends StatefulWidget {
  const TreatmentReportScreen({super.key});

  @override
  State<TreatmentReportScreen> createState() => _TreatmentReportScreenState();
}

class _TreatmentReportScreenState extends State<TreatmentReportScreen> {
  Map<String, dynamic>? selectedPatient;
  bool isSaving = false;

  Future<void> _save() async {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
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
        'treatmentReportGenerated': true,
        'reportDate': _formattedDate(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Treatment Report saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildBody() {
    final p = selectedPatient;
    final lp = p?['laserParameters'] is Map<String, dynamic>
        ? p!['laserParameters'] as Map<String, dynamic>
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Select Patient'),
        PatientSearchWidget(
          onPatientSelected: (patient) =>
              setState(() => selectedPatient = patient.isEmpty ? null : patient),
        ),
        if (p != null && p.isNotEmpty) ...[
          const SizedBox(height: 24),
          sectionTitle('Patient Summary'),
          reportCard(children: [
            infoRow('Age', '${p['age']} Years'),
            infoRow('Gender', (p['gender'] ?? 'N/A').toString()),
            infoRow(
              'Systemic Health',
              (p['systemicHealth'] ?? 'N/A').toString(),
            ),
            infoRow(
              'Smoking Status',
              (p['smokingStatus'] ?? 'N/A').toString(),
            ),
            infoRow('Oral Hygiene', (p['oralHygiene'] ?? 'N/A').toString()),
            infoRow(
              'Medication',
              (p['medicationHistory'] ?? 'N/A').toString(),
            ),
          ]),
          const SizedBox(height: 20),
          sectionTitle('Risk Assessment'),
          reportCard(children: [
            infoRow('Patient Risk Score', '${p['riskScore'] ?? 0} / 100'),
            infoRow(
              'Disease Severity',
              (p['diseaseSeverity'] ?? p['risk'] ?? 'N/A').toString(),
            ),
          ]),
          const SizedBox(height: 20),
          sectionTitle('Periodontal Conditions'),
          reportCard(children: [
            infoRow(
              'Pocket Depth',
              (p['pocketDepth'] ?? 'Not assessed').toString(),
            ),
            infoRow(
              'Bone Loss',
              (p['boneLoss'] ?? 'Not assessed').toString(),
            ),
            infoRow(
              'Defect Type',
              (p['defectType'] ?? 'Not assessed').toString(),
            ),
            infoRow(
              'Gingival Biotype',
              (p['biotype'] ?? 'Not assessed').toString(),
            ),
          ]),
          const SizedBox(height: 20),
          sectionTitle('Final Dosage Plan'),
          reportCard(children: [
            infoRow(
              'Wavelength',
              (p['wavelength'] ?? lp?['wavelength'] ?? 'Not set').toString(),
            ),
            infoRow(
              'Power',
              (p['power'] ?? lp?['power'] ?? 'Not set').toString(),
            ),
            infoRow(
              'Energy',
              (p['energy'] ?? lp?['energy'] ?? 'Not set').toString(),
            ),
            infoRow(
              'Fluence',
              (p['fluence'] ?? lp?['fluence'] ?? 'Not set').toString(),
            ),
            infoRow(
              'Application Mode',
              (p['applicationMode'] ?? lp?['applicationMode'] ?? 'Not set')
                  .toString(),
            ),
          ]),
          const SizedBox(height: 20),
          sectionTitle('Healing Prediction'),
          reportCard(children: [
            infoRow(
              'Healing Score',
              '${p['healingScore'] ?? 'N/A'} / 100',
            ),
            infoRow('Healing Rate', (p['healingRate'] ?? 'N/A').toString()),
            infoRow(
              'Est. Healing Time',
              '${p['estimatedWeeks'] ?? 'N/A'} Weeks',
            ),
            infoRow(
              'Sessions Required',
              '${p['recommendedSessions'] ?? 'N/A'} Sessions',
            ),
            infoRow(
              'Sessions Completed',
              '${p['sessions'] ?? 0} Sessions',
            ),
          ]),
          const SizedBox(height: 20),

          /// FOOTER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 14,
                      color: Colors.blue.shade400,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Generated by LaserIQ AI',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Date: ${_formattedDate()}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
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
              isSaving ? 'Saving...' : 'Save Treatment Report',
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
          'Treatment Report',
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
      title: 'Treatment Report',
      activeSection: WebNavSection.reports,
      maxWidth: 920,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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

  Widget reportCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 15)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
