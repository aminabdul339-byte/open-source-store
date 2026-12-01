/// Same pattern as the website's change-email form.
final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

bool isValidEmail(String email) => _emailPattern.hasMatch(email);

/// Seconds before another verification code can be requested.
const resendCodeSeconds = 60;

/// First letter of the name (else the email), upper-cased; the website's
/// `AccountAvatar` without a picture.
String accountInitial(String name, String email) {
  final source = name.trim().isNotEmpty ? name.trim() : email.trim();
  if (source.isEmpty) return '';
  return String.fromCharCode(source.runes.first).toUpperCase();
}

/// The website's "User ID": the member code, else the internal id.
String accountUserId(String memberCode, String id) =>
    memberCode.isNotEmpty ? memberCode : id;

/// Accounts without a password (Google only) have no Change Password, and
/// verify an email change by code. Unknown (`null`) counts as having one.
bool hasPassword(bool? value) => value != false;
