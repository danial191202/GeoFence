/// A guard, as returned by the backend (SECURITY_GUARD row + account info).
///
/// This is the same class the guard card already used; it now lives here and
/// carries a few extra fields for the profile. geofence_service.dart re-exports
/// it, so existing imports keep working.
class SecurityGuard {
  final int guardId;
  final String guardNumber; // GUARD_NUMBER  e.g. 4123
  final String fullName; // FULL_NAME     e.g. Malik
  final String shiftTime; // SHIFT_TIME    e.g. 07:00 - 15:00
  final String dutyStatus; // DUTY_STATUS   ON_DUTY / OFF_DUTY / REST
  final String? email;
  final String? phoneNumber;
  final String? nickname;
  final String role; // GUARD or ADMIN

  const SecurityGuard({
    required this.guardId,
    required this.guardNumber,
    required this.fullName,
    required this.shiftTime,
    required this.dutyStatus,
    this.email,
    this.phoneNumber,
    this.nickname,
    this.role = 'GUARD',
  });

  /// Name to greet the guard with: nickname if set, otherwise full name.
  String get displayName =>
      (nickname != null && nickname!.trim().isNotEmpty) ? nickname! : fullName;

  factory SecurityGuard.fromJson(Map<String, dynamic> json) {
    return SecurityGuard(
      guardId: (json['guardId'] as num?)?.toInt() ?? 0,
      guardNumber: json['guardNumber']?.toString() ?? '-',
      fullName: json['fullName']?.toString() ?? '-',
      shiftTime: json['shiftTime']?.toString() ?? '-',
      dutyStatus: json['dutyStatus']?.toString() ?? 'OFF_DUTY',
      email: json['email']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      nickname: json['nickname']?.toString(),
      role: json['role']?.toString() ?? 'GUARD',
    );
  }
}
