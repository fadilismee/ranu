import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class RegionScope {
  final String provCode;
  final String pemdaCode;
  final String provinceName;
  final String regionName;
  final double lat;
  final double lon;

  const RegionScope({
    required this.provCode,
    required this.pemdaCode,
    required this.provinceName,
    required this.regionName,
    this.lat = -6.9175,
    this.lon = 107.6191,
  });

  static const national = RegionScope(
    provCode: '--',
    pemdaCode: '--',
    provinceName: 'Nasional',
    regionName: 'Seluruh Indonesia (38 Prov)',
    lat: -2.5,
    lon: 118.0,
  );
}

class OpenSipilApi {
  /// Automatically resolves backend URL for Web/iOS/Desktop (`localhost:5173`)
  /// and Android Emulator (`10.0.2.2:5173`).
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5173';
    }
    return 'http://localhost:5173';
  }

  /// Signed Hardware App-Attest header (simulating Play Integrity / Apple App Attest token)
  static Map<String, String> get attestedHeaders => {
        'Content-Type': 'application/json',
        'X-OpenSipil-App-Attest': 'OS-ATTEST-FLUTTER-SECURE-ENCLAVE-V1',
        'X-OpenSipil-Device-Platform': kIsWeb ? 'flutter-preview' : defaultTargetPlatform.name,
      };

  static String formatIdr(num value) {
    final abs = value.abs().toDouble();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1e12) {
      return '${sign}Rp ${(abs / 1e12).toStringAsFixed(2).replaceAll('.', ',')} T';
    }
    if (abs >= 1e9) {
      return '${sign}Rp ${(abs / 1e9).toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    if (abs >= 1e6) {
      return '${sign}Rp ${(abs / 1e6).toStringAsFixed(1).replaceAll('.', ',')} Jt';
    }
    return '${sign}Rp ${abs.toStringAsFixed(0)}';
  }

  static Future<List<Map<String, dynamic>>> getProvinces() async {
    final res = await http.get(Uri.parse('$baseUrl/api/live/djpk-provinces?year=2026'));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<List<Map<String, dynamic>>> getPemda(String provCode) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/live/djpk-pemda?prov=$provCode&year=2026'),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<Map<String, dynamic>> getLiveApbd(
    RegionScope scope, {
    String year = '2026',
  }) async {
    final res = await http.get(
      Uri.parse(
        '$baseUrl/api/live/apbd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=$year',
      ),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<Map<String, dynamic>> getLiveTkdd(
    RegionScope scope, {
    String year = '2026',
  }) async {
    final res = await http.get(
      Uri.parse(
        '$baseUrl/api/live/tkdd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=$year',
      ),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<Map<String, dynamic>> getApbnMacro() async {
    final res = await http.get(Uri.parse('$baseUrl/api/live/apbn-macro'));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<Map<String, dynamic>> getLiveContext(RegionScope scope) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/live/context?lat=${scope.lat}&lon=${scope.lon}'),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<List<Map<String, dynamic>>> getReports(RegionScope scope) async {
    final res = await http.get(
      Uri.parse(
        '$baseUrl/api/reports?prov=${scope.provCode}&pemda=${scope.pemdaCode}',
      ),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<void> confirmReport(String reportId, int delta) async {
    await http.post(
      Uri.parse('$baseUrl/api/reports/${Uri.encodeComponent(reportId)}/confirm'),
      headers: attestedHeaders,
      body: jsonEncode({'delta': delta}),
    );
  }

  static Future<void> addComment(
    String reportId, {
    required String type,
    required String text,
  }) async {
    await http.post(
      Uri.parse('$baseUrl/api/reports/${Uri.encodeComponent(reportId)}/comments'),
      headers: attestedHeaders,
      body: jsonEncode({
        'author': 'Warga Terverifikasi App',
        'type': type,
        'text': text,
      }),
    );
  }

  static Future<({bool ok, String? error, String? id})> submitCivicReport({
    required String provCode,
    required String pemdaCode,
    required String provinceName,
    required String regionName,
    required String kecamatan,
    required String category,
    required String linkedApbdAccount,
    required String targetInstitution,
    required String title,
    required String chronology,
    required bool isAnonymous,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/reports'),
      headers: attestedHeaders,
      body: jsonEncode({
        'djpkProvCode': provCode,
        'djpkPemdaCode': pemdaCode,
        'provinceName': provinceName,
        'regionName': regionName,
        'kecamatan': kecamatan,
        'category': category,
        'linkedApbdAccount': linkedApbdAccount,
        'targetInstitution': targetInstitution,
        'title': title,
        'chronology': chronology,
        'isAnonymous': isAnonymous,
        'evidenceLabel': 'InApp_Camera_Signed_EXIF_Clean.jpg',
      }),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return (ok: true, error: null, id: json['id']?.toString());
    }
    return (ok: false, error: json['error']?.toString() ?? 'Gagal mengirim', id: null);
  }

  static Future<Map<String, dynamic>> getChildStats(String provCode) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/child-reports/stats?prov=$provCode'),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<String> submitChildReport({
    required String provCode,
    required String regionName,
    required String subType,
    required String reporterRole,
    required String locationArea,
    required String chronology,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/child-reports'),
      headers: attestedHeaders,
      body: jsonEncode({
        'djpkProvCode': provCode == '--' ? '10' : provCode,
        'regionName': regionName,
        'subType': subType,
        'reporterRole': reporterRole,
        'locationArea': locationArea,
        'chronology': chronology,
      }),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return json['referenceCode']?.toString() ?? 'PA-SAFE-2026';
  }

  static Future<String> submitWhistleblower({
    required String regionName,
    required String title,
    required String secretDetail,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/whistleblower'),
      headers: attestedHeaders,
      body: jsonEncode({
        'regionName': regionName,
        'title': title,
        'secretDetail': secretDetail,
      }),
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return json['code']?.toString() ?? '';
  }

  static Future<Map<String, dynamic>?> lookupWhistleblower(String code) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/whistleblower/${Uri.encodeComponent(code.trim())}'),
    );
    if (res.statusCode != 200) return null;
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<void> replyWhistleblower(String code, String text) async {
    await http.post(
      Uri.parse('$baseUrl/api/whistleblower/${Uri.encodeComponent(code.trim())}/reply'),
      headers: attestedHeaders,
      body: jsonEncode({'text': text}),
    );
  }

  static Future<List<Map<String, dynamic>>> getAiLogs() async {
    final res = await http.get(Uri.parse('$baseUrl/api/ai-logs'));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }
}
