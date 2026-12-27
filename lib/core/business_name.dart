/// Business and legal name checks, the same as the server's
/// `App\Rules\BusinessName`: a name, not an email, phone number or link.
library;

bool looksLikeBusinessName(String value) =>
    RegExp(r'\p{L}', unicode: true).hasMatch(value) &&
    !RegExp(
      r'\S+@\S+\.\S+|https?://|\bwww\.',
      caseSensitive: false,
    ).hasMatch(value);

/// What is wrong with the business name, or null when it is fine.
String? companyNameProblem(String value) {
  final name = value.trim();
  if (name.length < 2) return 'Enter your business or company name.';
  return looksLikeBusinessName(name)
      ? null
      : 'Enter the name of the business, not an email, phone number or link.';
}

/// What is wrong with the legal name, or null when it is fine.
String? legalNameProblem(String value) {
  final name = value.trim();
  if (name.length < 2) {
    return 'Enter the legal name, as on your GST certificate or PAN card.';
  }
  return looksLikeBusinessName(name)
      ? null
      : 'Enter the name of the business, not an email, phone number or link.';
}
