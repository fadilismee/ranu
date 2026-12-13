import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OpenSipilApi {
  static const String productionBaseUrl = 'https://ruang-tumbuh-api.go.altare.global';
  static String? _customBaseUrl;
  static String? _authToken;
  static Map<String, dynamic>? currentUser;
  static Uint8List? customAvatarBytes;
  static Map<String, dynamic> systemConfig = {
    'maintenanceMode': false,
    'maintenanceMessage': 'Ranu sedang pemeliharaan sistem terjadwal.',
    'xpMultiplier': 1,
    'dailyCoinBonus': 20,
    'announcementEnabled': false,
    'announcementBadge': 'INFO',
    'announcementTitle': '',
    'announcementBody': '',
    'features': <String, dynamic>{},
  };
  static List<Map<String, dynamic>> campusPrograms = [];
  static List<Map<String, dynamic>> campusDonations = [];
  static List<Map<String, dynamic>> appMaterials = [];
  static List<Map<String, dynamic>> appQuestions = [];
  static List<Map<String, dynamic>> appBemLocations = [];
  static List<Map<String, dynamic>> appAds = [];

  static String get portalBaseUrl {
    if (!kIsWeb) return productionBaseUrl;
    return 'http://localhost:5175';
  }

  static bool isFeatureEnabled(String key) {
    final features = systemConfig['features'];
    if (features is Map && features.containsKey(key)) {
      return features[key] != false;
    }
    return true;
  }

  static String? get authToken => _authToken;
  static bool get isLoggedIn => _authToken != null && _authToken!.isNotEmpty;

  static Future<void> initSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString('rt_auth_token');
      _customBaseUrl = prefs.getString('rt_custom_base_url');
      final userRaw = prefs.getString('rt_current_user');
      if (userRaw != null && userRaw.isNotEmpty) {
        currentUser = Map<String, dynamic>.from(jsonDecode(userRaw) as Map);
      }
      final ppRaw = prefs.getString('rt_custom_pp');
      if (ppRaw != null && ppRaw.isNotEmpty) {
        customAvatarBytes = base64Decode(ppRaw);
      }
      if (_authToken != null && _authToken!.isNotEmpty) {
        try {
          final response = await http.get(
            Uri.parse('$baseUrl/api/auth/me'),
            headers: authHeaders,
          ).timeout(const Duration(seconds: 4));
          if (response.statusCode == 401) {
            clearSession();
          } else if (response.statusCode == 200) {
            final data = jsonDecode(response.body) as Map<String, dynamic>;
            if (data['user'] is Map) currentUser = Map<String, dynamic>.from(data['user'] as Map);
          }
        } catch (_) {
          // Keep a valid stored session during temporary offline starts.
        }
      }
    } catch (_) {}
  }

  static Future<void> saveCustomAvatar(Uint8List? bytes) async {
    customAvatarBytes = bytes;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (bytes == null || bytes.isEmpty) {
        await prefs.remove('rt_custom_pp');
      } else {
        await prefs.setString('rt_custom_pp', base64Encode(bytes));
      }
    } catch (_) {}
  }

  static void setCustomBaseUrl(String? url) {
    final cleaned = url?.trim();
    _customBaseUrl = (cleaned == null || cleaned.isEmpty) ? null : cleaned.replaceAll(RegExp(r'/+$'), '');
    SharedPreferences.getInstance().then((prefs) {
      if (_customBaseUrl == null) {
        prefs.remove('rt_custom_base_url');
      } else {
        prefs.setString('rt_custom_base_url', _customBaseUrl!);
      }
    }).catchError((_) {});
  }

  static void setSession({required String token, Map<String, dynamic>? user}) {
    _authToken = token;
    currentUser = user;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('rt_auth_token', token);
      if (user != null) {
        prefs.setString('rt_current_user', jsonEncode(user));
      }
    }).catchError((_) {});
  }

  static void clearSession() {
    _authToken = null;
    currentUser = null;
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('rt_auth_token');
      prefs.remove('rt_current_user');
    }).catchError((_) {});
  }

  static String get baseUrl {
    if (_customBaseUrl != null) return _customBaseUrl!;
    if (!kIsWeb) return productionBaseUrl;
    return 'http://localhost:5173';
  }

  static Map<String, String> get authHeaders => {
        if (_authToken != null && _authToken!.isNotEmpty)
          'Authorization': 'Bearer $_authToken',
      };

  static Map<String, String> get attestedHeaders => {
        'Content-Type': 'application/json',
        'X-OpenSipil-App-Attest': 'OS-ATTEST-FLUTTER-SECURE-ENCLAVE-V1',
        'X-OpenSipil-Device-Platform': kIsWeb ? 'flutter-preview' : defaultTargetPlatform.name,
        ...authHeaders,
      };

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: attestedHeaders,
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal masuk');
    }
    setSession(
      token: json['token'].toString(),
      user: Map<String, dynamic>.from(json['user'] as Map),
    );
    return json;
  }

  static Future<Map<String, bool>> socialProviders() async {
    final response = await http.get(Uri.parse('$baseUrl/api/mobile-oauth/providers'))
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) throw Exception('Login sosial belum tersedia di server ini.');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final providers = Map<String, dynamic>.from(data['providers'] as Map);
    return {
      for (final name in ['google', 'discord', 'github']) name: providers[name] == true,
    };
  }

  static Future<Map<String, dynamic>> loginWithSocial(String provider) async {
    if (!['google', 'discord', 'github'].contains(provider)) throw Exception('Penyedia login tidak dikenal.');
    final random = Random.secure();
    final verifier = base64UrlEncode(List<int>.generate(32, (_) => random.nextInt(256))).replaceAll('=', '');
    final challenge = base64UrlEncode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', '');
    final start = Uri.parse('$baseUrl/api/mobile-oauth/start').replace(queryParameters: {
      'provider': provider,
      'challenge': challenge,
      'platform': kIsWeb ? 'web' : 'native',
    });
    final callback = await FlutterWebAuth2.authenticate(url: start.toString(), callbackUrlScheme: 'ranu');
    final callbackUri = Uri.parse(callback);
    if (callbackUri.queryParameters['error'] != null) throw Exception('Login $provider gagal atau dibatalkan.');
    final ticket = callbackUri.queryParameters['ticket'];
    if (ticket == null || ticket.isEmpty) throw Exception('Kode login tidak diterima. Coba lagi.');
    final response = await http.post(
      Uri.parse('$baseUrl/api/mobile-oauth/exchange'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'ticket': ticket, 'verifier': verifier}),
    ).timeout(const Duration(seconds: 10));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400 || data['ok'] != true) {
      throw Exception(data['error']?.toString() ?? 'Login sosial gagal.');
    }
    setSession(token: data['token'].toString(), user: Map<String, dynamic>.from(data['user'] as Map));
    return data;
  }

  static Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    required String displayName,
    required String educationLevel,
    required String majorTrack,
    required String city,
    required String nearestBem,
    String role = 'pelajar',
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/register'),
          headers: attestedHeaders,
          body: jsonEncode({
            'username': username,
            'password': password,
            'displayName': displayName,
            'educationLevel': educationLevel,
            'majorTrack': majorTrack,
            'city': city,
            'nearestBem': nearestBem,
            'role': role,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal mendaftar');
    }
    setSession(
      token: json['token'].toString(),
      user: Map<String, dynamic>.from(json['user'] as Map),
    );
    return json;
  }

  static Future<void> logout() async {
    try {
      await http
          .post(Uri.parse('$baseUrl/api/auth/logout'), headers: attestedHeaders, body: '{}')
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    clearSession();
  }

  static Future<Map<String, dynamic>> getYouthProfile() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/youth/profile'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<void> updateYouthProfile({
    String? displayName,
    String? educationLevel,
    String? majorTrack,
    String? city,
    String? nearestBem,
    String? toggleNotifyCourseId,
    String? gradeClass,
    String? learningFocus,
    String? avatarKey,
    String? province,
    bool? onboardingDone,
  }) async {
    await http
        .post(
          Uri.parse('$baseUrl/api/youth/profile'),
          headers: attestedHeaders,
          body: jsonEncode({
            'displayName': ?displayName,
            'educationLevel': ?educationLevel,
            'majorTrack': ?majorTrack,
            'city': ?city,
            'nearestBem': ?nearestBem,
            'toggleNotifyCourseId': ?toggleNotifyCourseId,
            'gradeClass': ?gradeClass,
            'learningFocus': ?learningFocus,
            'avatarKey': ?avatarKey,
            'province': ?province,
            'onboardingDone': ?onboardingDone,
          }),
        )
        .timeout(const Duration(seconds: 10));
  }

  static Future<Map<String, dynamic>> addYouthXp({
    int xpDelta = 20,
    int coinsDelta = 15,
    String? lessonId,
    int englishWordsDelta = 0,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/youth/xp'),
      headers: attestedHeaders,
      body: jsonEncode({
        'xpDelta': xpDelta,
        'coinsDelta': coinsDelta,
        'lessonId': lessonId,
        'englishWordsDelta': englishWordsDelta,
      }),
    );
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<List<Map<String, dynamic>>> getCompetitions() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/youth/competitions'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<bool> toggleCompetitionBookmark(String compId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/youth/competitions/${Uri.encodeComponent(compId)}/bookmark'),
      headers: attestedHeaders,
      body: '{}',
    );
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return json['bookmarked'] == true;
  }

  static Future<Map<String, dynamic>> getChildStats() async {
    final res = await http.get(Uri.parse('$baseUrl/api/child-reports/stats?prov=--'));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<({String referenceCode, String handlingStatus, String nearestBem})>
      submitChildReport({
    required String regionName,
    required String subType,
    required String reporterRole,
    required String locationArea,
    required String chronology,
    required String nearestBem,
    required bool escalatePolice,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/child-reports'),
      headers: attestedHeaders,
      body: jsonEncode({
        'djpkProvCode': '10',
        'regionName': regionName,
        'subType': subType,
        'reporterRole': reporterRole,
        'locationArea': locationArea,
        'chronology': chronology,
        'nearestBem': nearestBem,
        'escalatePolice': escalatePolice,
      }),
    );
    if (res.statusCode != 201) {
      throw Exception('Gagal mengirim laporan (HTTP ${res.statusCode})');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['ok'] != true || (json['referenceCode']?.toString().isEmpty ?? true)) {
      throw Exception('Respons laporan tidak valid');
    }
    return (
      referenceCode: json['referenceCode'].toString(),
      handlingStatus: json['handlingStatus']?.toString() ?? 'DITERUSKAN_KE_TIM_ADVOKASI_BEM_KAMPUS',
      nearestBem: json['nearestBem']?.toString() ?? nearestBem,
    );
  }

  static Future<Map<String, dynamic>?> lookupChildReport(String refCode) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/child-reports/lookup/${Uri.encodeComponent(refCode.trim())}'),
    );
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw Exception('Gagal mengambil status laporan (HTTP ${res.statusCode})');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  static Future<void> updateSettings({
    String? bioText,
    bool? notifStudy,
    bool? notifLomba,
    bool? lowDataMode,
    bool? safeQuickHide,
  }) async {
    await http
        .post(
          Uri.parse('$baseUrl/api/youth/settings'),
          headers: attestedHeaders,
          body: jsonEncode({
            'bioText': ?bioText,
            'notifStudy': ?notifStudy,
            'notifLomba': ?notifLomba,
            'lowDataMode': ?lowDataMode,
            'safeQuickHide': ?safeQuickHide,
          }),
        )
        .timeout(const Duration(seconds: 8));
  }

  static Future<({String reply, String model})> askAiVision({
    required String prompt,
    required String mode,
    required String educationLevel,
    required String majorTrack,
    String? imageBase64,
    String? imageMime,
    List<Map<String, String>> history = const [],
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/ai/chat'),
          headers: attestedHeaders,
          body: jsonEncode({
            'prompt': prompt,
            'mode': mode,
            'educationLevel': educationLevel,
            'majorTrack': majorTrack,
            'imageBase64': ?imageBase64,
            'imageMime': ?imageMime,
            'history': history,
          }),
        )
        .timeout(const Duration(seconds: 35));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Buddy AI sedang sibuk');
    }
    return (
      reply: json['reply']?.toString() ?? '',
      model: json['model']?.toString() ?? 'nemotron-3.5-super-vl',
    );
  }

  static Future<Map<String, dynamic>> getFriendsData() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/friends'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<void> addFriend({String? username, String? peerId}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/friends/add'),
          headers: attestedHeaders,
          body: jsonEncode({
            'username': ?username,
            'peerId': ?peerId,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal menambah teman');
    }
  }

  static Future<List<Map<String, dynamic>>> getSnaps(String friendId) async {
    final res = await http
        .get(
          Uri.parse('$baseUrl/api/snaps?friendId=${Uri.encodeComponent(friendId)}'),
          headers: authHeaders,
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<void> sendSnap({
    required String receiverId,
    required String messageText,
    String snapType = 'chat',
    String badgeLabel = '',
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/snaps'),
          headers: attestedHeaders,
          body: jsonEncode({
            'receiverId': receiverId,
            'messageText': messageText,
            'snapType': snapType,
            'badgeLabel': badgeLabel,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal mengirim Snap');
    }
  }

  static Future<int> advanceMapLevel(int completedLevel) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/youth/map-advance'),
          headers: attestedHeaders,
          body: jsonEncode({'completedLevel': completedLevel}),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return (json['mapLevel'] as num?)?.toInt() ?? completedLevel + 1;
  }

  static Future<List<Map<String, dynamic>>> getSnapInbox() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/snaps/inbox'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<Map<String, dynamic>> getNearbyData() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/nearby'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<bool> updateNearbyBeacon({
    required bool isActive,
    required String areaLabel,
    required String statusText,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/nearby/beacon'),
          headers: attestedHeaders,
          body: jsonEncode({
            'isActive': isActive,
            'areaLabel': areaLabel,
            'statusText': statusText,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return json['isActive'] == true;
  }

  static Future<List<Map<String, dynamic>>> getCommunities() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/communities'), headers: authHeaders)
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(json['data'] as List);
  }

  static Future<void> createCommunity({
    required String name,
    required String topic,
    required String levelTag,
    required String city,
    required String scheduleLabel,
    required String description,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/communities'),
          headers: attestedHeaders,
          body: jsonEncode({
            'name': name,
            'topic': topic,
            'levelTag': levelTag,
            'city': city,
            'scheduleLabel': scheduleLabel,
            'description': description,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal membuat komunitas');
    }
  }

  static Future<bool> toggleJoinCommunity(String commId) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/communities/${Uri.encodeComponent(commId)}/join'),
          headers: attestedHeaders,
          body: '{}',
        )
        .timeout(const Duration(seconds: 8));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return json['isJoined'] == true;
  }

  static Future<Map<String, dynamic>> generateMindMap({
    String? title,
    String? rawText,
    String? pdfBase64,
    String? imageBase64,
    String? imageMime,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/ai/mindmap'),
          headers: attestedHeaders,
          body: jsonEncode({
            'title': ?title,
            'rawText': ?rawText,
            'pdfBase64': ?pdfBase64,
            'imageBase64': ?imageBase64,
            'imageMime': ?imageMime,
          }),
        )
        .timeout(const Duration(seconds: 45));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || json['ok'] != true) {
      throw Exception(json['error']?.toString() ?? 'Gagal membuat Mind Map');
    }
    return Map<String, dynamic>.from(json['mindmap'] as Map);
  }

  static Future<void> fetchPublicFeed() async {
    try {
      final res = await http
          .get(Uri.parse('$portalBaseUrl/api/portal/public-feed'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode < 400) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        if (json['ok'] == true && json['data'] is Map) {
          final data = Map<String, dynamic>.from(json['data'] as Map);
          if (data['systemConfig'] is Map) {
            systemConfig = Map<String, dynamic>.from(data['systemConfig'] as Map);
          }
          if (data['programs'] is List) {
            campusPrograms = List<Map<String, dynamic>>.from(data['programs'] as List);
          }
          if (data['donations'] is List) {
            campusDonations = List<Map<String, dynamic>>.from(data['donations'] as List);
          }
          if (data['materials'] is List) {
            appMaterials = List<Map<String, dynamic>>.from(data['materials'] as List);
          }
          if (data['questions'] is List) {
            appQuestions = List<Map<String, dynamic>>.from(data['questions'] as List);
          }
          if (data['bemLocations'] is List) {
            appBemLocations = List<Map<String, dynamic>>.from(data['bemLocations'] as List);
          }
          if (data['ads'] is List) {
            appAds = List<Map<String, dynamic>>.from(data['ads'] as List);
          }
        }
      }
    } catch (_) {}
  }

  static Future<void> enrollCampusProgram(String id) async {
    final res = await http
        .post(Uri.parse('$portalBaseUrl/api/portal/programs/${Uri.encodeComponent(id)}/enroll'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode >= 400) {
      throw Exception('Gagal mendaftar program');
    }
    await fetchPublicFeed();
  }

  static Future<void> contributeCampusDonation({
    required String id,
    required int amountIdr,
    required String donorName,
  }) async {
    final res = await http
        .post(
          Uri.parse('$portalBaseUrl/api/portal/donations/${Uri.encodeComponent(id)}/contribute'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'amountIdr': amountIdr, 'donorName': donorName}),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode >= 400) {
      throw Exception('Gagal mengirim donasi');
    }
    await fetchPublicFeed();
  }
}
