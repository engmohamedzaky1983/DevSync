import 'package:url_launcher/url_launcher.dart';
import '../utils/security_validator.dart';

class EmailService {
  static const String defaultCopyEmail = 'eng.mohamedzaky1983@gmail.com';

  /// Builds a properly percent-encoded `mailto:` URI (using %20 instead of +)
  /// addressed to [toEmail] with a CC copy to [ccEmail].
  static Uri? buildCollaborationMailtoUri({
    required String toEmail,
    String ccEmail = defaultCopyEmail,
    required String developerName,
    required String projectName,
    required String senderName,
    String? message,
  }) {
    final safeTo = toEmail.trim();
    if (!SecurityValidator.isValidEmail(safeTo)) return null;

    final safeCc = SecurityValidator.isValidEmail(ccEmail) ? ccEmail.trim() : '';
    final cleanDev = SecurityValidator.sanitizeText(
      developerName.isEmpty ? 'Developer' : developerName,
      maxLength: 100,
    );
    final cleanProject = SecurityValidator.sanitizeText(
      projectName.isEmpty ? 'Open-Source Collaboration' : projectName,
      maxLength: 120,
    );
    final cleanSender = SecurityValidator.sanitizeText(
      senderName.isEmpty ? 'DevSync Developer' : senderName,
      maxLength: 100,
    );
    final customMessage = SecurityValidator.sanitizeText(
      message ??
          'Hi $cleanDev,\n\nI found your profile on DevSync and would love to collaborate with you on "$cleanProject".\n\nBest regards,\n$cleanSender',
      maxLength: 1500,
      allowNewlines: true,
    );

    final subject = 'DevSync Collaboration Request: $cleanProject';

    final params = <String, String>{
      if (safeCc.isNotEmpty && safeCc.toLowerCase() != safeTo.toLowerCase()) 'cc': safeCc,
      'subject': subject,
      'body': customMessage,
    };

    final query = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');

    return Uri(
      scheme: 'mailto',
      path: safeTo,
      query: query,
    );
  }

  Future<bool> launchCollaborationEmail({
    required String toEmail,
    String ccEmail = defaultCopyEmail,
    required String developerName,
    required String projectName,
    required String senderName,
    String? message,
  }) async {
    final uri = buildCollaborationMailtoUri(
      toEmail: toEmail,
      ccEmail: ccEmail,
      developerName: developerName,
      projectName: projectName,
      senderName: senderName,
      message: message,
    );
    if (uri == null) return false;

    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
