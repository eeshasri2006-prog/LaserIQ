import 'package:flutter/material.dart';
import 'patient_storage.dart';

class PatientSearchWidget extends StatefulWidget {
  final Function(Map<String, dynamic>) onPatientSelected;

  const PatientSearchWidget({
    super.key,
    required this.onPatientSelected,
  });

  @override
  State<PatientSearchWidget> createState() => _PatientSearchWidgetState();
}

class _PatientSearchWidgetState extends State<PatientSearchWidget> {
  final TextEditingController searchController = TextEditingController();
  List<Map<String, dynamic>> results = [];
  Map<String, dynamic>? selectedPatient;

  void _search(String query) {
    setState(() {
      if (query.isEmpty) {
        results = [];
      } else {
        results = PatientStorage.patients
            .where((p) => p['name']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        if (selectedPatient == null) ...[
          TextField(
            controller: searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search patient by name...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          if (results.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: Colors.grey.shade200),
                itemBuilder: (context, index) {
                  final p = results[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade50,
                      child: Text(
                        p['name'][0],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    title: Text(p['name']),
                    subtitle: Text(
                        '${p['age']} yrs • ${p['gender']}'),
                    onTap: () {
                      setState(() {
                        selectedPatient = p;
                        results = [];
                        searchController.clear();
                      });
                      widget.onPatientSelected(p);
                    },
                  );
                },
              ),
            ),

          if (PatientStorage.patients.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No patients found. Please add a patient first from New Patient screen.',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
        ],

        if (selectedPatient != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.green.shade100,
                  child: Text(
                    selectedPatient!['name'][0],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedPatient!['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${selectedPatient!['age']} yrs • ${selectedPatient!['gender']}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () {
                    setState(() {
                      selectedPatient = null;
                    });
                    widget.onPatientSelected({});
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}