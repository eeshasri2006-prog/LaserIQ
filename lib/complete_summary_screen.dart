import 'package:flutter/material.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

class CompleteSummaryScreen extends StatefulWidget {
  const CompleteSummaryScreen({super.key});

  @override
  State<CompleteSummaryScreen> createState() => _CompleteSummaryScreenState();
}

class _CompleteSummaryScreenState extends State<CompleteSummaryScreen> {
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
        'summaryGenerated': true,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Summary saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save summary: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBody() {
    final p = selectedPatient;
    final lp = p?['laserParameters'] is Map<String, dynamic>
        ? p!['laserParameters'] as Map<String, dynamic>
        : null;
    final wavelength =
        (p?['wavelength'] ?? lp?['wavelength'] ?? '980 nm').toString();
    final power = (p?['power'] ?? lp?['power'] ?? '1.50 W').toString();
    final int plannedCount =
        ((p?['recommendedSessions'] as num?)?.toInt() ?? 5).clamp(1, 8);
    final int completedCount = (p?['sessions'] as num?)?.toInt() ?? 0;

    final List<Map<String, String>> timelineData = List.generate(
      plannedCount,
      (i) => {
        'session': 'Session ${i + 1}',
        'time': 'Week ${(i ~/ 2) + 1}',
        'wavelength': wavelength,
        'power': power,
      },
    );

    final List<Map<String, dynamic>> sessionData = List.generate(
      plannedCount,
      (i) => {
        'label': 'S${i + 1}',
        'percent': (((i + 1) / plannedCount) * 100).roundToDouble(),
      },
    );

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

          /// TOP CARDS
          Row(
            children: [
              _topCard(
                'Patient Risk',
                '${p['riskScore'] ?? 'N/A'}',
                Colors.orange,
                Icons.warning_amber,
              ),
              const SizedBox(width: 12),
              _topCard(
                'Disease Severity',
                (p['diseaseSeverity'] ?? p['risk'] ?? 'N/A').toString(),
                Colors.red,
                Icons.health_and_safety,
              ),
            ],
          ),
          const SizedBox(height: 12),

          /// HEALING SCORE
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'Healing Score',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  '${p['healingScore'] ?? '--'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  p['healingScore'] != null
                      ? 'out of 100 ($completedCount / $plannedCount sessions)'
                      : 'Run AI Analysis to compute score',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          /// TREATMENT TIMELINE
          sectionTitle('Treatment Timeline'),
          Container(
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Table(
                border: TableBorder(
                  horizontalInside: BorderSide(color: Colors.grey.shade200),
                ),
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(1.5),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(1.5),
                },
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: Colors.blue.shade50),
                    children: [
                      _tableHeader('Session'),
                      _tableHeader('Time'),
                      _tableHeader('Wavelength'),
                      _tableHeader('Power'),
                    ],
                  ),
                  ...timelineData.map(
                    (row) => TableRow(
                      children: [
                        _tableCell(row['session']!),
                        _tableCell(row['time']!),
                        _tableCell(row['wavelength']!),
                        _tableCell(row['power']!),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          /// BAR GRAPH
          sectionTitle('Session Progress'),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 20, 16, 16),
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
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: ['100%', '75%', '50%', '25%', '0%']
                            .map(
                              (l) => Text(
                                l,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: sessionData.map((session) {
                            final double percent = session['percent'] as double;
                            final double barHeight = (percent / 100) * 160;
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${percent.toInt()}%',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 28,
                                  height: barHeight,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        Colors.blue.shade700,
                                        Colors.blue.shade300,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 36),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: sessionData
                        .map(
                          (s) => Text(
                            s['label'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          /// TREATMENT COMPLETE
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 32),
                SizedBox(width: 14),
                Text(
                  'Treatment Plan Complete',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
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
              isSaving ? 'Saving...' : 'Save Summary',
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
          'Complete Summary',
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
      title: 'Complete Summary',
      activeSection: WebNavSection.reports,
      maxWidth: 920,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(),
    );
  }

  Widget _topCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _tableCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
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
