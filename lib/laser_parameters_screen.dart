import 'package:flutter/material.dart';
import 'patient_analysis.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'laser_parameter_predictor.dart';
import 'responsive_shell.dart';

class LaserParametersScreen extends StatefulWidget {
  const LaserParametersScreen({super.key});

  @override
  State<LaserParametersScreen> createState() => _LaserParametersScreenState();
}

class _LaserParametersScreenState extends State<LaserParametersScreen> {
  Map<String, dynamic>? selectedPatient;
  LaserParameters? predictedParams;
  bool isSaving = false;
  bool logCompletedSession = true;

  double deviceEfficiency = 80;
  double targetDepth = 2.5;
  String applicationMode = 'Contact / Point';

  double get energy {
    if (predictedParams == null) return 0;
    return (predictedParams!.powerWatts * 1000 / 1000) *
        (targetDepth / 10) *
        (deviceEfficiency / 100) *
        100;
  }

  double get fluence {
    if (predictedParams == null) return 0;
    final spotCm = predictedParams!.spotSizeMicrons / 10000;
    return energy / (3.14 * spotCm * spotCm);
  }

  void _onPatientSelected(Map<String, dynamic> p) {
    if (p.isEmpty) {
      setState(() {
        selectedPatient = null;
        predictedParams = null;
      });
      return;
    }
    setState(() {
      selectedPatient = p;
      predictedParams = predictLaserParameters(
        procedure: p['procedureType'] ?? 'Gingivectomy',
        laser: p['laserType'] ?? 'Diode',
        severity: p['diseaseSeverity'] ?? 'Moderate',
      );
    });
  }

  Future<void> _save() async {
    if (selectedPatient == null || selectedPatient!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient first')),
      );
      return;
    }
    if (predictedParams == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No predicted parameters available')),
      );
      return;
    }

    final key =
        (selectedPatient!['id'] ?? selectedPatient!['name']).toString();
    final analysis = analyzePatient(selectedPatient!);
    final int recommendedSessions =
        (selectedPatient!['recommendedSessions'] as num?)?.toInt() ??
            analysis.sessions;
    final int healingScore =
        (selectedPatient!['healingScore'] as num?)?.toInt() ??
            analysis.healingScore;

    final laserParametersMap = <String, dynamic>{
      'wavelength': '${predictedParams!.wavelengthNm.toStringAsFixed(0)} nm',
      'power': '${predictedParams!.powerWatts.toStringAsFixed(2)} W',
      'beamType': predictedParams!.beamType,
      'spotSize': '${predictedParams!.spotSizeMicrons.toStringAsFixed(0)} µm',
      'applicationMode': applicationMode,
      'deviceEfficiency': '${deviceEfficiency.toStringAsFixed(0)}%',
      'targetDepth': '${targetDepth.toStringAsFixed(1)} mm',
      'energy': '${energy.toStringAsFixed(2)} J',
      'fluence': '${fluence.toStringAsFixed(2)} J/cm²',
    };

    final patientUpdates = <String, dynamic>{
      ...laserParametersMap,
      'laserParameters': laserParametersMap,
      'recommendedSessions': recommendedSessions,
      'healingScore': healingScore,
      'healingRate': selectedPatient!['healingRate'] ?? analysis.healingRate,
      'diseaseSeverity':
          selectedPatient!['diseaseSeverity'] ?? analysis.severity,
    };

    setState(() => isSaving = true);
    try {
      await PatientStorage.addAnalysis(
        key,
        {
          'type': 'laser_parameters',
          'laserParameters': laserParametersMap,
          'recommendedSessions': recommendedSessions,
          'healingScore': healingScore,
        },
        patientUpdates: patientUpdates,
      );

      if (logCompletedSession) {
        await PatientStorage.addSession(
          key,
          {
            'procedure': selectedPatient!['procedureType'] ?? 'Gingivectomy',
            'laserType': selectedPatient!['laserType'] ?? 'Diode',
            ...laserParametersMap,
          },
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laser parameters saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save laser parameters: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBody({required bool isWide}) {
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Select Patient'),
        PatientSearchWidget(
          onPatientSelected: _onPatientSelected,
        ),
        const SizedBox(height: 24),
        if (predictedParams == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Select a patient to view AI-recommended laser parameters.',
              style: TextStyle(color: Colors.black54),
            ),
          )
        else ...[
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.blue, size: 18),
              const SizedBox(width: 6),
              Text(
                'AI Recommended',
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _readOnlyParam(
            'Wavelength',
            '${predictedParams!.wavelengthNm.toStringAsFixed(0)} nm',
          ),
          _readOnlyParam(
            'Power',
            '${predictedParams!.powerWatts.toStringAsFixed(2)} W',
          ),
          _readOnlyParam('Beam Type', predictedParams!.beamType),
          _readOnlyParam(
            'Spot Size',
            '${predictedParams!.spotSizeMicrons.toStringAsFixed(0)} µm',
          ),
        ],
        const SizedBox(height: 20),
        sectionTitle('Application Mode'),
        buildChipGroup(
          options: [
            'Contact / Point',
            'Scanning / Non-Contact',
            'Grid Pattern',
          ],
          selected: applicationMode,
          onSelect: (v) => setState(() => applicationMode = v),
        ),
        const SizedBox(height: 20),
        sectionTitle(
          'Device Efficiency: ${deviceEfficiency.toStringAsFixed(0)}%',
        ),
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
          'Target Tissue Depth: ${targetDepth.toStringAsFixed(1)} mm',
        ),
        Slider(
          value: targetDepth,
          min: 0.5,
          max: 5.0,
          divisions: 45,
          activeColor: Colors.red,
          label: '${targetDepth.toStringAsFixed(1)} mm',
          onChanged: (v) => setState(() => targetDepth = v),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Log as Completed Session',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Record this laser treatment in session history',
          ),
          value: logCompletedSession,
          onChanged: (v) => setState(() => logCompletedSession = v),
        ),
        const SizedBox(height: 16),

        /// AI PREDICTION — derived energy/fluence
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
                'Calculated Values',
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
              isSaving ? 'Saving...' : 'Save Laser Parameters',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );

    if (!isWide) return form;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: form,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobileScaffold = Scaffold(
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
          children: [
            _buildBody(isWide: false),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );

    return WebAppShell(
      title: 'Laser Parameters',
      activeSection: WebNavSection.reports,
      maxWidth: 880,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(isWide: true),
    );
  }

  Widget _readOnlyParam(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
