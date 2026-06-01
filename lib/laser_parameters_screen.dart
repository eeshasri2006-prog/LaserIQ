import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';

class LaserParametersScreen extends StatefulWidget {
  const LaserParametersScreen({super.key});

  @override
  State<LaserParametersScreen> createState() => _LaserParametersScreenState();
}

class _LaserParametersScreenState extends State<LaserParametersScreen> {
  Map<String, dynamic>? selectedPatient;

  double wavelength = 810;
  double power = 500;
  double spotSize = 1.0;
  double deviceEfficiency = 80;
  double targetDepth = 2.5;
  String beamType = 'Continuous Wave';
  String applicationMode = 'Contact / Point';

  double get energy =>
      (power / 1000) * (targetDepth / 10) * (deviceEfficiency / 100) * 100;
  double get fluence =>
      energy / (3.14 * spotSize * spotSize);

  void _save() {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }

    PatientStorage.updatePatient(selectedPatient!['name'], {
      'wavelength': '${wavelength.toStringAsFixed(0)} nm',
      'power': '${power.toStringAsFixed(0)} mW',
      'beamType': beamType,
      'spotSize': '${spotSize.toStringAsFixed(1)} cm',
      'applicationMode': applicationMode,
      'deviceEfficiency': '${deviceEfficiency.toStringAsFixed(0)}%',
      'targetDepth': '${targetDepth.toStringAsFixed(1)} mm',
      'energy': '${energy.toStringAsFixed(2)} J',
      'fluence': '${fluence.toStringAsFixed(2)} J/cm²',
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laser parameters saved!'),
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
          'Laser Parameters',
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

            sectionTitle('Wavelength: ${wavelength.toStringAsFixed(0)} nm'),
            Slider(
              value: wavelength,
              min: 600,
              max: 1064,
              divisions: 464,
              activeColor: Colors.blue,
              label: '${wavelength.toStringAsFixed(0)} nm',
              onChanged: (v) => setState(() => wavelength = v),
            ),

            const SizedBox(height: 16),

            sectionTitle('Power: ${power.toStringAsFixed(0)} mW'),
            Slider(
              value: power,
              min: 100,
              max: 1000,
              divisions: 900,
              activeColor: Colors.orange,
              label: '${power.toStringAsFixed(0)} mW',
              onChanged: (v) => setState(() => power = v),
            ),

            const SizedBox(height: 16),

            sectionTitle('Beam Type'),
            buildChipGroup(
              options: ['Continuous Wave', 'Pulsed', 'Super-Pulsed'],
              selected: beamType,
              onSelect: (v) => setState(() => beamType = v),
            ),

            const SizedBox(height: 20),

            sectionTitle('Spot Size: ${spotSize.toStringAsFixed(1)} cm'),
            Slider(
              value: spotSize,
              min: 0.1,
              max: 2.0,
              divisions: 19,
              activeColor: Colors.green,
              label: '${spotSize.toStringAsFixed(1)} cm',
              onChanged: (v) => setState(() => spotSize = v),
            ),

            const SizedBox(height: 16),

            sectionTitle('Application Mode'),
            buildChipGroup(
              options: [
                'Contact / Point',
                'Scanning / Non-Contact',
                'Grid Pattern'
              ],
              selected: applicationMode,
              onSelect: (v) => setState(() => applicationMode = v),
            ),

            const SizedBox(height: 20),

            sectionTitle(
                'Device Efficiency: ${deviceEfficiency.toStringAsFixed(0)}%'),
            Slider(
              value: deviceEfficiency,
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: Colors.purple,
              label: '${deviceEfficiency.toStringAsFixed(0)}%',
              onChanged: (v) => setState(() => deviceEfficiency = v),
            ),

            const SizedBox(height: 16),

            sectionTitle(
                'Target Tissue Depth: ${targetDepth.toStringAsFixed(1)} mm'),
            Slider(
              value: targetDepth,
              min: 0.5,
              max: 5.0,
              divisions: 45,
              activeColor: Colors.red,
              label: '${targetDepth.toStringAsFixed(1)} mm',
              onChanged: (v) => setState(() => targetDepth = v),
            ),

            const SizedBox(height: 20),

            /// AI PREDICTION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI Predicted Values',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _predictionCard(
                          'Energy',
                          '${energy.toStringAsFixed(2)} J',
                          Icons.bolt,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _predictionCard(
                          'Fluence',
                          '${fluence.toStringAsFixed(2)} J/cm²',
                          Icons.blur_circular,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                  'Save Laser Parameters',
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

  Widget _predictionCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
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