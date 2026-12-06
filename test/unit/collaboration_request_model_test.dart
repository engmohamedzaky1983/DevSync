import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/models/collaboration_request_model.dart';

void main() {
  group('CollaborationRequestModel Unit Tests', () {
    final now = DateTime.now();

    final reqMap = {
      'id': 'req_777',
      'senderId': 'sender_1',
      'senderName': 'Priya Sharma',
      'senderAvatarUrl': 'https://example.com/priya.png',
      'receiverId': 'receiver_2',
      'projectId': 'proj_101',
      'projectName': 'AI Code Review Assistant',
      'status': 'pending',
      'lastMessage': 'I would like to collaborate on this project!',
      'timestamp': now.toIso8601String(),
    };

    test('fromMap parses JSON correctly into CollaborationRequestModel', () {
      final model = CollaborationRequestModel.fromMap(reqMap);

      expect(model.id, 'req_777');
      expect(model.senderName, 'Priya Sharma');
      expect(model.receiverId, 'receiver_2');
      expect(model.projectName, 'AI Code Review Assistant');
      expect(model.status, 'pending');
      expect(model.lastMessage, 'I would like to collaborate on this project!');
    });

    test('toMap serializes CollaborationRequestModel correctly', () {
      final model = CollaborationRequestModel.fromMap(reqMap);
      final json = model.toMap();

      expect(json['id'], 'req_777');
      expect(json['senderName'], 'Priya Sharma');
      expect(json['status'], 'pending');
      expect(json['timestamp'], now.toIso8601String());
    });

    test('Default status is pending when omitted', () {
      final model = CollaborationRequestModel.fromMap({
        'id': 'req_888',
        'senderName': 'Alex',
      });

      expect(model.status, 'pending');
    });
  });
}
