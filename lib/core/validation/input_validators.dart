abstract final class InputValidators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final email = value.trim();
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(email)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  static String? requiredText(String? value, {String field = 'Field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    if (value.length > 200) return '$field is too long';
    return null;
  }

  static String? shopifyUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final v = value.trim().toLowerCase();
    final pattern = RegExp(
      r'^(https?:\/\/)?[a-z0-9][a-z0-9\-]*\.myshopify\.com\/?$',
    );
    if (!pattern.hasMatch(v)) {
      return 'Enter a valid .myshopify.com URL';
    }
    return null;
  }

  static String normalizeShopifyUrl(String input) {
    var url = input.trim().toLowerCase();
    if (!url.startsWith('http')) url = 'https://$url';
    return url.replaceAll(RegExp(r'/$'), '');
  }

  static String sanitizeText(String input, {int maxLength = 10000}) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .trim()
        .substring(0, input.length.clamp(0, maxLength));
  }
}
