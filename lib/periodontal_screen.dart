import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';

class PeriodontalScreen extends StatefulWidget {
  const PeriodontalScreen({super.key});

  @override
  State<PeriodontalScreen> createState() => _PeriodontalScreenState();
}

class _PeriodontalScreenState extends State<PeriodontalScreen> {
  Map<String, dynamic>? selectedPatient;

  double pocketDepth = 3.0;
  double boneLoss = 10.0;
  String defectType = 'Suprabony';
  String biotype = 'Thick';
  String bleedingOnProbing = 'No';
  String furcationInvolvement = 'None';
  String mobilityGrade = 'Grade 0';

  void _save() {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }

    PatientStorage.updatePatient(selectedPatient!['name'], {
      'pocketDepth': '${pocketDepth.toStringAsFixed(1)} mm',
      'boneLoss': '${boneLoss.toStringAsFixed(0)}%',
      'defectType': defectType,
      'biotype': biotype,
      'bleedingOnProbing': bleedingOnProbing,
      'furcationInvolvement': furcationInvolvement,
      'mobilityGrade': mobilityGrade,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Periodontal data saved!'),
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
          'Periodontal Conditions',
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

            sectionTitle('Pocket Depth: ${pocketDepth.toStringAsFixed(1)} mm'),
            Slider(
              value: pocketDepth,
              min: 1.0,
              max: 12.0,
              divisions: 110,
              activeColor: Colors.blue,
              label: '${pocketDepth.toStringAsFixed(1)} mm',
              onChanged: (v) => setState(() => pocketDepth = v),
            ),

            const SizedBox(height: 16),

            sectionTitle('Bone Loss: ${boneLoss.toStringAsFixed(0)}%'),
            Slider(
              value: boneLoss,
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: Colors.red,
              label: '${boneLoss.toStringAsFixed(0)}%',
              onChanged: (v) => setState(() => boneLoss = v),
            ),

            const SizedBox(height: 16),

            sectionTitle('Defect Type'),
            buildChipGroup(
              options: ['Suprabony', 'Infrabony', 'Furcation', 'Combined'],
              selected: defectType,
              onSelect: (v) => setState(() => defectType = v),
            ),

            const SizedBox(height: 20),

            sectionTitle('Gingival Biotype'),
            buildChipGroup(
              options: ['Thick', 'Thin', 'Mixed'],
              selected: biotype,
              onSelect: (v) => setState(() => biotype = v),
            ),

            const SizedBox(height: 20),

            sectionTitle('Bleeding on Probing'),
            buildChipGroup(
              options: ['Yes', 'No'],
              selected: bleedingOnProbing,
              onSelect: (v) => setState(() => bleedingOnProbing = v),
            ),

            const SizedBox(height: 20),

            sectionTitle('Furcation Involvement'),
            buildChipGroup(
              options: ['None', 'Class I', 'Class II', 'Class III'],
              selected: furcationInvolvement,
              onSelect: (v) => setState(() => furcationInvolvement = v),
            ),

            const SizedBox(height: 20),

            sectionTitle('Mobility Grade'),
            buildChipGroup(
              options: ['Grade 0', 'Grade 1', 'Grade 2', 'Grade 3'],
              selected: mobilityGrade,
              onSelect: (v) => setState(() => mobilityGrade = v),
            ),

            const SizedBox(height: 30),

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
                  'Save Periodontal Data',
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
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget buildChipGroup({
    required List<String> options,
    required String selected,
    required Function(String) onSelect,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final isSelected = selected == option;
        return GestureDetector(
          onTap: () => onSelect(option),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blue : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isSelected ? Colors.blue : Colors.grey.shade300,
              ),
            ),
            child: Text(
              option,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}