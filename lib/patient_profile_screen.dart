import 'dart:convert';
import 'package:flutter/material.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

class PatientProfileScreen extends StatefulWidget {
  final Map<String, dynamic> patient;

  const PatientProfileScreen({super.key, required this.patient});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  bool _startingSession = false;
  bool _deleting = false;
  List<Map<String, dynamic>> _sessions = const [];
  List<Map<String, dynamic>> _analyses = const [];
  bool _loadingHistory = false;

  String get _patientKey =>
      (widget.patient['id'] ?? widget.patient['name'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final id = widget.patient['id']?.toString();
    if (id == null || id.isEmpty) return;

    setState(() => _loadingHistory = true);
    try {
      final results = await Future.wait([
        PatientStorage.getSessions(id),
        PatientStorage.getAnalyses(id),
      ]);
      if (!mounted) return;
      setState(() {
        _sessions = results[0];
        _analyses = results[1];
        _loadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHistory = false);
    }
  }

  Color riskColor(String risk) {
    switch (risk) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _startNewSession(Map<String, dynamic> currentPatient) async {
    setState(() => _startingSession = true);
    try {
      final nextNumber = ((currentPatient['sessions'] as num?)?.toInt() ?? 0) + 1;
      await PatientStorage.addSession(
        _patientKey,
        {
          'sessionNumber': nextNumber,
          'procedure': currentPatient['procedureType'] ?? 'LLLT Session',
          'laserType': currentPatient['laserType'] ?? 'Diode',
          'wavelength': currentPatient['wavelength'] ?? 'Not set',
          'power': currentPatient['power'] ?? 'Not set',
          'energy': currentPatient['energy'] ?? 'Not set',
          'fluence': currentPatient['fluence'] ?? 'Not set',
          'applicationMode': currentPatient['applicationMode'] ?? 'Not set',
        },
      );
      await _loadHistory();
      if (!mounted) return;
      setState(() => _startingSession = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Session $nextNumber recorded!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _startingSession = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start session: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final id = widget.patient['id']?.toString();
    if (id == null || id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Patient'),
        content: Text(
          'Permanently delete ${widget.patient['name']} and all session/analysis history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await PatientStorage.deletePatient(id);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patient deleted.'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBody(
    Map<String, dynamic> patient, {
    required bool isWide,
  }) {
    final name = (patient['name'] ?? 'Patient').toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final risk = (patient['risk'] ?? 'Low').toString();
    final riskScore =
        ((patient['riskScore'] as num?)?.toInt() ?? 0).clamp(0, 100);
    final lastImageUrl = patient['lastImageUrl']?.toString();
    String? lastImageBase64 = patient['lastImageBase64']?.toString();
    if (lastImageBase64 == null || lastImageBase64.isEmpty) {
      for (final analysis in _analyses) {
        final candidate = analysis['imageBase64']?.toString();
        if (candidate != null && candidate.isNotEmpty) {
          lastImageBase64 = candidate;
          break;
        }
      }
    }

    final periodontalSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Periodontal Conditions'),
        infoCard(children: [
          infoRow(
            'Pocket Depth',
            (patient['pocketDepth'] ?? 'Not assessed').toString(),
          ),
          infoRow(
            'Bone Loss',
            (patient['boneLoss'] ?? 'Not assessed').toString(),
          ),
          infoRow(
            'Defect Type',
            (patient['defectType'] ?? 'Not assessed').toString(),
          ),
          infoRow(
            'Gingival Biotype',
            (patient['biotype'] ?? 'Not assessed').toString(),
          ),
          infoRow(
            'Disease Severity',
            (patient['diseaseSeverity'] ?? 'Not assessed').toString(),
          ),
        ]),
      ],
    );

    final historySection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Treatment History'),
        infoCard(children: [
          infoRow(
            'Sessions Completed',
            '${patient['sessions'] ?? 0} Sessions',
          ),
          infoRow(
            'Recommended Sessions',
            patient['recommendedSessions'] != null
                ? '${patient['recommendedSessions']} Sessions'
                : 'Not set',
          ),
          infoRow(
            'Healing Score',
            patient['healingScore'] != null
                ? '${patient['healingScore']} / 100'
                : '--',
          ),
          infoRow(
            'Healing Rate',
            (patient['healingRate'] ?? '--').toString(),
          ),
          infoRow(
            'Last Visit',
            (patient['lastVisit'] ?? 'N/A').toString(),
          ),
        ]),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// PROFILE HEADER
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${patient['age'] ?? '--'} yrs  •  ${patient['gender'] ?? 'N/A'}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (patient['contact'] ?? 'N/A').toString(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        /// RISK SCORE
        sectionTitle('Risk Score'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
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
          child: Row(
            children: [
              SizedBox(
                width: 70,
                height: 70,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: riskScore / 100,
                      strokeWidth: 8,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation(riskColor(risk)),
                    ),
                    Text(
                      '$riskScore',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Risk Level',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: riskColor(risk).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$risk Risk',
                      style: TextStyle(
                        color: riskColor(risk),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: periodontalSection),
              const SizedBox(width: 20),
              Expanded(child: historySection),
            ],
          )
        else ...[
          periodontalSection,
          const SizedBox(height: 20),
          historySection,
        ],

        if (lastImageBase64 != null && lastImageBase64.isNotEmpty) ...[
          const SizedBox(height: 20),
          sectionTitle('Latest Periodontal Image'),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              base64Decode(lastImageBase64),
              width: double.infinity,
              height: isWide ? 260 : 200,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 100,
                color: Colors.grey.shade200,
                child: const Center(
                  child: Text('Image preview unavailable'),
                ),
              ),
            ),
          ),
        ] else if (lastImageUrl != null && lastImageUrl.isNotEmpty) ...[
          const SizedBox(height: 20),
          sectionTitle('Latest Periodontal Image'),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              lastImageUrl,
              width: double.infinity,
              height: isWide ? 260 : 200,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 100,
                color: Colors.grey.shade200,
                child: const Center(
                  child: Text('Image preview unavailable offline'),
                ),
              ),
            ),
          ),
        ],

        if (_loadingHistory) ...[
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator()),
        ] else if (_sessions.isNotEmpty || _analyses.isNotEmpty) ...[
          const SizedBox(height: 20),
          sectionTitle('Clinical Records'),
          infoCard(
            children: [
              infoRow('Recorded Sessions', '${_sessions.length}'),
              infoRow('AI Analyses', '${_analyses.length}'),
            ],
          ),
        ],

        const SizedBox(height: 30),

        /// START NEW SESSION BUTTON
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
            onPressed: _startingSession ? null : () => _startNewSession(patient),
            icon: _startingSession
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.play_circle, color: Colors.white),
            label: Text(
              _startingSession
                  ? 'Recording Session...'
                  : 'Start New Session',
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
    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: PatientStorage.patientsNotifier,
      builder: (context, _, _) {
        final patient =
            PatientStorage.findPatient(_patientKey) ?? widget.patient;
        final name = (patient['name'] ?? 'Patient').toString();

        final deleteAction = patient['id'] != null
            ? IconButton(
                icon: _deleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.blue,
                        ),
                      )
                    : const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: _deleting ? null : _confirmDelete,
              )
            : null;

        final mobileScaffold = Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            backgroundColor: Colors.blue,
            title: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              if (patient['id'] != null)
                IconButton(
                  icon: _deleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline),
                  onPressed: _deleting ? null : _confirmDelete,
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _buildBody(patient, isWide: false),
          ),
        );

        return WebAppShell(
          title: name,
          activeSection: WebNavSection.patients,
          maxWidth: 960,
          showBackButton: true,
          headerActions: [?deleteAction],
          mobileScaffold: mobileScaffold,
          webBody: _buildBody(patient, isWide: true),
        );
      },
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

  Widget infoCard({required List<Widget> children}) {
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
