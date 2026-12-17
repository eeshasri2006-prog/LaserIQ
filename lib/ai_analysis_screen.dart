import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'patient_analysis.dart';
import 'laser_parameter_predictor.dart';
import 'responsive_shell.dart';

class AIAnalysisScreen extends StatefulWidget {
  const AIAnalysisScreen({super.key});

  @override
  State<AIAnalysisScreen> createState() => _AIAnalysisScreenState();
}

class _AIAnalysisScreenState extends State<AIAnalysisScreen> {
  Map<String, dynamic>? selectedPatient;
  HealingAnalysis? analysis;
  LaserParameters? laserParams;
  bool isSaving = false;

  final List<String> recommendations = [
    'Maintain proper oral hygiene',
    'Avoid smoking during healing',
    'Use antimicrobial mouth rinse',
    'Follow laser therapy schedule',
  ];

  void _onPatientSelected(Map<String, dynamic> p) {
    if (p.isEmpty) {
      setState(() {
        selectedPatient = null;
        analysis = null;
        laserParams = null;
      });
      return;
    }

    final a = analyzePatient(p);
    setState(() {
      selectedPatient = p;
      analysis = a;
      laserParams = predictLaserParameters(
        procedure: p['procedureType'] ?? 'Gingivectomy',
        laser: p['laserType'] ?? 'Diode',
        severity: a.severity,
      );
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
    final exposureSec = analysis!.severity == 'Severe'
        ? 60
        : analysis!.severity == 'Moderate'
            ? 45
            : 30;
    final energy = laserParams != null
        ? laserParams!.powerWatts * exposureSec / 10
        : 0.0;
    final spotCm = laserParams != null
        ? laserParams!.spotSizeMicrons / 10000
        : 0.03;
    final fluence = energy / (3.14159 * spotCm * spotCm);

    final laserParametersMap = laserParams == null
        ? null
        : <String, dynamic>{
            'wavelength': '${laserParams!.wavelengthNm.toStringAsFixed(0)} nm',
            'power': '${laserParams!.powerWatts.toStringAsFixed(2)} W',
            'beamType': laserParams!.beamType,
            'spotSize': '${laserParams!.spotSizeMicrons.toStringAsFixed(0)} µm',
            'exposureSeconds': exposureSec,
            'energy': '${energy.toStringAsFixed(2)} J',
            'fluence': '${fluence.toStringAsFixed(2)} J/cm²',
          };

    final patientUpdates = <String, dynamic>{
      'healingRate': analysis!.healingRate,
      'estimatedWeeks': analysis!.estimatedWeeks,
      'recommendedSessions': analysis!.sessions,
      'healingScore': analysis!.healingScore,
      'diseaseSeverity': analysis!.severity,
      'recommendations': recommendations,
      'laserParameters': ?laserParametersMap,
      if (laserParametersMap != null) ...laserParametersMap,
    };

    setState(() => isSaving = true);
    try {
      await PatientStorage.addAnalysis(
        key,
        {
          'type': 'ai_analysis',
          'diseaseSeverity': analysis!.severity,
          'healingRate': analysis!.healingRate,
          'estimatedWeeks': analysis!.estimatedWeeks,
          'recommendedSessions': analysis!.sessions,
          'healingScore': analysis!.healingScore,
          'riskFactors': analysis!.riskFactors,
          'recommendations': recommendations,
          'laserParameters': ?laserParametersMap,
        },
        patientUpdates: patientUpdates,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI Analysis saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save AI Analysis: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBody({required bool isWide}) {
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
              'Select a patient to view their AI analysis.',
              style: TextStyle(color: Colors.black54),
            ),
          )
        else ...[
          /// HEALING SCORE CIRCLE
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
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
                const Text(
                  'Healing Prediction',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 130,
                      height: 130,
                      child: CircularProgressIndicator(
                        value: analysis!.healingScore / 100,
                        strokeWidth: 12,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation(
                          Colors.green,
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          '${analysis!.healingScore}',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'Score',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _infoTile('Disease Severity', analysis!.severity,
                    Icons.health_and_safety, Colors.red),
                _infoTile('Healing Rate', analysis!.healingRate,
                    Icons.favorite, Colors.green),
                _infoTile(
                  'Estimated Healing',
                  '${analysis!.estimatedWeeks} Weeks',
                  Icons.schedule,
                  Colors.blue,
                ),
                _infoTile(
                  'No. of Sessions',
                  '${analysis!.sessions} Sessions',
                  Icons.medical_services,
                  Colors.orange,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          sectionTitle('Risk Factors'),
          ...analysis!.riskFactors.map(
            (risk) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(risk, style: const TextStyle(fontSize: 15)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          sectionTitle('Recommended'),
          ...recommendations.map(
            (tip) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(tip, style: const TextStyle(fontSize: 15)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          sectionTitle('Recommended Laser Parameters'),
          if (laserParams != null)
            Builder(
              builder: (context) {
                final exposureSec = analysis!.severity == 'Severe'
                    ? 60
                    : analysis!.severity == 'Moderate'
                        ? 45
                        : 30;
                final energy = laserParams!.powerWatts * exposureSec / 10;
                final spotCm = laserParams!.spotSizeMicrons / 10000;
                final fluence = energy / (3.14159 * spotCm * spotCm);

                return GridView.count(
                  crossAxisCount: isWide ? 3 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: isWide ? 1.55 : 1.3,
                  children: [
                    _paramCard(
                      'Power',
                      '${laserParams!.powerWatts.toStringAsFixed(2)} W',
                      Icons.flash_on,
                      Colors.orange,
                    ),
                    _paramCard(
                      'Wavelength',
                      '${laserParams!.wavelengthNm.toStringAsFixed(0)} nm',
                      Icons.waves,
                      Colors.blue,
                    ),
                    _paramCard(
                      'Energy',
                      '${energy.toStringAsFixed(2)} J',
                      Icons.bolt,
                      Colors.green,
                    ),
                    _paramCard(
                      'Fluence',
                      '${fluence.toStringAsFixed(2)} J/cm²',
                      Icons.blur_circular,
                      Colors.purple,
                    ),
                    _paramCard(
                      'Exposure Time',
                      '$exposureSec sec',
                      Icons.timer,
                      Colors.red,
                    ),
                  ],
                );
              },
            ),
        ],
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
              isSaving ? 'Saving...' : 'Save AI Analysis',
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
          'AI Analysis Result',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _buildBody(isWide: false),
      ),
    );

    return WebAppShell(
      title: 'AI Analysis Result',
      activeSection: WebNavSection.reports,
      maxWidth: 960,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(isWide: true),
    );
  }

  Widget _infoTile(String title, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.2),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paramCard(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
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
