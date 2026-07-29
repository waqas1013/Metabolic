import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/models/weight_entry.dart';

class FirebaseHelper {
  static final FirebaseHelper _instance = FirebaseHelper._internal();
  factory FirebaseHelper() => _instance;
  FirebaseHelper._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  String? get userEmail => _auth.currentUser?.email;

  /// Create a new account with email & password, then sync local data to cloud.
  Future<User?> signUp(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await performSync();
    return credential.user;
  }

  /// Sign in to an existing account, then pull cloud data to local.
  Future<User?> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await performSync();
    return credential.user;
  }

  /// Master synchronization method using Last-Write-Wins (LWW).
  Future<void> performSync() async {
    final user = currentUser;
    if (user == null) return;

    final db = DatabaseHelper();

    // 1. Sync Library (Bi-directional union)
    final librarySnapshot = await _firestore.collection('users').doc(user.uid).collection('library').get();
    for (final doc in librarySnapshot.docs) {
      await db.addExerciseToLibraryFromSync(doc.id);
    }
    final localLibrary = await db.getExerciseLibrary();
    for (final name in localLibrary) {
      await _firestore.collection('users').doc(user.uid).collection('library').doc(name).set({'syncedAt': FieldValue.serverTimestamp()});
    }

    // 2. Sync Workouts (LWW)
    await db.deduplicateEntries();

    final allLocalItems = await db.getAllEntriesWithExercises(includeDeleted: true);
    
    final localWorkoutsBySyncId = <String, Map<String, dynamic>>{};
    final localWorkoutsByLegacy = <String, Map<String, dynamic>>{};
    final processedLocalIds = <int>{};
    
    for (final item in allLocalItems) {
      final entry = item['entry'] as WorkoutEntry;
      if (entry.syncId != null && entry.syncId!.isNotEmpty) {
        localWorkoutsBySyncId[entry.syncId!] = item;
      }
      
      final legacy1 = '${entry.date.toIso8601String()}_${entry.id}';
      final legacy2 = entry.date.toIso8601String();
      localWorkoutsByLegacy[legacy1] = item;
      localWorkoutsByLegacy[legacy2] = item;
    }

    final workoutsSnapshot = await _firestore.collection('users').doc(user.uid).collection('workouts').get();
    
    // Sort cloud docs so UUID syncId docs are processed BEFORE legacy date docs
    final sortedDocs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(workoutsSnapshot.docs);
    sortedDocs.sort((a, b) {
      final aHasUuid = a.data()['syncId'] != null && (a.data()['syncId'] as String).contains('-');
      final bHasUuid = b.data()['syncId'] != null && (b.data()['syncId'] as String).contains('-');
      if (aHasUuid && !bHasUuid) return -1;
      if (!aHasUuid && bHasUuid) return 1;
      return 0;
    });

    final pushToCloud = <String, Map<String, dynamic>>{};

    for (final doc in sortedDocs) {
      final cloudData = doc.data();
      final docId = doc.id;
      final syncId = cloudData['syncId'] as String?;
      
      Map<String, dynamic>? localItem;
      if (syncId != null && localWorkoutsBySyncId.containsKey(syncId)) {
        localItem = localWorkoutsBySyncId[syncId];
      } else if (localWorkoutsBySyncId.containsKey(docId)) {
        localItem = localWorkoutsBySyncId[docId];
      } else if (localWorkoutsByLegacy.containsKey(docId)) {
        final cand = localWorkoutsByLegacy[docId];
        final candEntry = cand?['entry'] as WorkoutEntry?;
        if (candEntry != null && candEntry.id != null && !processedLocalIds.contains(candEntry.id)) {
          localItem = cand;
        }
      }
      
      final cloudUpdatedAt = cloudData['updatedAt'] as int? ?? 0;
      final cloudIsDeleted = cloudData['isDeleted'] as bool? ?? false;

      if (localItem == null) {
        final dateStr = cloudData['date'] as String? ?? docId.split('_')[0];
        final typeStr = cloudData['type'] as String? ?? 'Gym';
        final existsMatchingLocal = allLocalItems.any((item) {
          final e = item['entry'] as WorkoutEntry;
          return e.date.toIso8601String() == dateStr && e.type == typeStr && !e.isDeleted;
        });

        if (!existsMatchingLocal && !cloudIsDeleted) {
          // Exists in cloud, not local -> Pull to local
          await _pullWorkoutToLocal(docId, cloudData, db);
        }
      } else {
        // Exists in both, compare
        final localEntry = localItem['entry'] as WorkoutEntry;
        if (localEntry.id != null) processedLocalIds.add(localEntry.id!);

        final localUpdatedAt = localEntry.updatedAt ?? 0;
        
        if (cloudUpdatedAt > localUpdatedAt) {
          // Cloud is newer -> Pull
          await _pullWorkoutToLocal(docId, cloudData, db);
        } else if (localUpdatedAt > cloudUpdatedAt) {
          // Local is newer -> Push
          pushToCloud[docId] = localItem;
        } else {
          // Equal or both 0. If cloud is deleted and local isn't, pull.
          if (cloudIsDeleted && !localEntry.isDeleted) {
            await _pullWorkoutToLocal(docId, cloudData, db);
          }
        }
        
        // Remove from tracking so we know what's left
        if (localEntry.syncId != null) {
          localWorkoutsBySyncId.remove(localEntry.syncId);
        }
      }
    }

    // Everything remaining in localWorkoutsBySyncId is NOT in the cloud -> Push
    for (final entry in localWorkoutsBySyncId.entries) {
      final wEntry = entry.value['entry'] as WorkoutEntry;
      pushToCloud[_getWorkoutDocId(wEntry)] = entry.value;
    }

    // Execute all pushes
    for (final entry in pushToCloud.entries) {
      await _pushWorkoutToCloud(user.uid, entry.key, entry.value);
    }

    await db.deduplicateEntries();

    // 3. Sync Body Weights (Bi-directional union based on date as ID)
    final weightsSnapshot = await _firestore.collection('users').doc(user.uid).collection('weights').get();
    for (final doc in weightsSnapshot.docs) {
      final data = doc.data();
      final date = DateTime.parse(doc.id);
      final entry = WeightEntry(date: date, weight: (data['weight'] as num).toDouble(), note: data['note'] as String?);
      await db.insertWeightFromSync(entry);
    }
    
    final allWeights = await db.getAllWeights();
    for (final w in allWeights) {
      final dateStr = '${w.date.year}-${w.date.month.toString().padLeft(2, '0')}-${w.date.day.toString().padLeft(2, '0')}';
      await _firestore.collection('users').doc(user.uid).collection('weights').doc(dateStr).set({
        'weight': w.weight,
        'note': w.note,
        'syncedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _pullWorkoutToLocal(String docId, Map<String, dynamic> data, DatabaseHelper db) async {
    DateTime date;
    if (data['date'] != null) {
      date = DateTime.parse(data['date'] as String);
    } else {
      final parts = docId.split('_');
      date = DateTime.parse(parts[0]);
    }

    final entry = WorkoutEntry(
      id: data['id'] as int?,
      syncId: data['syncId'] as String? ?? docId,
      date: date,
      energy: data['energy'] as int? ?? 5,
      enjoyment: data['enjoyment'] as int? ?? 5,
      backComfort: data['backComfort'] as int? ?? 0,
      difficulty: data['difficulty'] as int? ?? 5,
      improvement: data['improvement'] as String? ?? 'No notes',
      type: data['type'] as String? ?? 'Gym',
      distance: (data['distance'] as num?)?.toDouble(),
      duration: data['duration'] as int?,
      activeKcal: data['activeKcal'] as int?,
      totalKcal: data['totalKcal'] as int?,
      elevationGain: (data['elevationGain'] as num?)?.toDouble(),
      avgPace: data['avgPace'] as String?,
      avgHeartRate: data['avgHeartRate'] as int?,
      effort: data['effort'] as String?,
      isDeleted: data['isDeleted'] as bool? ?? false,
      updatedAt: data['updatedAt'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );

    final List<ExerciseLog> exercises = [];
    if (data['exercises'] != null) {
      final list = data['exercises'] as List<dynamic>;
      for (final item in list) {
        final map = Map<String, dynamic>.from(item as Map);
        exercises.add(ExerciseLog(
          name: map['name'] as String,
          weight: (map['weight'] as num).toDouble(),
          unit: map['unit'] as String,
          reps: map['reps'] as int? ?? 0,
        ));
      }
    }

    final exists = await db.hasExactWorkoutEntry(entry);
    if (!exists) {
      await db.insertEntryFromSync(entry, exercises);
    } else {
      await db.updateEntryFromSyncBySyncId(entry, exercises);
    }
  }

  Future<void> _pushWorkoutToCloud(String uid, String docId, Map<String, dynamic> item) async {
    final entry = item['entry'] as WorkoutEntry;
    final exercises = item['exercises'] as List<ExerciseLog>;
    
    await _firestore.collection('users').doc(uid).collection('workouts').doc(docId).set({
      'id': entry.id,
      'syncId': entry.syncId,
      'date': entry.date.toIso8601String(),
      'energy': entry.energy,
      'enjoyment': entry.enjoyment,
      'backComfort': entry.backComfort,
      'difficulty': entry.difficulty,
      'improvement': entry.improvement,
      'type': entry.type,
      'distance': entry.distance,
      'duration': entry.duration,
      'activeKcal': entry.activeKcal,
      'totalKcal': entry.totalKcal,
      'elevationGain': entry.elevationGain,
      'avgPace': entry.avgPace,
      'avgHeartRate': entry.avgHeartRate,
      'effort': entry.effort,
      'isDeleted': entry.isDeleted,
      'updatedAt': entry.updatedAt ?? DateTime.now().millisecondsSinceEpoch,
      'exercises': exercises.map((e) => {
        'name': e.name,
        'weight': e.weight,
        'unit': e.unit,
        'reps': e.reps,
      }).toList(),
      'syncedAt': FieldValue.serverTimestamp(),
    });
  }

  String _getWorkoutDocId(WorkoutEntry entry) {
    if (entry.syncId != null && entry.syncId!.isNotEmpty) {
      return entry.syncId!;
    }
    if (entry.id != null) {
      return '${entry.date.toIso8601String()}_${entry.id}';
    }
    return entry.date.toIso8601String();
  }

  /// Sync a single workout directly
  Future<void> syncSingleWorkout(WorkoutEntry entry, List<ExerciseLog> exercises) async {
    final user = currentUser;
    if (user == null) return;
    final docId = _getWorkoutDocId(entry);
    await _pushWorkoutToCloud(user.uid, docId, {'entry': entry, 'exercises': exercises});
  }

  /// Sync single library item
  Future<void> syncSingleLibraryItem(String name) async {
    final user = currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('library')
        .doc(name)
        .set({'syncedAt': FieldValue.serverTimestamp()});
  }

  /// Delete workout from Cloud
  Future<void> deleteWorkoutFromCloud(WorkoutEntry entry) async {
    final user = currentUser;
    if (user == null) return;

    final docId = _getWorkoutDocId(entry);
    final now = DateTime.now().millisecondsSinceEpoch;
    
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workouts')
        .doc(docId)
        .set({'isDeleted': true, 'updatedAt': now}, SetOptions(merge: true));

    final legacyDateStr = entry.date.toIso8601String();
    if (docId != legacyDateStr) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('workouts')
          .doc(legacyDateStr)
          .set({'isDeleted': true, 'updatedAt': now}, SetOptions(merge: true))
          .catchError((_) {});
    }
  }

  /// Sync a single body weight entry to cloud
  Future<void> syncSingleWeight(WeightEntry entry) async {
    final user = currentUser;
    if (user == null) return;

    final dateStr = '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}-${entry.date.day.toString().padLeft(2, '0')}';
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('weights')
        .doc(dateStr)
        .set({
      'weight': entry.weight,
      'note': entry.note,
      'syncedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> logout() async {
    await _auth.signOut();
    await DatabaseHelper().clearAllData();
  }
}
