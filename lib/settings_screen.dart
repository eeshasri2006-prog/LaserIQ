import 'package:flutter/material.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

class SettingsStorage {
  static String doctorName = '';
  static String clinicName = '';
  static String contactNumber = '';
  static bool notifications = true;
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int? expandedIndex;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await PatientStorage.getUserProfile();
      if (profile != null && mounted) {
        setState(() {
          SettingsStorage.doctorName = (profile['name'] ?? '').toString();
          SettingsStorage.clinicName =
              (profile['clinicName'] ?? '').toString();
          SettingsStorage.contactNumber = (profile['phone'] ?? '').toString();
          SettingsStorage.notifications =
              profile['notifications'] as bool? ?? true;
        });
      }
    } catch (_) {}
  }

  Widget _buildBody() {
    return Column(
      children: [
        _settingsTile(
          index: 0,
          icon: Icons.person,
          color: Colors.blue,
          title: 'Personal Details',
          subtitle: 'Doctor name, clinic, contact',
          child: _PersonalDetailsExpanded(
            onSaved: () => setState(() {}),
          ),
        ),
        const SizedBox(height: 14),
        _settingsTile(
          index: 1,
          icon: Icons.tune,
          color: Colors.teal,
          title: 'App Preferences',
          subtitle: 'Notifications',
          child: _AppPreferencesExpanded(
            onChanged: () => setState(() {}),
          ),
        ),
        const SizedBox(height: 14),
        _settingsTile(
          index: 2,
          icon: Icons.storage,
          color: Colors.orange,
          title: 'Data & Storage',
          subtitle: 'Clear data, storage info',
          child: _DataStorageExpanded(
            onCleared: () => setState(() {}),
          ),
        ),
        const SizedBox(height: 14),
        _settingsTile(
          index: 3,
          icon: Icons.info_outline,
          color: Colors.purple,
          title: 'About',
          subtitle: 'Version, developer, support',
          child: const _AboutExpanded(),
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
          'Settings',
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
      title: 'Settings',
      activeSection: WebNavSection.settings,
      maxWidth: 820,
      showBackButton: false,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(),
    );
  }

  Widget _settingsTile({
    required int index,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final bool isExpanded = expandedIndex == index;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                expandedIndex = isExpanded ? null : index;
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: child,
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// 1. PERSONAL DETAILS
// ─────────────────────────────────────────
class _PersonalDetailsExpanded extends StatefulWidget {
  final VoidCallback onSaved;
  const _PersonalDetailsExpanded({required this.onSaved});

  @override
  State<_PersonalDetailsExpanded> createState() =>
      _PersonalDetailsExpandedState();
}

class _PersonalDetailsExpandedState extends State<_PersonalDetailsExpanded> {
  bool isEditing = false;
  bool isSaving = false;

  late TextEditingController doctorController;
  late TextEditingController clinicController;
  late TextEditingController contactController;

  @override
  void initState() {
    super.initState();
    doctorController = TextEditingController(text: SettingsStorage.doctorName);
    clinicController = TextEditingController(text: SettingsStorage.clinicName);
    contactController =
        TextEditingController(text: SettingsStorage.contactNumber);
  }

  @override
  void didUpdateWidget(covariant _PersonalDetailsExpanded oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isEditing) {
      doctorController.text = SettingsStorage.doctorName;
      clinicController.text = SettingsStorage.clinicName;
      contactController.text = SettingsStorage.contactNumber;
    }
  }

  @override
  void dispose() {
    doctorController.dispose();
    clinicController.dispose();
    contactController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = doctorController.text.trim();
    final clinic = clinicController.text.trim();
    final contact = contactController.text.trim();

    setState(() => isSaving = true);
    try {
      await PatientStorage.updateUserProfile({
        'name': name,
        'clinicName': clinic,
        'phone': contact,
      });

      SettingsStorage.doctorName = name;
      SettingsStorage.clinicName = clinic;
      SettingsStorage.contactNumber = contact;

      if (!mounted) return;
      setState(() {
        isEditing = false;
        isSaving = false;
      });
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = SettingsStorage.doctorName.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey.shade200),
          const SizedBox(height: 8),
          if (!isEditing && hasData) ...[
            _infoRow(
              Icons.person,
              'Doctor',
              'Dr. ${SettingsStorage.doctorName}',
            ),
            _infoRow(
              Icons.local_hospital,
              'Clinic',
              SettingsStorage.clinicName,
            ),
            _infoRow(Icons.phone, 'Contact', SettingsStorage.contactNumber),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => isEditing = true),
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Edit'),
                style: TextButton.styleFrom(foregroundColor: Colors.blue),
              ),
            ),
          ],
          if (isEditing || !hasData) ...[
            _buildField(doctorController, 'Doctor Name', Icons.person),
            const SizedBox(height: 12),
            _buildField(
              clinicController,
              'Clinic Name',
              Icons.local_hospital,
            ),
            const SizedBox(height: 12),
            _buildField(
              contactController,
              'Contact Number',
              Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: isSaving ? null : _save,
                icon: const Icon(Icons.save, color: Colors.white),
                label: Text(
                  isSaving ? 'Saving...' : 'Save',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blue),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// 2. APP PREFERENCES
// ─────────────────────────────────────────
class _AppPreferencesExpanded extends StatefulWidget {
  final VoidCallback onChanged;
  const _AppPreferencesExpanded({required this.onChanged});

  @override
  State<_AppPreferencesExpanded> createState() =>
      _AppPreferencesExpandedState();
}

class _AppPreferencesExpandedState extends State<_AppPreferencesExpanded> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        children: [
          Divider(color: Colors.grey.shade200),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Notifications',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            subtitle: Text(
              SettingsStorage.notifications
                  ? 'Session reminders are on'
                  : 'Notifications are off',
              style: const TextStyle(color: Colors.grey),
            ),
            secondary: CircleAvatar(
              backgroundColor: Colors.blue.shade50,
              child: Icon(
                SettingsStorage.notifications
                    ? Icons.notifications_active
                    : Icons.notifications_off,
                color: Colors.blue,
              ),
            ),
            value: SettingsStorage.notifications,
            activeThumbColor: Colors.blue,
            onChanged: (val) async {
              setState(() => SettingsStorage.notifications = val);
              widget.onChanged();
              try {
                await PatientStorage.updateUserProfile({'notifications': val});
              } catch (_) {}
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// 3. DATA & STORAGE
// ─────────────────────────────────────────
class _DataStorageExpanded extends StatefulWidget {
  final VoidCallback onCleared;
  const _DataStorageExpanded({required this.onCleared});

  @override
  State<_DataStorageExpanded> createState() => _DataStorageExpandedState();
}

class _DataStorageExpandedState extends State<_DataStorageExpanded> {
  bool isClearing = false;

  int get patientCount => PatientStorage.patients.length;

  double get usedStorageMB => (patientCount * 0.012).clamp(0.001, 50.0);

  double get totalStorageMB => 50.0;

  void _clearData() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete all your patient records from Firestore. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => isClearing = true);
              try {
                await PatientStorage.clearAllPatients();
                if (!mounted) return;
                setState(() => isClearing = false);
                widget.onCleared();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All patient data cleared!'),
                    backgroundColor: Colors.red,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                setState(() => isClearing = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to clear data: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'Clear',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: PatientStorage.patientsNotifier,
      builder: (context, _, _) {
        final double percent = usedStorageMB / totalStorageMB;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(color: Colors.grey.shade200),
              const SizedBox(height: 10),
              const Text(
                'App Storage',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 14,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Used: ${usedStorageMB.toStringAsFixed(3)} MB',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Total: ${totalStorageMB.toStringAsFixed(0)} MB',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Patients stored: $patientCount',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isClearing ? null : _clearData,
                  icon: const Icon(Icons.delete_forever, color: Colors.white),
                  label: Text(
                    isClearing ? 'Clearing...' : 'Clear All Patient Data',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// 4. ABOUT
// ─────────────────────────────────────────
class _AboutExpanded extends StatelessWidget {
  const _AboutExpanded();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        children: [
          Divider(color: Colors.grey.shade200),
          _aboutRow(Icons.apps, Colors.blue, 'App Version', 'LaserIQ v1.0.0'),
          Divider(color: Colors.grey.shade100),
          _aboutRow(
            Icons.code,
            Colors.teal,
            'Developer',
            'eeshasrimadhumitham1261.sse@saveetha.com',
          ),
          Divider(color: Colors.grey.shade100),
          _aboutRow(
            Icons.support_agent,
            Colors.purple,
            'Contact Support',
            'support@laseriq.com',
          ),
          Divider(color: Colors.grey.shade100),
          _aboutRow(
            Icons.privacy_tip_outlined,
            Colors.orange,
            'Privacy Policy',
            'Terms and conditions apply',
          ),
        ],
      ),
    );
  }

  Widget _aboutRow(IconData icon, Color color, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
