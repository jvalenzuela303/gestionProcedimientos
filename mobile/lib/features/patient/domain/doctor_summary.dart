/// Lightweight summary of a doctor used for dropdown selection
/// during patient registration.
class DoctorSummary {
  final String id;
  final String email;

  const DoctorSummary({required this.id, required this.email});

  /// Human-readable display name derived from the email username.
  ///
  /// "dr.garcia@bariatricscl.com" → "Dr. Garcia"
  /// "dr.maria.lopez@clinic.cl"   → "Dr. Maria Lopez"
  String get displayName {
    final username = email.split('@').first;
    return username
        .split('.')
        .map((word) => word.isEmpty
            ? ''
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoctorSummary &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
