import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/services/ai_search_service.dart';
import 'package:dev_sync/services/email_service.dart';

void main() {
  group('EmailService & GitHub Username Unit Tests', () {
    test('extractGithubUsername extracts username from valid GitHub URLs', () {
      expect(
        AiSearchService.extractGithubUsername('https://github.com/octocat'),
        'octocat',
      );
      expect(
        AiSearchService.extractGithubUsername('github.com/engmohamedzaky1983/DevSync'),
        'engmohamedzaky1983',
      );
      expect(
        AiSearchService.extractGithubUsername('https://gitlab.com/octocat'),
        isNull,
      );
    });

    test('buildCollaborationMailtoUri constructs valid mailto with CC copy and %20 encoding', () {
      final uri = EmailService.buildCollaborationMailtoUri(
        toEmail: 'dev@example.com',
        developerName: 'Jane Doe',
        projectName: 'DevSync AI',
        senderName: 'Mohamed Zaky',
      );

      expect(uri, isNotNull);
      expect(uri!.scheme, 'mailto');
      expect(uri.path, 'dev@example.com');
      expect(uri.query, contains('cc=eng.mohamedzaky1983%40gmail.com'));
      expect(uri.query, contains('subject=DevSync%20Collaboration%20Request%3A%20DevSync%20AI'));
      expect(uri.query.contains('+'), isFalse);
    });

    test('buildCollaborationMailtoUri rejects invalid recipient email', () {
      final uri = EmailService.buildCollaborationMailtoUri(
        toEmail: 'invalid-email',
        developerName: 'Jane Doe',
        projectName: 'DevSync AI',
        senderName: 'Mohamed Zaky',
      );

      expect(uri, isNull);
    });
  });
}
