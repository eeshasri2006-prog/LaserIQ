import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          _buildAppBar(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('Quick Actions'),
                  const SizedBox(height: 10),
                  _buildActionGrid(context),
                  const SizedBox(height: 22),
                  _sectionLabel('Summary'),
                  const SizedBox(height: 10),
                  _buildSummaryWide(),
                  const SizedBox(height: 12),
                  _buildSummaryRow(),
                  const SizedBox(height: 22),
                  _sectionLabel('Recent Activity'),
                  const SizedBox(height: 10),
                  _buildRecentActivity(context),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      color: const Color(0xFF2196F3),
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Welcome back 👋',
                  style: TextStyle(fontSize: 13, color: Colors.white70)),
              SizedBox(height: 2),
              Text('LASER IQ',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2)),
            ],
          ),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/settings'),
            child: const CircleAvatar(
              radius: 20,
              backgroundColor: Colors.white24,
              child: Text('Dr',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text.toUpperCase(),
        style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF757575),
            letterSpacing: 0.8));
  }

  Widget _buildActionGrid(BuildContext context) {
    final actions = [
      ['New Patient', 'Add & assess', '➕', '/new-patient', 0xFFE3F2FD],
      ['Previous Cases', 'View history', '📂', '/previous-cases', 0xFFE8F5E9],
      ['Reports', 'Analytics', '📊', '/reports', 0xFFFFF8E1],
      ['Settings', 'Preferences', '⚙️', '/settings', 0xFFFCE4EC],
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: actions.map((a) {
        return GestureDetector(
          onTap: () => Navigator.pushNamed(context, a[3] as String),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF2196F3).withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                      color: Color(a[4] as int),
                      borderRadius: BorderRadius.circular(12)),
                  child: Center(
                      child: Text(a[2] as String,
                          style: const TextStyle(fontSize: 20))),
                ),
                const Spacer(),
                Text(a[0] as String,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF212121))),
                const SizedBox(height: 2),
                Text(a[1] as String,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF757575))),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummaryWide() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF2196F3).withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Avg Healing Rate',
                  style: TextStyle(fontSize: 12, color: Colors.white70)),
              SizedBox(height: 4),
              Text('78%',
                  style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              SizedBox(height: 4),
              Text('Across all active patients',
                  style: TextStyle(fontSize: 11, color: Colors.white60)),
            ],
          ),
          const Text('🦷', style: TextStyle(fontSize: 44)),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    final stats = [
      ['Active Patients', '24', '↑ +3 this week', 0xFFE8F5E9, 0xFF388E3C],
      ['LLLT Sessions', '142', '↑ +12 today', 0xFFE3F2FD, 0xFF1976D2],
      ['Severe Cases', '07', '⚠ Needs review', 0xFFFFF3E0, 0xFFE65100],
      ['Completed', '89', '✓ This month', 0xFFE8F5E9, 0xFF388E3C],
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: stats.map((s) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF2196F3).withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s[0] as String,
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF757575))),
              const SizedBox(height: 4),
              Text(s[1] as String,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2196F3))),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: Color(s[3] as int),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(s[2] as String,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(s[4] as int))),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    final items = [
      ['Patient #P-024', 'Session 4 completed — Moderate healing', '2h ago', '👤'],
      ['Patient #P-023', 'Severe — 8 sessions recommended', '5h ago', '🔴'],
      ['Patient #P-021', 'Treatment completed — Fast healing', 'Yesterday', '✅'],
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF2196F3).withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((e) {
          final isLast = e.key == items.length - 1;
          final item = e.value;
          return GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/previous-cases'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: isLast ? null : const Border(
                    bottom: BorderSide(color: Color(0xFFF5F5F5))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: const BoxDecoration(
                        color: Color(0xFFE3F2FD), shape: BoxShape.circle),
                    child: Center(child: Text(item[3],
                        style: const TextStyle(fontSize: 16))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item[0],
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF212121))),
                        const SizedBox(height: 2),
                        Text(item[1],
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF757575))),
                      ],
                    ),
                  ),
                  Text(item[2],
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFFBDBDBD))),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home, 'Home', true, () {}),
              _navItem(Icons.person_add, 'New', false,
                  () => Navigator.pushNamed(context, '/new-patient')),
              _navItem(Icons.folder_open, 'Cases', false,
                  () => Navigator.pushNamed(context, '/previous-cases')),
              _navItem(Icons.bar_chart, 'Reports', false,
                  () => Navigator.pushNamed(context, '/reports')),
              _navItem(Icons.settings, 'Settings', false,
                  () => Navigator.pushNamed(context, '/settings')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool active, VoidCallback onTap) {
    final color = active ? const Color(0xFF2196F3) : const Color(0xFFBDBDBD);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
        ],
      ),
    );
  }
}

