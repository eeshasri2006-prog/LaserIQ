import 'package:flutter/material.dart';
import 'patient_storage.dart';
import 'patient_profile_screen.dart';
import 'responsive_shell.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController searchController = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _patientsStream;
  String selectedFilter = 'All';
  String selectedSort = 'Name';

  @override
  void initState() {
    super.initState();
    _patientsStream = PatientStorage.streamPatients();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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

  List<Map<String, dynamic>> _filterAndSort(
    List<Map<String, dynamic>> source,
  ) {
    final List<Map<String, dynamic>> list = source.where((p) {
      final matchSearch = (p['name'] ?? '')
          .toString()
          .toLowerCase()
          .contains(searchController.text.toLowerCase());
      final matchFilter =
          selectedFilter == 'All' || p['risk'] == selectedFilter;
      return matchSearch && matchFilter;
    }).toList();

    if (selectedSort == 'Name') {
      list.sort(
        (a, b) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['name'] ?? '').toString().toLowerCase()),
      );
    } else {
      list.sort(
        (a, b) => ((b['sessions'] as num?)?.toInt() ?? 0)
            .compareTo((a['sessions'] as num?)?.toInt() ?? 0),
      );
    }

    return list;
  }

  Widget _buildFilterHeader({required bool isWide}) {
    final searchField = TextField(
      controller: searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search patient by name...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
      ),
    );

    final filterRow = Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Low', 'Medium', 'High']
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selectedFilter == filter,
                        selectedColor:
                            riskColor(filter).withValues(alpha: 0.2),
                        onSelected: (_) => setState(() {
                          selectedFilter = filter;
                        }),
                        labelStyle: TextStyle(
                          color: selectedFilter == filter
                              ? riskColor(filter)
                              : Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.sort, color: Colors.blue),
          onSelected: (val) => setState(() => selectedSort = val),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'Name',
              child: Text('Sort by Name'),
            ),
            PopupMenuItem(
              value: 'Sessions',
              child: Text('Sort by Sessions'),
            ),
          ],
        ),
      ],
    );

    if (isWide) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(flex: 3, child: searchField),
            const SizedBox(width: 20),
            Expanded(flex: 3, child: filterRow),
          ],
        ),
      );
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          searchField,
          const SizedBox(height: 12),
          filterRow,
        ],
      ),
    );
  }

  Widget _buildPatientCard(BuildContext context, Map<String, dynamic> patient) {
    final name = (patient['name'] ?? 'Unknown').toString();
    final risk = (patient['risk'] ?? 'Low').toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PatientProfileScreen(patient: patient),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: riskColor(risk).withValues(alpha: 0.15),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: riskColor(risk),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${patient['age'] ?? '--'} yrs  •  ${patient['gender'] ?? 'N/A'}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: riskColor(risk).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  risk,
                  style: TextStyle(
                    color: riskColor(risk),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListBody({required bool isWide}) {
    return Column(
      children: [
        _buildFilterHeader(isWide: isWide),
        if (isWide) const SizedBox(height: 18),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _patientsStream,
            initialData: PatientStorage.patients,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  (snapshot.data ?? const []).isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load patients: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                );
              }

              final filteredPatients =
                  _filterAndSort(snapshot.data ?? const []);

              if (filteredPatients.isEmpty) {
                return const Center(
                  child: Text(
                    'No patients found.\nAdd a new patient from dashboard.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                );
              }

              if (isWide) {
                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 92,
                  ),
                  itemCount: filteredPatients.length,
                  itemBuilder: (context, index) =>
                      _buildPatientCard(context, filteredPatients[index]),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredPatients.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildPatientCard(context, filteredPatients[index]),
                ),
              );
            },
          ),
        ),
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
          'Patients',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _buildListBody(isWide: false),
    );

    return WebAppShell(
      title: 'Patients',
      activeSection: WebNavSection.patients,
      showBackButton: false,
      scrollable: false,
      mobileScaffold: mobileScaffold,
      webBody: _buildListBody(isWide: true),
    );
  }
}
