import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';

class TreatmentReportScreen extends StatefulWidget {
  const TreatmentReportScreen({super.key});

  @override
  State<TreatmentReportScreen> createState() =>
      _TreatmentReportScreenState();
}

class _TreatmentReportScreenState extends State<TreatmentReportScreen> {
  Map<String, dynamic>? selectedPatient;

  void _save() {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }

    PatientStorage.updatePatient(selectedPatient!['name'], {
      'treatmentReportGenerated': true,
      'reportDate': _formattedDate(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Treatment Report saved!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = selectedPatient;

    return Scaffold(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            sectionTitle('Select Patient'),
            PatientSearchWidget(
              onPatientSelected: (patient) =>
                  setState(() => selectedPatient = patient),
            ),

            if (p != null && p.isNotEmpty) ...[

              const SizedBox(height: 24),

              sectionTitle('Patient Summary'),
              reportCard(children: [
                infoRow('Age', '${p['age']} Years'),
                infoRow('Gender', p['gender'] ?? 'N/A'),
                infoRow('Systemic Health', p['systemicHealth'] ?? 'N/A'),
                infoRow('Smoking Status', p['smokingStatus'] ?? 'N/A'),
                infoRow('Oral Hygiene', p['oralHygiene'] ?? 'N/A'),
                infoRow('Medication', p['medicationHistory'] ?? 'N/A'),
              ]),

              const SizedBox(height: 20),

              sectionTitle('Risk Assessment'),
              reportCard(children: [
                infoRow('Patient Risk Score',
                    '${p['riskScore'] ?? 0} / 100'),
                infoRow('Disease Severity', p['risk'] ?? 'N/A'),
              ]),

              const SizedBox(height: 20),

              sectionTitle('Periodontal Conditions'),
              reportCard(children: [
                infoRow('Pocket Depth', p['pocketDepth'] ?? 'Not assessed'),
                infoRow('Bone Loss', p['boneLoss'] ?? 'Not assessed'),
                infoRow('Defect Type', p['defectType'] ?? 'Not assessed'),
                infoRow('Gingival Biotype', p['biotype'] ?? 'Not assessed'),
              ]),

              const SizedBox(height: 20),

              sectionTitle('Final Dosage Plan'),
              reportCard(children: [
                infoRow('Wavelength', p['wavelength'] ?? 'Not set'),
                infoRow('Power', p['power'] ?? 'Not set'),
                infoRow('Energy', p['energy'] ?? 'Not set'),
                infoRow('Fluence', p['fluence'] ?? 'Not set'),
                infoRow('Application Mode',
                    p['applicationMode'] ?? 'Not set'),
              ]),

              const SizedBox(height: 20),

              sectionTitle('Healing Prediction'),
              reportCard(children: [
                infoRow('Healing Score',
                    '${p['healingScore'] ?? 'N/A'} / 100'),
                infoRow('Healing Rate', p['healingRate'] ?? 'N/A'),
                infoRow('Est. Healing Time',
                    '${p['estimatedWeeks'] ?? 'N/A'} Weeks'),
                infoRow('Sessions Required',
                    '${p['recommendedSessions'] ?? 'N/A'} Sessions'),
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
                        Icon(Icons.auto_awesome,
                            size: 14, color: Colors.blue.shade400),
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
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey),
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
                onPressed: _save,
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  'Save Treatment Report',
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

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(title,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87)),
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
          Text(label,
              style: const TextStyle(color: Colors.grey, fontSize: 15)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15)),
        ],
      ),
    );
  }
}