import 'dart:async';
import 'dart:convert';
import 'dart:typed_data'; // hapus jika flutter analyze memunculkan info unnecessary_import

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:Pertemuan_11/api/api_config.dart';
import 'package:Pertemuan_11/models/app_notification.dart';
import 'package:Pertemuan_11/models/chat.dart';
import 'package:Pertemuan_11/models/run.dart';
import 'package:Pertemuan_11/models/user_profile.dart';
import 'package:Pertemuan_11/models/voice_message.dart';

typedef HeaderMap = Map<String, String>;
typedef JsonMap = Map<String, dynamic>;

/// Error dari API, berisi pesan yang siap ditampilkan ke user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Error per field dari server (status 422), contoh: {"nim": "NIM sudah terdaftar"}
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  @override
  String toString() => message;
}

/// Semua komunikasi aplikasi dengan backend ada di sini.
/// Halaman (screen) TIDAK memanggil http langsung, cukup memanggil ApiService.
class ApiService {
  ApiService._();

  // ================================================================
  //  BAGIAN 1 — "Mesin" request: header, kirim, baca JSON, cek error
  // ================================================================

  /// Header untuk setiap request.
  /// Firebase ID token dikirim sebagai Bearer token -> backend tahu siapa kita.
  static Future<HeaderMap> _headers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw ApiException('Anda belum login', statusCode: 401);
    }
    // getIdToken() otomatis memperbarui token jika sudah kedaluwarsa (berlaku 1 jam)
    final idToken = await user.getIdToken();
    return {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  /// Kirim request lalu kembalikan JSON respons (Map).
  /// Melempar [ApiException] jika gagal.
  static Future<JsonMap> _send(
    String method,
    String path, {
    JsonMap? body,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = await _headers();
    final encoded = body == null ? null : jsonEncode(body);

    http.Response response;
    try {
      final Future<http.Response> request = switch (method) {
        'GET' => http.get(url, headers: headers),
        'POST' => http.post(url, headers: headers, body: encoded),
        'PUT' => http.put(url, headers: headers, body: encoded),
        'PATCH' => http.patch(url, headers: headers, body: encoded),
        'DELETE' => http.delete(url, headers: headers, body: encoded),
        _ => throw ArgumentError('Method tidak dikenal: $method'),
      };
      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi nanti.');
    } on http.ClientException catch (e) {
      // Server mati, IP salah, beda jaringan WiFi, dsb.
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] $method $path -> ${response.statusCode}');

    JsonMap json;
    try {
      json = jsonDecode(response.body) as JsonMap;
    } on FormatException {
      throw ApiException(
        'Respons server bukan JSON (status ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (json['success'] != true) {
      final errors = (json['errors'] as Map?)?.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          ) ??
          {};
      throw ApiException(
        json['message']?.toString() ?? 'Terjadi kesalahan',
        statusCode: response.statusCode,
        fieldErrors: errors,
      );
    }
    return json;
  }

  // ================================================================
  //  BAGIAN 2 — Endpoint: satu fungsi untuk satu endpoint
  // ================================================================

  /// POST /api/me/login — catat login & ambil profil dari MySQL.
  static Future<UserProfile> login() async {
    final json = await _send('POST', '/me/login');
    return UserProfile.fromJson(json['data'] as JsonMap);
  }

  /// GET /api/me — profil user yang sedang login.
  static Future<UserProfile> getProfile() async {
    final json = await _send('GET', '/me');
    return UserProfile.fromJson(json['data'] as JsonMap);
  }

  /// PUT /api/me — ubah profil.
  static Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    final json = await _send('PUT', '/me', body: {
      'name': name,
      'nim': nim,
      'prodi': prodi,
      'angkatan': angkatan,
      'phone': phone,
    });
    return UserProfile.fromJson(json['data'] as JsonMap);
  }

  /// POST /api/me/devices — daftarkan FCM token HP ini.
  static Future<void> registerDevice(String fcmToken) async {
    await _send('POST', '/me/devices', body: {
      'fcm_token': fcmToken,
      'platform': defaultTargetPlatform.name, // "android" / "iOS"
    });
  }

  /// DELETE /api/me/devices/{token} — dipanggil saat logout.
  static Future<void> unregisterDevice(String fcmToken) async {
    await _send('DELETE', '/me/devices/${Uri.encodeComponent(fcmToken)}');
  }

  /// GET /api/me/notifications — kotak masuk.
  static Future<NotificationPage> getNotifications({bool unreadOnly = false}) async {
    final query = unreadOnly ? '?unread=1' : '';
    final json = await _send('GET', '/me/notifications$query');
    final list = (json['data'] as List)
        .map((item) => AppNotification.fromJson(item as JsonMap))
        .toList();
    return NotificationPage(items: list, unreadCount: json['unread_count'] as int);
  }

  /// PATCH /api/me/notifications/{id}/read
  static Future<void> markAsRead(int notificationId) async {
    await _send('PATCH', '/me/notifications/$notificationId/read');
  }

  /// PATCH /api/me/notifications/read-all
  static Future<void> markAllAsRead() async {
    await _send('PATCH', '/me/notifications/read-all');
  }

  // ================================================================
  //  BAGIAN 3 — [Materi 10] Chat
  // ================================================================

  /// GET /api/me/contacts?search= — user yang bisa diajak chat.
  static Future<List<ChatUser>> getContacts({String search = ''}) async {
    final query = search.isEmpty ? '' : '?search=${Uri.encodeQueryComponent(search)}';
    final json = await _send('GET', '/me/contacts$query');
    return (json['data'] as List)
        .map((item) => ChatUser.fromJson(item as JsonMap))
        .toList();
  }

  /// GET /api/me/chats — daftar percakapan + total belum dibaca.
  static Future<ChatList> getChats() async {
    final json = await _send('GET', '/me/chats');
    final items = (json['data'] as List)
        .map((item) => Conversation.fromJson(item as JsonMap))
        .toList();
    return ChatList(items: items, totalUnread: json['total_unread'] as int? ?? 0);
  }

  /// POST /api/me/chats — buka chat dengan user lain (dibuat jika belum ada).
  static Future<Conversation> openChat(int userId) async {
    final json = await _send('POST', '/me/chats', body: {'user_id': userId});
    return Conversation.fromJson(json['data'] as JsonMap);
  }

  /// GET /api/me/chats/{id}/messages
  ///   afterId  -> hanya pesan BARU setelah id ini (polling)
  ///   beforeId -> pesan LAMA sebelum id ini (scroll ke atas)
  static Future<MessagePage> getMessages(
    int chatId, {
    int? afterId,
    int? beforeId,
  }) async {
    final params = <String>[
      if (afterId != null) 'after_id=$afterId',
      if (beforeId != null) 'before_id=$beforeId',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final json = await _send('GET', '/me/chats/$chatId/messages$query');
    return MessagePage(
      messages: (json['data'] as List)
          .map((item) => ChatMessage.fromJson(item as JsonMap))
          .toList(),
      deliveredUpTo: json['delivered_up_to'] as int? ?? 0,
      readUpTo: json['read_up_to'] as int? ?? 0,
      hasMore: json['has_more'] as bool? ?? false,
      peer: json['peer'] == null
          ? null
          : ChatUser.fromJson(json['peer'] as JsonMap),
    );
  }

  /// POST /api/me/chats/{id}/messages — kirim pesan.
  /// clientId yang sama boleh dikirim ulang: server tidak akan membuat pesan dobel.
  static Future<ChatMessage> sendMessage(
    int chatId,
    String body,
    String clientId,
  ) async {
    final json = await _send(
      'POST',
      '/me/chats/$chatId/messages',
      body: {'body': body, 'client_id': clientId},
    );
    return ChatMessage.fromJson(json['data'] as JsonMap);
  }

  /// PATCH /api/me/chats/{id}/read — semua pesan di chat ini sudah dibaca.
  static Future<void> markChatRead(int chatId) async {
    await _send('PATCH', '/me/chats/$chatId/read');
  }

  // ================================================================
  //  BAGIAN 4 — [Materi 12] Pelacak lari
  // ================================================================

  /// POST /api/me/runs — simpan satu lari (ringkasan + semua titik GPS).
  /// clientId yang sama boleh dikirim ulang: server tidak membuat data dobel.
  static Future<RunSummary> saveRun(NewRun run) async {
    final json = await _send('POST', '/me/runs', body: run.toJson());
    return RunSummary.fromJson(json['data'] as JsonMap);
  }

  /// GET /api/me/runs — riwayat lari saya + total.
  /// beforeId → halaman berikutnya (lari yang lebih lama)
  static Future<RunHistoryPage> getRuns({int? beforeId, int limit = 20}) async {
    final query = '?limit=$limit${beforeId != null ? '&before_id=$beforeId' : ''}';
    final json = await _send('GET', '/me/runs$query');
    return RunHistoryPage(
      items: (json['data'] as List)
          .map((item) => RunSummary.fromJson(item as JsonMap))
          .toList(),
      hasMore: json['has_more'] as bool? ?? false,
      totals: RunTotals.fromJson(json['summary'] as JsonMap?),
    );
  }

  /// GET /api/me/runs/{id} — detail + jalur lengkap.
  static Future<RunDetail> getRun(int runId) async {
    final json = await _send('GET', '/me/runs/$runId');
    return RunDetail.fromJson(json['data'] as JsonMap);
  }

  /// DELETE /api/me/runs/{id}
  static Future<void> deleteRun(int runId) async {
    await _send('DELETE', '/me/runs/$runId');
  }

  // ================================================================
  //  BAGIAN 5 — [SuaraLokal] Asisten Suara AI
  // ================================================================

  static Future<HeaderMap> _voiceHeaders({bool json = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw ApiException('Anda belum login', statusCode: 401);
    }
    final idToken = await user.getIdToken();
    return {
      'Authorization': 'Bearer $idToken',
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
  }

  static String _extractErrorMessage(String rawBody, int statusCode) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is JsonMap && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } on FormatException {
      // Abaikan jika respons bukan JSON (misalnya halaman error HTML)
    }
    final snippet = rawBody.length > 160 ? rawBody.substring(0, 160) : rawBody;
    return snippet.isEmpty ? 'Request gagal (status $statusCode)' : snippet;
  }

  /// GET /api/me/voice/health — cek kesiapan Ollama & model Piper di backend.
  static Future<JsonMap> checkVoiceHealth() async {
    final json = await _send('GET', '/me/voice/health');
    return JsonMap.from(json['data'] as Map? ?? const {});
  }

  /// POST /api/me/voice/stt — kirim bytes WAV (16 kHz mono), terima teks transkripsi.
  static Future<String> transcribeVoice(Uint8List wavBytes) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/me/voice/stt');
    final headers = await _voiceHeaders(); // tanpa Content-Type JSON agar boundary multipart otomatis
    final req = http.MultipartRequest('POST', uri)
      ..headers.addAll(headers)
      ..files.add(
        http.MultipartFile.fromBytes('file', wavBytes, filename: 'rekaman.wav'),
      );

    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 90));
      res = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('Proses transkripsi terlalu lama. Coba rekaman lebih singkat.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] POST /me/voice/stt -> ${res.statusCode}');

    JsonMap json;
    try {
      json = jsonDecode(res.body) as JsonMap;
    } on FormatException {
      throw ApiException(
        'Respons server bukan JSON (status ${res.statusCode})',
        statusCode: res.statusCode,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300 || json['success'] != true) {
      throw ApiException(
        json['message']?.toString() ?? 'Gagal transkripsi suara',
        statusCode: res.statusCode,
      );
    }

    final data = json['data'] as JsonMap? ?? const {};
    return (data['text'] ?? '').toString().trim();
  }

  /// POST /api/me/voice/chat/stream — terima potongan jawaban AI secara streaming (NDJSON).
  static Stream<String> streamVoiceChat(
    String message, {
    List<VoiceTurn> history = const [],
  }) async* {
    final client = http.Client();
    try {
      final req = http.Request(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/me/voice/chat/stream'),
      )
        ..headers.addAll(await _voiceHeaders(json: true))
        ..body = jsonEncode({
          'message': message,
          'history': history.map((h) => h.toJson()).toList(),
        });

      final res = await client.send(req).timeout(const Duration(seconds: 120));
      debugPrint('[API] POST /me/voice/chat/stream -> ${res.statusCode}');

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final errBody = await res.stream.bytesToString();
        throw ApiException(
          _extractErrorMessage(errBody, res.statusCode),
          statusCode: res.statusCode,
        );
      }

      await for (final line in res.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (line.trim().isEmpty) continue;
        final chunk = jsonDecode(line) as JsonMap;
        if (chunk['error'] != null) {
          throw ApiException(chunk['error'].toString(), statusCode: 500);
        }
        final delta = chunk['delta']?.toString();
        if (delta != null && delta.isNotEmpty) {
          yield delta;
        }
      }
    } on TimeoutException {
      throw ApiException('Server AI tidak merespons. Pastikan Ollama aktif.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    } on FormatException {
      throw ApiException('Format streaming dari server tidak valid.');
    } finally {
      client.close();
    }
  }

  /// POST /api/me/voice/tts — ubah teks balasan menjadi bytes audio WAV (Piper).
  static Future<Uint8List> synthesizeVoice(String text) async {
    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/me/voice/tts'),
            headers: await _voiceHeaders(json: true),
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException('Pembuatan suara terlalu lama.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] POST /me/voice/tts -> ${res.statusCode}');

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        _extractErrorMessage(res.body, res.statusCode),
        statusCode: res.statusCode,
      );
    }

    return res.bodyBytes;
  }
}