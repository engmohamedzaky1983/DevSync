import 'package:firebase_auth/firebase_auth.dart';

/// Centralized input validation, URL sanitization, and auth error mapping
/// to protect user data, project data, and external integrations.
class SecurityValidator {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  // Strips ASCII control characters (keeping \n and \t only if allowNewlines is true).
  static String sanitizeText(
    String input, {
    int maxLength = 500,
    bool allowNewlines = false,
  }) {
    final cleaned = allowNewlines
        ? input.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
        : input.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    final trimmed = cleaned.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength).trim();
  }

  /// Sanitizes user-supplied fields before embedding in LLM prompts or search queries.
  static String sanitizePromptInput(String input, {int maxLength = 500}) {
    var cleaned = sanitizeText(input, maxLength: maxLength, allowNewlines: true);
    cleaned = cleaned.replaceAll('```', "'''");
    return cleaned;
  }

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    return trimmed.isNotEmpty &&
        trimmed.length <= 254 &&
        _emailRegex.hasMatch(trimmed);
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your email address';
    if (!isValidEmail(trimmed)) return 'Please enter a valid email address';
    return null;
  }

  static String? validatePassword(String? value, {bool isSignUp = false}) {
    final pwd = value ?? '';
    if (pwd.isEmpty) return 'Please enter your password';
    if (isSignUp) {
      if (pwd.length < 8) {
        return 'Password must be at least 8 characters';
      }
      if (!RegExp(r'[A-Za-z]').hasMatch(pwd) || !RegExp(r'[0-9]').hasMatch(pwd)) {
        return 'Password must include both letters and numbers';
      }
    } else if (pwd.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? validateName(String? value, {String label = 'Name'}) {
    final cleaned = sanitizeText(value ?? '', maxLength: 100);
    if (cleaned.length < 2) return '$label must be at least 2 characters';
    return null;
  }

  /// Validates and normalizes an external URL to HTTPS only.
  /// Rejects javascript:, data:, file:, intent:, and cleartext http:// schemes.
  static Uri? normalizeAndValidateExternalUrl(
    String? rawUrl, {
    Set<String>? allowedHosts,
  }) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.length > 500) return null;
    if (RegExp(r'\s').hasMatch(trimmed)) return null;

    String candidate = trimmed;
    if (!candidate.contains('://')) {
      // Disallow other dangerous schemes like javascript: or data:
      if (candidate.contains(':')) return null;
      candidate = 'https://$candidate';
    }

    final uri = Uri.tryParse(candidate);
    if (uri == null || !uri.hasScheme || uri.scheme.toLowerCase() != 'https') {
      return null;
    }

    final host = uri.host.toLowerCase();
    if (host.isEmpty || !host.contains('.')) return null;
    // Block localhost / loopback / private IP literals
    if (host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.')) {
      return null;
    }

    if (allowedHosts != null && allowedHosts.isNotEmpty) {
      final matches = allowedHosts.any(
        (allowed) => host == allowed || host.endsWith('.$allowed'),
      );
      if (!matches) return null;
    }

    return uri;
  }

  static bool isValidSafeHttpsUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty &&
        uri.host.contains('.');
  }

  static String? validateOptionalProfileUrl(
    String? value, {
    String fieldName = 'URL',
    Set<String>? allowedHosts,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.length > 300) return '$fieldName is too long';
    final uri = normalizeAndValidateExternalUrl(
      trimmed,
      allowedHosts: allowedHosts,
    );
    if (uri == null) {
      return 'Enter a valid HTTPS $fieldName';
    }
    return null;
  }

  static List<String> sanitizeSkillList(
    Iterable<String> skills, {
    int maxItems = 30,
    int maxItemLength = 50,
  }) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in skills) {
      final cleaned = sanitizeText(raw, maxLength: maxItemLength);
      if (cleaned.isNotEmpty && seen.add(cleaned.toLowerCase())) {
        result.add(cleaned);
        if (result.length >= maxItems) break;
      }
    }
    return result;
  }

  /// Maps FirebaseAuthException and generic auth errors to safe user-facing messages
  /// without exposing internal error details or enabling user enumeration on sign-in.
  static String mapAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled. Please contact support.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'weak-password':
          return 'Please choose a stronger password (at least 8 characters with letters and numbers).';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        default:
          return 'Authentication failed. Please try again.';
      }
    }
    return 'Authentication failed. Please try again.';
  }
}
