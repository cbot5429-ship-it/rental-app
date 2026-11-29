library;

/// Shared form-field validators so every screen uses the same rules and
/// messages.
class FormValidators {
  FormValidators._();

  /// Returns null when [value] is non-empty after trimming.
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  /// Returns null when [value] parses as a number.
  static String? numeric(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (double.tryParse(value.trim()) == null) {
      return 'Please enter a valid number';
    }
    return null;
  }

  /// Returns null when [value] parses as an integer.
  static String? integer(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (int.tryParse(value.trim()) == null) {
      return 'Please enter a whole number';
    }
    return null;
  }

  /// Returns null when [value] is at least [min] characters long.
  static String? Function(String?) minLength(int min) {
    return (String? value) {
      if (value == null || value.trim().length < min) {
        return 'Must be at least $min characters';
      }
      return null;
    };
  }

  /// Returns null when [value] is at most [max] characters long.
  static String? Function(String?) maxLength(int max) {
    return (String? value) {
      if (value != null && value.trim().length > max) {
        return 'Must be at most $max characters';
      }
      return null;
    };
  }

  /// Returns null when [value] looks like an email address.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Returns null when [value] is a 6-digit Indian pincode.
  static String? pincode(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'Pincode must be 6 digits';
    }
    return null;
  }

  /// Returns null when the password is at least 6 characters and contains an
  /// uppercase letter and a number.
  static String? passwordStrong(String? value) {
    if (value == null || value.isEmpty) return null; // `required` handles this
    if (value.length < 6) return 'Password must be at least 6 characters';
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain an uppercase letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain a number';
    }
    return null;
  }

  /// Coarse 0-4 strength score used by the signup meter. Mirrors the required
  /// policy so the meter never reports "strong" for a rejected password.
  static int passwordScore(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 6) score++;
    if (value.length >= 10) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return score > 4 ? 4 : score;
  }

  /// Combines multiple validators; returns the first error.
  static String? combine(
    List<String? Function(String?)> validators,
    String? value,
  ) {
    for (final v in validators) {
      final result = v(value);
      if (result != null) return result;
    }
    return null;
  }
}
