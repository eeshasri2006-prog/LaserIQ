import 'package:flutter/material.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

class NewPatientScreen extends StatefulWidget {
  const NewPatientScreen({super.key});

  @override
  State<NewPatientScreen> createState() => _NewPatientScreenState();
}

class _NewPatientScreenState extends State<NewPatientScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController altContactController = TextEditingController();

  double age = 25;
  bool isSaving = false;

  String gender = 'Male';
  String systemicHealth = 'Good';
  String smokingStatus = 'Non-Smoker';
  String alcoholConsumption = 'None';
  String medicationHistory = 'None';
  String nutrition = 'Good';
  String oralHygiene = 'Good';
  String previousTreatment = 'None';

  @override
  void dispose() {
    nameController.dispose();
    contactController.dispose();
    altContactController.dispose();
    super.dispose();
  }

  int _calculateRiskScore() {
    int score = 0;

    if (smokingStatus == 'Heavy Smoker') {
      score += 30;
    } else if (smokingStatus == 'Moderate Smoker') {
      score += 20;
    } else if (smokingStatus == 'Light Smoker') {
      score += 10;
    }

    if (alcoholConsumption == 'Heavy') {
      score += 20;
    } else if (alcoholConsumption == 'Moderate') {
      score += 10;
    } else if (alcoholConsumption == 'Occasional') {
      score += 5;
    }

    if (systemicHealth == 'Poor') {
      score += 20;
    } else if (systemicHealth == 'Fair') {
      score += 10;
    }

    if (oralHygiene == 'Poor') {
      score += 20;
    } else if (oralHygiene == 'Fair') {
      score += 10;
    }

    if (medicationHistory != 'None') score += 10;

    return score.clamp(0, 100);
  }

  String _calculateRisk(int score) {
    if (score >= 60) return 'High';
    if (score >= 30) return 'Medium';
    return 'Low';
  }

  Future<void> _savePatient() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter patient name')),
      );
      return;
    }

    if (contactController.text.trim().isNotEmpty &&
        altContactController.text.trim().isNotEmpty &&
        contactController.text.trim() == altContactController.text.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a different alternate number'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final riskScore = _calculateRiskScore();
    final patient = <String, dynamic>{
      'name': nameController.text.trim(),
      'age': age.toInt(),
      'gender': gender,
      'contact': contactController.text.trim().isEmpty
          ? 'N/A'
          : contactController.text.trim(),
      'altContact': altContactController.text.trim().isEmpty
          ? 'N/A'
          : altContactController.text.trim(),
      'risk': _calculateRisk(riskScore),
      'riskScore': riskScore,
      'lastVisit': PatientStorage.formattedToday(),
      'sessions': 0,
      'pocketDepth': 'Not assessed',
      'boneLoss': 'Not assessed',
      'defectType': 'Not assessed',
      'biotype': 'Not assessed',
      'diseaseSeverity': null,
      'healingScore': null,
      'healingRate': null,
      'recommendedSessions': null,
      'laserParameters': null,
      'explanationViewed': false,
      'systemicHealth': systemicHealth,
      'smokingStatus': smokingStatus,
      'alcoholConsumption': alcoholConsumption,
      'medicationHistory': medicationHistory,
      'nutrition': nutrition,
      'oralHygiene': oralHygiene,
      'previousTreatment': previousTreatment,
    };

    setState(() => isSaving = true);
    try {
      await PatientStorage.addPatient(patient);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patient saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save patient: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFormContent({required bool isWide}) {
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Basic Info'),
        buildTextField(
          controller: nameController,
          label: 'Patient Name',
          icon: Icons.person,
          isWide: isWide,
        ),
        const SizedBox(height: 16),
        if (isWide)
          Row(
            children: [
              Expanded(
                child: buildTextField(
                  controller: contactController,
                  label: 'Contact Number',
                  icon: Icons.phone,
                  keyboardType: TextInputType.phone,
                  isWide: true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: buildTextField(
                  controller: altContactController,
                  label: 'Alternate Mobile Number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  isWide: true,
                ),
              ),
            ],
          )
        else ...[
          buildTextField(
            controller: contactController,
            label: 'Contact Number',
            icon: Icons.phone,
            keyboardType: TextInputType.phone,
            isWide: false,
          ),
          const SizedBox(height: 16),
          buildTextField(
            controller: altContactController,
            label: 'Alternate Mobile Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            isWide: false,
          ),
        ],
        const SizedBox(height: 20),

        /// AGE SLIDER
        sectionTitle('Age: ${age.toInt()} years'),
        Slider(
          value: age,
          min: 1,
          max: 100,
          divisions: 99,
          activeColor: Colors.blue,
          label: age.toInt().toString(),
          onChanged: (val) => setState(() => age = val),
        ),
        const SizedBox(height: 10),

        /// GENDER
        sectionTitle('Gender'),
        buildChipGroup(
          options: ['Male', 'Female', 'Others'],
          selected: gender,
          onSelect: (val) => setState(() => gender = val),
        ),
        const SizedBox(height: 20),

        /// SYSTEMIC HEALTH
        sectionTitle('Systemic Health'),
        buildChipGroup(
          options: ['Excellent', 'Good', 'Fair', 'Poor'],
          selected: systemicHealth,
          onSelect: (val) => setState(() => systemicHealth = val),
        ),
        const SizedBox(height: 20),

        /// SMOKING STATUS
        sectionTitle('Smoking Status'),
        buildChipGroup(
          options: [
            'Non-Smoker',
            'Light Smoker',
            'Moderate Smoker',
            'Heavy Smoker',
          ],
          selected: smokingStatus,
          onSelect: (val) => setState(() => smokingStatus = val),
        ),
        const SizedBox(height: 20),

        /// ALCOHOL
        sectionTitle('Alcohol Consumption'),
        buildChipGroup(
          options: ['None', 'Occasional', 'Moderate', 'Heavy'],
          selected: alcoholConsumption,
          onSelect: (val) => setState(() => alcoholConsumption = val),
        ),
        const SizedBox(height: 20),

        /// MEDICATION
        sectionTitle('Medication History'),
        buildChipGroup(
          options: [
            'None',
            'Blood Thinners',
            'Immunosuppressants',
            'Antibiotics',
            'Other',
          ],
          selected: medicationHistory,
          onSelect: (val) => setState(() => medicationHistory = val),
        ),
        const SizedBox(height: 20),

        /// NUTRITION
        sectionTitle('Nutrition'),
        buildChipGroup(
          options: ['Excellent', 'Good', 'Fair', 'Poor'],
          selected: nutrition,
          onSelect: (val) => setState(() => nutrition = val),
        ),
        const SizedBox(height: 20),

        /// ORAL HYGIENE
        sectionTitle('Oral Hygiene'),
        buildChipGroup(
          options: ['Excellent', 'Good', 'Fair', 'Poor'],
          selected: oralHygiene,
          onSelect: (val) => setState(() => oralHygiene = val),
        ),
        const SizedBox(height: 20),

        /// PREVIOUS TREATMENT
        sectionTitle('Previous Treatment'),
        buildChipGroup(
          options: [
            'None',
            'Scaling & Root Planing',
            'Periodontal Surgery',
            'Previous Surgery',
            'Previous LLLT',
            'Multiple Treatment',
          ],
          selected: previousTreatment,
          onSelect: (val) => setState(() => previousTreatment = val),
        ),
        const SizedBox(height: 30),

        /// SAVE BUTTON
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
            onPressed: isSaving ? null : _savePatient,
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
              isSaving ? 'Saving...' : 'Save Patient',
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

    if (!isWide) return fields;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: fields,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobileScaffold = Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'New Patient',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildFormContent(isWide: false),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );

    return WebAppShell(
      title: 'New Patient',
      activeSection: WebNavSection.newPatient,
      maxWidth: 880,
      showBackButton: false,
      mobileScaffold: mobileScaffold,
      webBody: _buildFormContent(isWide: true),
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

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isWide = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: isWide ? const Color(0xFFF8FAFC) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: isWide
              ? const BorderSide(color: Color(0xFFE2E8F0))
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: isWide
              ? const BorderSide(color: Color(0xFFE2E8F0))
              : BorderSide.none,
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
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blue : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isSelected ? Colors.blue : Colors.grey.shade300,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                ),
              ],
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
