import 'package:flutter/material.dart';
import 'new_patient_screen.dart';
import 'reports_screen.dart';
import 'patients_screen.dart';
import 'patient_profile_screen.dart';
import 'responsive_shell.dart';
import 'settings_screen.dart';
import 'patient_storage.dart';

class DashboardScreen extends StatefulWidget {
  final String userEmail;

  const DashboardScreen({
    super.key,
    required this.userEmail,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Stream<List<Map<String, dynamic>>> _patientsStream;

  @override
  void initState() {
    super.initState();
    _patientsStream = PatientStorage.streamPatients();
  }

  Widget _buildContent(
    BuildContext context,
    AsyncSnapshot<List<Map<String, dynamic>>> snapshot, {
    required bool isWide,
  }) {
    final patients = snapshot.data ?? PatientStorage.patients;
    final bool hasPatients = patients.isNotEmpty;

    final int totalPatients = patients.length;
    final int highRisk = patients.where((p) => p['risk'] == 'High').length;
    final int totalCompletedSessions = patients.fold<int>(
      0,
      (sum, p) => sum + ((p['sessions'] as num?)?.toInt() ?? 0),
    );
    final int totalRecommendedSessions = patients.fold<int>(
      0,
      (sum, p) => sum + ((p['recommendedSessions'] as num?)?.toInt() ?? 0),
    );

    final scoredPatients = patients
        .where((p) => p['healingScore'] is num)
        .map((p) => (p['healingScore'] as num).toDouble())
        .toList();
    final String avgHealingDisplay = scoredPatients.isEmpty
        ? '--'
        : '${(scoredPatients.reduce((a, b) => a + b) / scoredPatients.length).round()}%';

    final String totalSessionsDisplay = !hasPatients
        ? '--'
        : (totalRecommendedSessions > 0
            ? '$totalCompletedSessions / $totalRecommendedSessions'
            : '$totalCompletedSessions');

    final String lastPatient = hasPatients
        ? (patients.first['name']?.toString().isNotEmpty == true
            ? patients.first['name'].toString()
            : '--')
        : '--';

    final int wideCols = MediaQuery.sizeOf(context).width >= 1120 ? 5 : 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// WELCOME CARD
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isWide ? 24 : 20),
          decoration: BoxDecoration(
            gradient: isWide
                ? const LinearGradient(
                    colors: [Color(0xFF1565C0), Color(0xFF2196F3)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isWide ? null : Colors.blue,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome Back 👋',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 10),
              Text(
                widget.userEmail,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Laser IQ Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (snapshot.hasError) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              'Sync issue: ${snapshot.error}',
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        ],

        const SizedBox(height: 25),

        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        /// GRID
        GridView.count(
          crossAxisCount: isWide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: isWide ? 1.35 : 1.1,
          children: [
            dashboardCard(
              icon: Icons.person_add,
              title: 'New Patient',
              color: Colors.blue,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NewPatientScreen(),
                  ),
                );
              },
            ),
            dashboardCard(
              icon: Icons.people,
              title: 'Patients',
              color: Colors.green,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PatientsScreen(),
                  ),
                );
              },
            ),
            dashboardCard(
              icon: Icons.analytics,
              title: 'Reports',
              color: Colors.orange,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReportsScreen(),
                  ),
                );
              },
            ),
            dashboardCard(
              icon: Icons.settings,
              title: 'Settings',
              color: Colors.purple,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
            ),
          ],
        ),

        const SizedBox(height: 30),

        /// STATS CARDS
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Overview',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (snapshot.connectionState == ConnectionState.waiting &&
                !hasPatients)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),

        const SizedBox(height: 15),

        GridView.count(
          crossAxisCount: isWide ? wideCols : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: isWide ? 1.25 : 1.35,
          children: [
            statCard(
              title: 'Total Patients',
              value: hasPatients ? '$totalPatients' : '--',
              icon: Icons.people,
              color: Colors.blue,
            ),
            statCard(
              title: 'High Risk',
              value: hasPatients ? '$highRisk' : '--',
              icon: Icons.warning_amber,
              color: Colors.red,
            ),
            statCard(
              title: 'Total Sessions',
              value: totalSessionsDisplay,
              icon: Icons.medical_services,
              color: Colors.green,
              smallText: totalRecommendedSessions > 0,
            ),
            statCard(
              title: 'Avg Healing Score',
              value: avgHealingDisplay,
              icon: Icons.favorite,
              color: Colors.teal,
            ),
            statCard(
              title: 'Last Added',
              value: lastPatient,
              icon: Icons.person_add,
              color: Colors.orange,
              smallText: true,
            ),
          ],
        ),

        const SizedBox(height: 30),

        /// RECENT ACTIVITY
        const Text(
          'Recent Activity',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        if (!hasPatients) ...[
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
            child: const Column(
              children: [
                Icon(Icons.inbox, color: Colors.grey, size: 40),
                SizedBox(height: 10),
                Text(
                  'No activity yet',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Add a new patient to get started',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ] else ...[
          ...patients.take(5).map(
                (p) => activityTile(
                  icon: Icons.person,
                  title: p['name']?.toString() ?? 'Unknown',
                  subtitle:
                      'Last visit ${p['lastVisit'] ?? 'N/A'}  •  ${p['risk'] ?? 'N/A'} Risk',
                  color: p['risk'] == 'High'
                      ? Colors.red
                      : p['risk'] == 'Medium'
                          ? Colors.orange
                          : Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            PatientProfileScreen(patient: p),
                      ),
                    );
                  },
                ),
              ),
        ],

        activityTile(
          icon: Icons.check_circle,
          title: 'System Login Successful',
          subtitle: 'Welcome to Laser IQ',
          color: Colors.green,
        ),

        activityTile(
          icon: Icons.security,
          title: 'Secure Access Enabled',
          subtitle: 'Your session is protected',
          color: Colors.blue,
        ),

        const SizedBox(height: 30),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _patientsStream,
      initialData: PatientStorage.patients,
      builder: (context, snapshot) {
        final mobileScaffold = Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            backgroundColor: Colors.blue,
            elevation: 0,
            title: const Text(
              'Laser IQ',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => confirmAndSignOut(context),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _buildContent(context, snapshot, isWide: false),
          ),
        );

        return WebAppShell(
          title: 'Dashboard',
          activeSection: WebNavSection.dashboard,
          showBackButton: false,
          mobileScaffold: mobileScaffold,
          webBody: _buildContent(context, snapshot, isWide: true),
        );
      },
    );
  }

  Widget statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool smallText = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: smallText ? 15 : 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget dashboardCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget activityTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}
