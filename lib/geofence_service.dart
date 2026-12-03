import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config/api_config.dart';
import 'models/guard_model.dart';
import 'services/auth_service.dart';

// SecurityGuard moved to models/guard_model.dart; re-exported so existing
// imports of geofence_service.dart keep working.
export 'models/guard_model.dart';

class Geofence {
  final int geofenceId;
  final String zoneName;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String? status;

  const Geofence({
    required this.geofenceId,
    required this.zoneName,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.status,
  });

  /// Alias for compatibility with existing UI references
  String get locationName => zoneName;

  factory Geofence.fromJson(Map<String, dynamic> json) {
    return Geofence(
      geofenceId: (json['geofenceId'] as num?)?.toInt() ?? 0,
      zoneName:
          (json['zoneName'] ?? json['locationName'] ?? 'Checkpoint') as String,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String?,
    );
  }
}

class ActiveSchedule {
  final int? scheduleId;
  final int? guardId;
  final int? geofenceId;
  final String? patrolDate;
  final int? roundNumber;
  final String? scheduleStatus;
  final String? scheduleStart;
  final String? scheduleEnd;
  final String? fullName;
  final String? guardNumber;
  final String? dutyStatus;
  final String? zoneName;
  final double? latitude;
  final double? longitude;
  final double? radiusMeters;

  const ActiveSchedule({
    this.scheduleId,
    this.guardId,
    this.geofenceId,
    this.patrolDate,
    this.roundNumber,
    this.scheduleStatus,
    this.scheduleStart,
    this.scheduleEnd,
    this.fullName,
    this.guardNumber,
    this.dutyStatus,
    this.zoneName,
    this.latitude,
    this.longitude,
    this.radiusMeters,
  });

  factory ActiveSchedule.fromJson(Map<String, dynamic> json) {
    return ActiveSchedule(
      scheduleId: (json['scheduleId'] as num?)?.toInt(),
      guardId: (json['guardId'] as num?)?.toInt(),
      geofenceId: (json['geofenceId'] as num?)?.toInt(),
      patrolDate: json['patrolDate']?.toString(),
      roundNumber: (json['roundNumber'] as num?)?.toInt(),
      scheduleStatus: json['scheduleStatus']?.toString(),
      scheduleStart: json['scheduleStart']?.toString(),
      scheduleEnd: json['scheduleEnd']?.toString(),
      fullName: json['fullName']?.toString(),
      guardNumber: json['guardNumber']?.toString(),
      dutyStatus: json['dutyStatus']?.toString(),
      zoneName: json['zoneName']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      radiusMeters: (json['radiusMeters'] as num?)?.toDouble(),
    );
  }
}

class GuardPatrol {
  final String status;
  final String? start;
  final String? end;
  final ActiveSchedule? nextStop;

  GuardPatrol.fromJson(Map<String, dynamic> json)
    : status = json['displayStatus'] as String,
      start = json['sessionStart'] as String?,
      end = json['sessionEnd'] as String?,
      nextStop = json['nextStop'] == null
          ? null
          : ActiveSchedule.fromJson(json['nextStop'] as Map<String, dynamic>);
}

class GeofenceService {
  // ── URL Configuration ───────────────────────────────────────────────────────
  // The address now lives in config/api_config.dart (emulator vs real phone).

  /// Active Base API URL
  static String get baseUrl => ApiConfig.baseUrl;

  /// Headers for authenticated calls (Bearer token from the current login).
  Map<String, String> get _authHeaders => AuthService.instance.authHeaders;

  /// If the server says the token is no longer valid, return to the login screen.
  void _checkUnauthorized(http.Response response) {
    if (response.statusCode == 401) {
      AuthService.instance.handleUnauthorized();
    }
  }

  /// Checkpoint Geofences Endpoint
  static String get apiUrl => '$baseUrl/api/geofences';

  /// Fetch all active geofence checkpoints from GET /api/geofences
  Future<List<Geofence>> fetchGeofences() async {
    try {
      final response = await http
          .get(Uri.parse(apiUrl), headers: _authHeaders)
          .timeout(const Duration(seconds: 15));
      _checkUnauthorized(response);

      if (response.statusCode == 200) {
        final dynamic decodedData = jsonDecode(response.body);

        if (decodedData is! List) {
          throw Exception('Invalid API response format: expected a List.');
        }

        return decodedData.map((item) {
          return Geofence.fromJson(item as Map<String, dynamic>);
        }).toList();
      }

      throw Exception('API request failed. Status: ${response.statusCode}');
    } catch (error) {
      throw Exception('Unable to retrieve geofences: $error');
    }
  }

  /// Fetch guard profile from GET /api/guards/{id}  (SECURITY_GUARD table)
  Future<SecurityGuard?> fetchGuard(int guardId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/guards/$guardId'), headers: _authHeaders)
          .timeout(const Duration(seconds: 15));
      _checkUnauthorized(response);
      if (response.statusCode == 200) {
        return SecurityGuard.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<GuardPatrol?> fetchCurrentPatrol(int guardId) async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/schedules/current?guardId=$guardId'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 15));
    _checkUnauthorized(response);
    if (response.statusCode == 204) return null;
    if (response.statusCode != 200) {
      throw Exception('Unable to load patrol status (${response.statusCode}).');
    }
    return GuardPatrol.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Fetch a legacy schedule with no associated patrol session.
  Future<ActiveSchedule?> fetchActiveSchedule({int guardId = 1}) async {
    try {
      final url = Uri.parse('$baseUrl/api/schedules/active?guardId=$guardId');
      final response = await http
          .get(url, headers: _authHeaders)
          .timeout(const Duration(seconds: 15));
      _checkUnauthorized(response);

      if (response.statusCode == 200) {
        final dynamic decodedData = jsonDecode(response.body);
        if (decodedData is List) {
          for (final row in decodedData.whereType<Map<String, dynamic>>()) {
            if (row['sessionId'] == null) return ActiveSchedule.fromJson(row);
          }
        }
      }
      return null;
    } catch (error) {
      // Return null so the UI can gracefully use clean fallback values
      return null;
    }
  }

  /// Save check-in record to Oracle via POST /api/checkins
  Future<Map<String, dynamic>> saveCheckin({
    required int guardId,
    required int geofenceId,
    int? scheduleId,
    required double userLatitude,
    required double userLongitude,
    double? distanceMeters,
    String verificationStatus = 'VERIFIED',
  }) async {
    try {
      final url = Uri.parse('$baseUrl/api/checkins');
      final Map<String, dynamic> payload = {
        'guardId': guardId,
        'geofenceId': geofenceId,
        'userLatitude': userLatitude,
        'userLongitude': userLongitude,
        'verificationStatus': verificationStatus,
      };
      if (scheduleId != null) {
        payload['scheduleId'] = scheduleId;
      }
      if (distanceMeters != null) {
        payload['distanceMeters'] = distanceMeters;
      }

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json', ..._authHeaders},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
      _checkUnauthorized(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (response.body.isNotEmpty) {
          return jsonDecode(response.body) as Map<String, dynamic>;
        }
        return {'status': 'success'};
      }

      throw Exception(
        'Server returned ${response.statusCode}: ${response.body}',
      );
    } catch (error) {
      throw Exception('Failed to save check-in to Oracle: $error');
    }
  }
}
