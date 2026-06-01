import 'package:flutter/material.dart';
import 'patient_storage.dart';

class NewPatientScreen extends StatefulWidget {
  const NewPatientScreen({super.key});

  @override
  State<NewPatientScreen> createState() => _NewPatientScreenState();
}

class _NewPatientScreenState extends State<NewPatientScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController contactController = TextEditingController();

  double age = 25;

  String gender = 'Male';
  String systemicHealth = 'Good';
  String smokingStatus = 'Non-Smoker';
  String alcoholConsumption = 'None';
  String medicationHistory = 'None';
  String nutrition = 'Good';
  String oralHygiene = 'Good';
  String previousTreatment = 'None';

  String _calculateRisk() {
    int score = 0;

    if (smokingStatus == 'Heavy Smoker') score += 30;
    else if (smokingStatus == 'Moderate Smoker') score += 20;
    else if (smokingStatus == 'Light Smoker') score += 10;

    if (alcoholConsumption == 'Heavy') score += 20;
    else if (alcoholConsumption == 'Moderate') score += 10;
    else if (alcoholConsumption == 'Occasional') score += 5;

    if (systemicHealth == 'Poor') score += 20;
    else if (systemicHealth == 'Fair') score += 10;

    if (oralHygiene == 'Poor') score += 20;
    else if (oralHygiene == 'Fair') score += 10;

    if (medicationHistory != 'None') score += 10;

    if (score >= 60) return 'High';
    if (score >= 30) return 'Medium';
    return 'Low';
  }

  int _calculateRiskScore() {
    int score = 0;

    if (smokingStatus == 'Heavy Smoker') score += 30;
    else if (smokingStatus == 'Moderate Smoker') score += 20;
    else if (smokingStatus == 'Light Smoker') score += 10;

    if (alcoholConsumption == 'Heavy') score += 20;
    else if (alcoholConsumption == 'Moderate') score += 10;
    else if (alcoholConsumption == 'Occasional') score += 5;

    if (systemicHealth == 'Poor') score += 20;
    else if (systemicHealth == 'Fair') score += 10;

    if (oralHygiene == 'Poor') score += 20;
    else if (oralHygiene == 'Fair') score += 10;

    if (medicationHistory != 'None') score += 10;

    return score.clamp(0, 100);
  }

  void _savePatient() {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter patient name')),
      );
      return;
    }

    final patient = {
      'name': nameController.text.trim(),
      'age': age.toInt(),
      'gender': gender,
      'contact': contactController.text.trim().isEmpty
          ? 'N/A'
          : contactController.text.trim(),
      'risk': _calculateRisk(),
      'riskScore': _calculateRiskScore(),
      'lastVisit': _formattedDate(),
      'sessions': 0,
      'pocketDepth': 'Not assessed',
      'boneLoss': 'Not assessed',
      'defectType': 'Not assessed',
      'biotype': 'Not assessed',
      'systemicHealth': systemicHealth,
      'smokingStatus': smokingStatus,
      'alcoholConsumption': alcoholConsumption,
      'medicationHistory': medicationHistory,
      'nutrition': nutrition,
      'oralHygiene': oralHygiene,
      'previousTreatment': previousTreatment,
    };

    PatientStorage.addPatient(patient);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Patient saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')} '
        '${_monthName(now.month)} ${now.year}';
  }

  String _monthName(int month) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            sectionTitle('Basic Info'),

            buildTextField(
              controller: nameController,
              label: 'Patient Name',
              icon: Icons.person,
            ),

            const SizedBox(height: 16),

            buildTextField(
              controller: contactController,
              label: 'Contact Number',
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
            ),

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
                'Heavy Smoker'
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
                'Other'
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
                'Multiple Treatment'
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
                onPressed: _savePatient,
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  'Save Patient',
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

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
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