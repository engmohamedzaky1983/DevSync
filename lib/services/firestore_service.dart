import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/developer_model.dart';
import '../models/project_model.dart';
import '../models/collaboration_request_model.dart';
import '../utils/security_validator.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _requireAuthenticatedUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw Exception('Authentication required to access app data.');
    }
    return uid;
  }

  // 1. Save or update developer profile with PII separation (users vs users_public)
  Future<void> saveDeveloperProfile(DeveloperModel developer) async {
    final uid = _requireAuthenticatedUid();
    if (developer.id != uid) {
      throw Exception('Unauthorized: cannot modify another user profile.');
    }

    // Preserve server/existing verification state instead of trusting client flag
    bool existingVerified = false;
    final existingPrivate = await _db.collection('users').doc(uid).get();
    if (existingPrivate.exists && existingPrivate.data() != null) {
      existingVerified = existingPrivate.data()!['isVerified'] == true;
    }

    final safeAvatarUrl = SecurityValidator.isValidSafeHttpsUrl(developer.avatarUrl)
        ? developer.avatarUrl!.trim()
        : null;

    final sanitized = DeveloperModel(
      id: uid,
      name: SecurityValidator.sanitizeText(
        developer.name.isEmpty ? 'Developer' : developer.name,
        maxLength: 100,
      ),
      email: SecurityValidator.isValidEmail(developer.email)
          ? developer.email.trim()
          : '',
      role: SecurityValidator.sanitizeText(developer.role, maxLength: 50),
      developmentTrack: SecurityValidator.sanitizeText(
        developer.developmentTrack,
        maxLength: 60,
      ),
      experience: SecurityValidator.sanitizeText(
        developer.experience,
        maxLength: 40,
      ),
      projectsWorkedOn: developer.projectsWorkedOn.clamp(0, 10000),
      githubUrl: SecurityValidator.sanitizeText(developer.githubUrl, maxLength: 300),
      portfolioUrl: developer.portfolioUrl == null
          ? null
          : SecurityValidator.sanitizeText(developer.portfolioUrl!, maxLength: 300),
      linkedinUrl: developer.linkedinUrl == null
          ? null
          : SecurityValidator.sanitizeText(developer.linkedinUrl!, maxLength: 300),
      avatarUrl: safeAvatarUrl,
      skills: SecurityValidator.sanitizeSkillList(developer.skills),
      availability: developer.availability == null
          ? null
          : SecurityValidator.sanitizeText(developer.availability!, maxLength: 50),
      fcmToken: developer.fcmToken,
      isVerified: existingVerified,
      country: developer.country == null
          ? null
          : SecurityValidator.sanitizeText(developer.country!, maxLength: 80),
    );

    final batch = _db.batch();
    batch.set(
      _db.collection('users').doc(uid),
      sanitized.toMap(),
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection('users_public').doc(uid),
      sanitized.toPublicMap(),
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  // 2. Fetch developer profile (owner reads private doc; others read non-PII public doc)
  Future<DeveloperModel?> getDeveloperProfile(String uid) async {
    final currentUid = _auth.currentUser?.uid;
    final collection = (currentUid != null && currentUid == uid)
        ? 'users'
        : 'users_public';
    final doc = await _db.collection(collection).doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return DeveloperModel.fromMap(doc.data()!, docId: doc.id);
    }
    return null;
  }

  // 3. Fetch real developers from public non-PII collection (never exposes email/FCM token)
  Future<List<DeveloperModel>> getDevelopers({
    String? excludeUid,
    String? developmentTrack,
  }) async {
    _requireAuthenticatedUid();
    Query query = _db.collection('users_public');

    if (developmentTrack != null &&
        developmentTrack.isNotEmpty &&
        developmentTrack != 'All') {
      query = query.where('developmentTrack', isEqualTo: developmentTrack);
    }

    final querySnapshot = await query.limit(50).get();
    final List<DeveloperModel> list = [];

    for (var doc in querySnapshot.docs) {
      if (doc.id == excludeUid) continue;
      final data = doc.data() as Map<String, dynamic>?;
      if (data != null) {
        list.add(DeveloperModel.fromMap(data, docId: doc.id));
      }
    }
    return list;
  }

  // 4. Create a new project & return its generated document ID
  Future<String> createProject(ProjectModel project) async {
    final uid = _requireAuthenticatedUid();
    if (project.ownerId != uid) {
      throw Exception('Unauthorized: project ownerId must match signed-in user.');
    }

    final docRef = _db.collection('projects').doc();
    final projectWithId = ProjectModel(
      id: docRef.id,
      ownerId: uid,
      projectName: SecurityValidator.sanitizeText(
        project.projectName,
        maxLength: 120,
      ),
      description: SecurityValidator.sanitizeText(
        project.description,
        maxLength: 2000,
        allowNewlines: true,
      ),
      developmentTrack: SecurityValidator.sanitizeText(
        project.developmentTrack,
        maxLength: 60,
      ),
      languagesAndTools: SecurityValidator.sanitizeSkillList(
        project.languagesAndTools,
      ),
      frameworksAndPlatforms: SecurityValidator.sanitizeSkillList(
        project.frameworksAndPlatforms,
      ),
      projectSize: SecurityValidator.sanitizeText(
        project.projectSize,
        maxLength: 30,
      ),
      dailyHours: SecurityValidator.sanitizeText(
        project.dailyHours,
        maxLength: 30,
      ),
      projectDuration: SecurityValidator.sanitizeText(
        project.projectDuration,
        maxLength: 30,
      ),
      requiredDevelopers: project.requiredDevelopers.clamp(1, 50),
      experienceLevel: SecurityValidator.sanitizeText(
        project.experienceLevel,
        maxLength: 40,
      ),
      availability: SecurityValidator.sanitizeText(
        project.availability,
        maxLength: 40,
      ),
      createdAt: project.createdAt,
    );
    await docRef.set(projectWithId.toMap());
    return docRef.id;
  }

  // 5. Send a collaboration request
  Future<void> sendCollaborationRequest(CollaborationRequestModel request) async {
    final uid = _requireAuthenticatedUid();
    if (request.senderId != uid) {
      throw Exception('Unauthorized: senderId must match signed-in user.');
    }
    if (request.receiverId.trim().isEmpty || request.receiverId == uid) {
      throw Exception('Invalid collaboration request recipient.');
    }

    final safeAvatar = SecurityValidator.isValidSafeHttpsUrl(request.senderAvatarUrl)
        ? request.senderAvatarUrl!.trim()
        : null;

    final docRef = _db.collection('requests').doc();
    final sanitizedRequest = CollaborationRequestModel(
      id: docRef.id,
      senderId: uid,
      senderName: SecurityValidator.sanitizeText(
        request.senderName.isEmpty ? 'Developer' : request.senderName,
        maxLength: 100,
      ),
      senderAvatarUrl: safeAvatar,
      receiverId: SecurityValidator.sanitizeText(request.receiverId, maxLength: 128),
      projectId: SecurityValidator.sanitizeText(request.projectId, maxLength: 128),
      projectName: SecurityValidator.sanitizeText(
        request.projectName.isEmpty ? 'Open-Source Collaboration' : request.projectName,
        maxLength: 120,
      ),
      status: 'pending',
      lastMessage: request.lastMessage == null
          ? null
          : SecurityValidator.sanitizeText(
              request.lastMessage!,
              maxLength: 500,
              allowNewlines: true,
            ),
      timestamp: request.timestamp,
    );

    await docRef.set(sanitizedRequest.toMap());
  }

  // 6. Stream incoming (received) requests for the current user
  Stream<List<CollaborationRequestModel>> streamIncomingRequests(String userId) {
    final uid = _requireAuthenticatedUid();
    if (uid != userId) {
      return const Stream.empty();
    }
    return _db
        .collection('requests')
        .where('receiverId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CollaborationRequestModel.fromMap(doc.data(), docId: doc.id))
            .toList());
  }

  // 7. Stream outgoing (sent) requests created by the current user
  Stream<List<CollaborationRequestModel>> streamSentRequests(String userId) {
    final uid = _requireAuthenticatedUid();
    if (uid != userId) {
      return const Stream.empty();
    }
    return _db
        .collection('requests')
        .where('senderId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CollaborationRequestModel.fromMap(doc.data(), docId: doc.id))
            .toList());
  }

  // 8. Update status of a collaboration request (strictly 'accepted' or 'declined')
  Future<void> updateRequestStatus(String requestId, String status) async {
    _requireAuthenticatedUid();
    if (status != 'accepted' && status != 'declined') {
      throw ArgumentError('Invalid request status: $status');
    }
    await _db.collection('requests').doc(requestId).update({
      'status': status,
    });
  }

  // 9. Cancel/Delete a sent or received request
  Future<void> deleteRequest(String requestId) async {
    _requireAuthenticatedUid();
    if (requestId.trim().isEmpty) return;
    await _db.collection('requests').doc(requestId).delete();
  }
}
