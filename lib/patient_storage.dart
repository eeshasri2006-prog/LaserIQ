import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class PatientStorageException implements Exception {
  final String message;
  const PatientStorageException(this.message);

  @override
  String toString() => message;
}

class PatientStorage {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  static final List<Map<String, dynamic>> _cache = [];
  static final ValueNotifier<List<Map<String, dynamic>>> patientsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>(const []);

  static String? _cachedUid;
  static bool _loadedFromFirestore = false;
  static String? pendingPhone;

  static List<Map<String, dynamic>> get patients {
    _syncAuthCache();
    return List.unmodifiable(_cache);
  }

  static User _requireVerifiedUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const PatientStorageException('You must be signed in.');
    }
    if (!user.emailVerified) {
      throw const PatientStorageException(
        'Please verify your email address before accessing patient records.',
      );
    }
    return user;
  }

  static void _syncAuthCache() {
    final uid = _auth.currentUser?.uid;
    if (uid != _cachedUid) {
      _cache.clear();
      patientsNotifier.value = const [];
      _cachedUid = uid;
      _loadedFromFirestore = false;
    }
  }

  static void clearCache() {
    _cache.clear();
    patientsNotifier.value = const [];
    _cachedUid = null;
    _loadedFromFirestore = false;
    pendingPhone = null;
  }

  static DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  static CollectionReference<Map<String, dynamic>> _patientsCol(String uid) =>
      _userDoc(uid).collection('patients');

  static CollectionReference<Map<String, dynamic>> _sessionsCol(
    String uid,
    String patientId,
  ) =>
      _patientsCol(uid).doc(patientId).collection('sessions');

  static CollectionReference<Map<String, dynamic>> _analysesCol(
    String uid,
    String patientId,
  ) =>
      _patientsCol(uid).doc(patientId).collection('analyses');

  static Future<void> _commitWrite(Future<void> writeFuture) async {
    try {
      await writeFuture.timeout(const Duration(seconds: 6));
    } on TimeoutException {
      // With Firestore persistence enabled, writes are queued locally
      // and synced automatically when connectivity returns.
    }
  }

  static String formattedToday() {
    final now = DateTime.now();
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${now.day.toString().padLeft(2, '0')} '
        '${months[now.month]} ${now.year}';
  }

  static double? _extractNumber(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final str = value.toString().trim();
    if (str.isEmpty || str == 'Not assessed' || str == 'Not set' || str == 'N/A') {
      return null;
    }
    final cleaned = str.replaceAll(RegExp(r'[^0-9.\-]'), '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static void _validatePatientFields(
    Map<String, dynamic> data, {
    required bool isCreate,
  }) {
    if (data.containsKey('password')) {
      throw const PatientStorageException(
        'Passwords cannot be stored in Firestore.',
      );
    }

    if (isCreate || data.containsKey('name')) {
      final name = (data['name'] ?? '').toString().trim();
      if (name.isEmpty) {
        throw const PatientStorageException('Patient name is required.');
      }
      if (name.length > 120) {
        throw const PatientStorageException(
          'Patient name must be 120 characters or fewer.',
        );
      }
    }

    if (isCreate || data.containsKey('age')) {
      final ageRaw = data['age'];
      final age = ageRaw is num ? ageRaw.toInt() : int.tryParse('$ageRaw');
      if (age == null || age < 1 || age > 120) {
        throw const PatientStorageException('Age must be between 1 and 120.');
      }
    }

    if (data.containsKey('riskScore') && data['riskScore'] != null) {
      final raw = data['riskScore'];
      final score = raw is num ? raw.toInt() : int.tryParse('$raw');
      if (score == null || score < 0 || score > 100) {
        throw const PatientStorageException(
          'Risk score must be between 0 and 100.',
        );
      }
    }

    if (data.containsKey('sessions') && data['sessions'] != null) {
      final raw = data['sessions'];
      if (raw is! FieldValue) {
        final count = raw is num ? raw.toInt() : int.tryParse('$raw');
        if (count == null || count < 0 || count > 500) {
          throw const PatientStorageException(
            'Completed sessions must be between 0 and 500.',
          );
        }
      }
    }

    if (data.containsKey('recommendedSessions') &&
        data['recommendedSessions'] != null) {
      final raw = data['recommendedSessions'];
      final count = raw is num ? raw.toInt() : int.tryParse('$raw');
      if (count == null || count < 0 || count > 100) {
        throw const PatientStorageException(
          'Recommended sessions must be between 0 and 100.',
        );
      }
    }

    if (data.containsKey('healingScore') && data['healingScore'] != null) {
      final raw = data['healingScore'];
      final score = raw is num ? raw.toInt() : int.tryParse('$raw');
      if (score == null || score < 0 || score > 100) {
        throw const PatientStorageException(
          'Healing score must be between 0 and 100.',
        );
      }
    }

    if (data.containsKey('pocketDepth')) {
      final depth = _extractNumber(data['pocketDepth']);
      if (depth != null && (depth < 0 || depth > 20)) {
        throw const PatientStorageException(
          'Pocket depth must be between 0 and 20 mm.',
        );
      }
    }

    if (data.containsKey('boneLoss')) {
      final loss = _extractNumber(data['boneLoss']);
      if (loss != null && (loss < 0 || loss > 100)) {
        throw const PatientStorageException(
          'Bone loss must be between 0% and 100%.',
        );
      }
    }

    final contact = (data['contact'] ?? '').toString().trim();
    final altContact = (data['altContact'] ?? '').toString().trim();
    if (contact.isNotEmpty &&
        contact != 'N/A' &&
        altContact.isNotEmpty &&
        altContact != 'N/A' &&
        contact == altContact) {
      throw const PatientStorageException(
        'Alternate contact number must differ from primary contact.',
      );
    }
  }

  static Map<String, dynamic> _docToMap(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});
    data['id'] = doc.id;
    return data;
  }

  static void _replaceCache(List<Map<String, dynamic>> list) {
    _cache
      ..clear()
      ..addAll(list);
    patientsNotifier.value = List.unmodifiable(_cache);
  }

  // ─────────────────────────────────────────
  // DOCTOR PROFILE (users/{uid})
  // ─────────────────────────────────────────

  static Future<void> ensureUserProfile({String? name, String? phone}) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) return;

    final docRef = _userDoc(user.uid);
    DocumentSnapshot<Map<String, dynamic>>? existing;
    try {
      existing = await docRef.get().timeout(const Duration(seconds: 6));
    } catch (_) {
      existing = null;
    }

    final resolvedName = (name ?? user.displayName ?? '').trim();
    final resolvedPhone = (phone ?? pendingPhone ?? '').trim();

    if (existing == null || !existing.exists) {
      final profile = <String, dynamic>{
        'uid': user.uid,
        'name': resolvedName.isNotEmpty
            ? resolvedName
            : (user.email?.split('@').first ?? 'Doctor'),
        'email': user.email ?? '',
        'role': 'doctor',
        if (resolvedPhone.isNotEmpty) 'phone': resolvedPhone,
        'notifications': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _commitWrite(docRef.set(profile, SetOptions(merge: true)));
    } else {
      final updates = <String, dynamic>{
        'email': user.email ?? existing.data()?['email'] ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (resolvedName.isNotEmpty &&
          (existing.data()?['name'] ?? '').toString().isEmpty) {
        updates['name'] = resolvedName;
      }
      if (resolvedPhone.isNotEmpty &&
          (existing.data()?['phone'] ?? '').toString().isEmpty) {
        updates['phone'] = resolvedPhone;
      }
      await _commitWrite(docRef.set(updates, SetOptions(merge: true)));
    }
    pendingPhone = null;
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    final user = _requireVerifiedUser();
    final snap = await _userDoc(user.uid).get();
    if (!snap.exists) return null;
    return snap.data();
  }

  static Future<void> updateUserProfile(Map<String, dynamic> data) async {
    final user = _requireVerifiedUser();
    final sanitized = Map<String, dynamic>.from(data)
      ..remove('uid')
      ..remove('createdAt')
      ..remove('password');
    sanitized['updatedAt'] = FieldValue.serverTimestamp();
    await _commitWrite(
      _userDoc(user.uid).set(sanitized, SetOptions(merge: true)),
    );
  }

  // ─────────────────────────────────────────
  // PATIENTS CRUD & REAL-TIME STREAM
  // ─────────────────────────────────────────

  static Stream<List<Map<String, dynamic>>> streamPatients() {
    _syncAuthCache();
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      return Stream.value(const []);
    }

    return _patientsCol(user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      final list = snapshot.docs.map(_docToMap).toList();
      _cachedUid = user.uid;
      _loadedFromFirestore = true;
      _replaceCache(list);
      return List.unmodifiable(list);
    });
  }

  static Future<List<Map<String, dynamic>>> getPatients({
    bool forceRefresh = false,
  }) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();

    if (!forceRefresh && _loadedFromFirestore) {
      return List.unmodifiable(_cache);
    }

    final snapshot = await _patientsCol(user.uid)
        .orderBy('createdAt', descending: true)
        .get();
    final list = snapshot.docs.map(_docToMap).toList();
    _cachedUid = user.uid;
    _loadedFromFirestore = true;
    _replaceCache(list);
    return List.unmodifiable(list);
  }

  static Map<String, dynamic>? findPatient(String idOrName) {
    _syncAuthCache();
    final key = idOrName.trim();
    if (key.isEmpty) return null;

    for (final p in _cache) {
      if (p['id'] == key) return p;
    }
    final lower = key.toLowerCase();
    for (final p in _cache) {
      if (p['name'].toString().trim().toLowerCase() == lower) {
        return p;
      }
    }
    return null;
  }

  static Future<String> _resolvePatientId(String idOrName) async {
    final user = _requireVerifiedUser();
    final cached = findPatient(idOrName);
    if (cached != null && cached['id'] != null) {
      return cached['id'].toString();
    }

    final directSnap = await _patientsCol(user.uid).doc(idOrName).get();
    if (directSnap.exists) {
      return directSnap.id;
    }

    final byName = await _patientsCol(user.uid)
        .where('name', isEqualTo: idOrName.trim())
        .limit(1)
        .get();
    if (byName.docs.isNotEmpty) {
      return byName.docs.first.id;
    }

    throw const PatientStorageException('Patient record not found.');
  }

  static Future<String> addPatient(Map<String, dynamic> patient) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();
    _validatePatientFields(patient, isCreate: true);

    final docRef = _patientsCol(user.uid).doc();
    final nowLocal = Timestamp.now();

    final baseData = <String, dynamic>{
      'id': docRef.id,
      'name': patient['name'].toString().trim(),
      'age': (patient['age'] as num).toInt(),
      'gender': patient['gender'] ?? 'Male',
      'contact': patient['contact'] ?? 'N/A',
      'altContact': patient['altContact'] ?? 'N/A',
      'systemicHealth': patient['systemicHealth'] ?? 'Good',
      'smokingStatus': patient['smokingStatus'] ?? 'Non-Smoker',
      'alcoholConsumption': patient['alcoholConsumption'] ?? 'None',
      'medicationHistory': patient['medicationHistory'] ?? 'None',
      'nutrition': patient['nutrition'] ?? 'Good',
      'oralHygiene': patient['oralHygiene'] ?? 'Good',
      'previousTreatment': patient['previousTreatment'] ?? 'None',
      'risk': patient['risk'] ?? 'Low',
      'riskScore': (patient['riskScore'] as num?)?.toInt() ?? 0,
      'lastVisit': patient['lastVisit'] ?? formattedToday(),
      'pocketDepth': patient['pocketDepth'] ?? 'Not assessed',
      'boneLoss': patient['boneLoss'] ?? 'Not assessed',
      'defectType': patient['defectType'] ?? 'Not assessed',
      'biotype': patient['biotype'] ?? 'Not assessed',
      'diseaseSeverity': patient['diseaseSeverity'],
      'healingScore': patient['healingScore'],
      'healingRate': patient['healingRate'],
      'recommendedSessions': patient['recommendedSessions'],
      'sessions': (patient['sessions'] as num?)?.toInt() ?? 0,
      'laserParameters': patient['laserParameters'],
      'explanationViewed': patient['explanationViewed'] ?? false,
    };

    final firestoreDoc = <String, dynamic>{
      ...baseData,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Update local cache immediately for instant UI responsiveness.
    final cachedDoc = <String, dynamic>{
      ...baseData,
      'createdAt': nowLocal,
      'updatedAt': nowLocal,
    };
    _replaceCache([cachedDoc, ..._cache]);

    await _commitWrite(docRef.set(firestoreDoc));
    return docRef.id;
  }

  static Future<void> updatePatient(
    String patientIdOrName,
    Map<String, dynamic> newData,
  ) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();
    _validatePatientFields(newData, isCreate: false);

    final patientId = await _resolvePatientId(patientIdOrName);

    final sanitized = Map<String, dynamic>.from(newData)
      ..remove('id')
      ..remove('createdAt')
      ..remove('password');
    sanitized['updatedAt'] = FieldValue.serverTimestamp();

    final index = _cache.indexWhere((p) => p['id'] == patientId);
    if (index != -1) {
      final updatedList = List<Map<String, dynamic>>.from(_cache);
      updatedList[index] = {
        ...updatedList[index],
        ...newData,
        'id': patientId,
        'updatedAt': Timestamp.now(),
      };
      _replaceCache(updatedList);
    }

    await _commitWrite(_patientsCol(user.uid).doc(patientId).update(sanitized));
  }

  static Future<void> deletePatient(String patientId) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();

    final sessionsSnap = await _sessionsCol(user.uid, patientId).get();
    final analysesSnap = await _analysesCol(user.uid, patientId).get();

    final batch = _firestore.batch();
    for (final doc in sessionsSnap.docs) {
      batch.delete(doc.reference);
    }
    for (final doc in analysesSnap.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_patientsCol(user.uid).doc(patientId));

    _replaceCache(_cache.where((p) => p['id'] != patientId).toList());
    await _commitWrite(batch.commit());
  }

  static Future<void> clearAllPatients() async {
    _syncAuthCache();
    final user = _requireVerifiedUser();
    final snapshot = await _patientsCol(user.uid).get();
    for (final doc in snapshot.docs) {
      await deletePatient(doc.id);
    }
    _replaceCache(const []);
  }

  // ─────────────────────────────────────────
  // SESSIONS & ANALYSES SUB-COLLECTIONS
  // ─────────────────────────────────────────

  static Future<String> addSession(
    String patientIdOrName,
    Map<String, dynamic> sessionData, {
    Map<String, dynamic>? patientUpdates,
  }) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();
    final patientId = await _resolvePatientId(patientIdOrName);

    if (patientUpdates != null) {
      _validatePatientFields(patientUpdates, isCreate: false);
    }

    final sessionRef = _sessionsCol(user.uid, patientId).doc();
    final today = formattedToday();

    final sessionDoc = <String, dynamic>{
      ...sessionData,
      'id': sessionRef.id,
      'patientId': patientId,
      'date': sessionData['date'] ?? today,
      'timestamp': FieldValue.serverTimestamp(),
    };

    final parentUpdates = <String, dynamic>{
      if (patientUpdates != null) ...patientUpdates,
      'sessions': FieldValue.increment(1),
      'lastVisit': today,
      'updatedAt': FieldValue.serverTimestamp(),
    }
      ..remove('id')
      ..remove('createdAt')
      ..remove('password');

    final index = _cache.indexWhere((p) => p['id'] == patientId);
    if (index != -1) {
      final currentSessions = (_cache[index]['sessions'] as num?)?.toInt() ?? 0;
      final updatedList = List<Map<String, dynamic>>.from(_cache);
      updatedList[index] = {
        ...updatedList[index],
        if (patientUpdates != null) ...patientUpdates,
        'sessions': currentSessions + 1,
        'lastVisit': today,
        'updatedAt': Timestamp.now(),
      };
      _replaceCache(updatedList);
    }

    final batch = _firestore.batch();
    batch.set(sessionRef, sessionDoc);
    batch.update(_patientsCol(user.uid).doc(patientId), parentUpdates);
    await _commitWrite(batch.commit());
    return sessionRef.id;
  }

  static Future<String> addAnalysis(
    String patientIdOrName,
    Map<String, dynamic> analysisData, {
    Map<String, dynamic>? patientUpdates,
  }) async {
    _syncAuthCache();
    final user = _requireVerifiedUser();
    final patientId = await _resolvePatientId(patientIdOrName);

    if (patientUpdates != null) {
      _validatePatientFields(patientUpdates, isCreate: false);
    }

    final analysisRef = _analysesCol(user.uid, patientId).doc();
    final analysisDoc = <String, dynamic>{
      ...analysisData,
      'id': analysisRef.id,
      'patientId': patientId,
      'timestamp': FieldValue.serverTimestamp(),
    };

    final parentUpdates = <String, dynamic>{
      if (patientUpdates != null) ...patientUpdates,
      'updatedAt': FieldValue.serverTimestamp(),
    }
      ..remove('id')
      ..remove('createdAt')
      ..remove('password');

    final index = _cache.indexWhere((p) => p['id'] == patientId);
    if (index != -1 && patientUpdates != null) {
      final updatedList = List<Map<String, dynamic>>.from(_cache);
      updatedList[index] = {
        ...updatedList[index],
        ...patientUpdates,
        'updatedAt': Timestamp.now(),
      };
      _replaceCache(updatedList);
    }

    final batch = _firestore.batch();
    batch.set(analysisRef, analysisDoc);
    if (parentUpdates.isNotEmpty) {
      batch.update(_patientsCol(user.uid).doc(patientId), parentUpdates);
    }
    await _commitWrite(batch.commit());
    return analysisRef.id;
  }

  static Future<List<Map<String, dynamic>>> getSessions(String patientId) async {
    final user = _requireVerifiedUser();
    final snap = await _sessionsCol(user.uid, patientId)
        .orderBy('timestamp', descending: true)
        .get();
    return snap.docs.map(_docToMap).toList();
  }

  static Future<List<Map<String, dynamic>>> getAnalyses(String patientId) async {
    final user = _requireVerifiedUser();
    final snap = await _analysesCol(user.uid, patientId)
        .orderBy('timestamp', descending: true)
        .get();
    return snap.docs.map(_docToMap).toList();
  }

  // ─────────────────────────────────────────
  // FIREBASE STORAGE IMAGE UPLOAD
  // ─────────────────────────────────────────

  static Future<String> uploadPatientImage(
    String patientIdOrName,
    Uint8List imageBytes,
  ) async {
    final user = _requireVerifiedUser();
    final patientId = await _resolvePatientId(patientIdOrName);

    final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage
        .ref()
        .child('users/${user.uid}/patients/$patientId/images/$fileName');

    final uploadTask = ref.putData(
      imageBytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    await uploadTask;
    final downloadUrl = await ref.getDownloadURL();

    await updatePatient(patientId, {
      'lastImageUrl': downloadUrl,
      'imageUrls': FieldValue.arrayUnion([downloadUrl]),
    });

    return downloadUrl;
  }
}
