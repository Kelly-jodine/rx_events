/// Client-side password requirements shared by every password creation flow.
class PasswordPolicy {
  PasswordPolicy._();

  static const errorMessage =
      'Use at least 8 characters with one uppercase letter, one lowercase '
      'letter, and one special character. Numbers are optional.';

  static bool isValid(String password) {
    return password.runes.length >= 8 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9\s]').hasMatch(password);
  }
}
