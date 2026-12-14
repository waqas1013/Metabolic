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

    // 2. Sync Workouts (LWW by syncId)
    final allLocalItems = await db.getAllEntriesWithExercises(includeDeleted: true);
    
    final localWorkoutsBySyncId = <String, Map<String, dynamic>>{};
    for (final item in allLocalItems) {
      final entry = item['entry'] as WorkoutEntry;
      if (entry.syncId != null && entry.syncId!.isNotEmpty) {
        localWorkoutsBySyncId[entry.syncId!] = item;
      }
    }

    final workoutsSnapshot = await _firestore.collection('users').doc(user.uid).collection('workouts').get();
    final pushToCloud = <String, Map<String, dynamic>>{};

    for (final doc in workoutsSnapshot.docs) {
      final cloudData = doc.data();
      final docId = doc.id;
      final syncId = cloudData['syncId'] as String? ?? docId;
      
      final localItem = localWorkoutsBySyncId[syncId] ?? localWorkoutsBySyncId[docId];
      final cloudUpdatedAt = cloudData['updatedAt'] as int? ?? 0;
      final cloudIsDeleted = cloudData['isDeleted'] as bool? ?? false;

      if (localItem == null) {
        if (!cloudIsDeleted) {
          await _pullWorkoutToLocal(syncId, cloudData, db);
        }
      } else {
        final localEntry = localItem['entry'] as WorkoutEntry;
        final localUpdatedAt = localEntry.updatedAt ?? 0;
        
        if (cloudUpdatedAt > localUpdatedAt) {
          await _pullWorkoutToLocal(syncId, cloudData, db);
        } else if (localUpdatedAt > cloudUpdatedAt) {
          pushToCloud[_getWorkoutDocId(localEntry)] = localItem;
        } else {
          if (cloudIsDeleted && !localEntry.isDeleted) {
            await _pullWorkoutToLocal(syncId, cloudData, db);
          }
        }
        
        localWorkoutsBySyncId.remove(syncId);
        if (localEntry.syncId != null) {
          localWorkoutsBySyncId.remove(localEntry.syncId);
        }
      }
    }

    for (final entry in localWorkoutsBySyncId.entries) {
      final wEntry = entry.value['entry'] as WorkoutEntry;
      pushToCloud[_getWorkoutDocId(wEntry)] = entry.value;
    }

    for (final entry in pushToCloud.entries) {
      await _pushWorkoutToCloud(user.uid, entry.key, entry.value);
    }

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
      laps: data['laps'] as int?,
      poolLength: (data['poolLength'] as num?)?.toDouble(),
      elapsedTime: data['elapsedTime'] as int?,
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
          sets: map['sets'] as int?,
          reps: map['reps'] as int? ?? 0,
          duration: map['duration'] as int?,
          durationUnit: map['durationUnit'] as String?,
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
      'laps': entry.laps,
      'poolLength': entry.poolLength,
      'elapsedTime': entry.elapsedTime,
      'isDeleted': entry.isDeleted,
      'updatedAt': entry.updatedAt ?? DateTime.now().millisecondsSinceEpoch,
      'exercises': exercises.map((e) => {
        'name': e.name,
        'weight': e.weight,
        'unit': e.unit,
        'sets': e.sets,
        'reps': e.reps,
        'duration': e.duration,
        'durationUnit': e.durationUnit,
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
