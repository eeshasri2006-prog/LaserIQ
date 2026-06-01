class PatientStorage {
  static final List<Map<String, dynamic>> patients = [];

  static void addPatient(Map<String, dynamic> patient) {
    patients.add(patient);
  }

  static Map<String, dynamic>? findPatient(String name) {
    try {
      return patients.firstWhere(
        (p) => p['name'].toString().toLowerCase() == name.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  static void updatePatient(String name, Map<String, dynamic> newData) {
    final index = patients.indexWhere(
      (p) => p['name'].toString().toLowerCase() == name.toLowerCase(),
    );
    if (index != -1) {
      patients[index] = {...patients[index], ...newData};
    }
  }
}