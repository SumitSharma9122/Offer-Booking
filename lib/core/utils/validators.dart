class Validators {
  static final _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  static final _phoneRegex = RegExp(r'^[6-9]\d{9}$');
  static final _pincodeRegex = RegExp(r'^[1-9][0-9]{5}$');

  static String? email(String? v) {
    if (v == null || v.isEmpty) return 'Email required';
    if (!_emailRegex.hasMatch(v)) return 'Invalid email';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.isEmpty) return 'Phone required';
    if (!_phoneRegex.hasMatch(v)) return 'Invalid Indian mobile number';
    return null;
  }

  static String? required(String? v, [String field = 'This field']) {
    if (v == null || v.trim().isEmpty) return '$field required';
    return null;
  }

  static String? pincode(String? v) {
    if (v == null || v.isEmpty) return 'Pincode required';
    if (!_pincodeRegex.hasMatch(v)) return 'Invalid pincode';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.length < 6) return 'Minimum 6 characters';
    return null;
  }
}
