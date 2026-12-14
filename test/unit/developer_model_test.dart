import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/models/developer_model.dart';

void main() {
  group('DeveloperModel Unit Tests', () {
    const devMap = {
      'id': 'dev_123',
      'name': 'Rahul Mehta',
      'email': 'rahul@devsync.io',
      'role': 'Full Stack Developer',
      'developmentTrack': 'Full Stack',
      'experience': '4 yrs',
      'projectsWorkedOn': 12,
      'githubUrl': 'https://github.com/rahulmehta',
      'avatarUrl': 'https://avatars.githubusercontent.com/u/12345',
      'skills': ['Flutter', 'Node.js', 'TypeScript'],
      'matchScore': 92,
      'availability': 'Part-time',
      'isVerified': true,
      'country': 'Egypt',
    };

    test('fromMap parses JSON correctly into DeveloperModel', () {
      final model = DeveloperModel.fromMap(devMap);

      expect(model.id, 'dev_123');
      expect(model.name, 'Rahul Mehta');
      expect(model.email, 'rahul@devsync.io');
      expect(model.role, 'Full Stack Developer');
      expect(model.developmentTrack, 'Full Stack');
      expect(model.experience, '4 yrs');
      expect(model.projectsWorkedOn, 12);
      expect(model.githubUrl, 'https://github.com/rahulmehta');
      expect(model.avatarUrl, 'https://avatars.githubusercontent.com/u/12345');
      expect(model.skills, ['Flutter', 'Node.js', 'TypeScript']);
      expect(model.matchScore, 92);
      expect(model.availability, 'Part-time');
      expect(model.isVerified, isTrue);
      expect(model.country, 'Egypt');
    });

    test('toMap serializes DeveloperModel correctly', () {
      final model = DeveloperModel.fromMap(devMap);
      final json = model.toMap();

      expect(json['id'], 'dev_123');
      expect(json['name'], 'Rahul Mehta');
      expect(json['email'], 'rahul@devsync.io');
      expect(json['skills'], ['Flutter', 'Node.js', 'TypeScript']);
      expect(json['isVerified'], isTrue);
      expect(json['country'], 'Egypt');
    });

    test('fromMap uses defaults when optional fields are null', () {
      final model = DeveloperModel.fromMap({'id': 'dev_999'});

      expect(model.name, 'Unknown Developer');
      expect(model.role, 'Developer');
      expect(model.developmentTrack, 'Full Stack');
      expect(model.skills, isEmpty);
      expect(model.isVerified, isFalse);
    });

    test('Equatable props match for identical models', () {
      final dev1 = DeveloperModel.fromMap(devMap);
      final dev2 = DeveloperModel.fromMap(devMap);

      expect(dev1, equals(dev2));
    });
  });
}
