import 'dart:convert';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Sesi PHP (cookie ci_session) habis atau belum login.
class SessionExpiredException extends ApiException {
  SessionExpiredException() : super('Sesi habis, silahkan login ulang');
}

/// Klien HTTP ke aplikasi CodeIgniter yang sudah ada.
///
/// Autentikasi memakai cookie session `ci_session` persis seperti browser,
/// jadi seluruh endpoint lama (Login/processlogin, Pos/processaddtemp, dst)
/// dipakai apa adanya tanpa perubahan di sisi server.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const defaultBaseUrl = 'http://localhost/roxy/';
  static const _prefKey = 'base_url';

  late final Dio _dio;
  final CookieJar _jar = CookieJar();
  String _baseUrl = defaultBaseUrl;
  bool _ready = false;

  String get baseUrl => _baseUrl;

  static String normalize(String url) {
    var u = url.trim();
    if (u.isEmpty) return defaultBaseUrl;
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'http://$u';
    }
    if (!u.endsWith('/')) u = '$u/';
    return u;
  }

  Future<void> init() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = normalize(prefs.getString(_prefKey) ?? defaultBaseUrl);
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 60),
        responseType: ResponseType.plain,
        followRedirects: false,
        validateStatus: (_) => true,
      ),
    );
    _dio.interceptors.add(CookieManager(_jar));
    _ready = true;
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = normalize(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, _baseUrl);
    await _jar.deleteAll();
  }

  Future<void> clearSession() => _jar.deleteAll();

  String url(String path) => '$_baseUrl$path';

  /// URL gambar produk (assets/img/products/`file`), null bila kosong.
  String? productImage(String? file) {
    if (file == null || file.isEmpty) return null;
    return '${_baseUrl}assets/img/products/${Uri.encodeComponent(file)}';
  }

  // ---------------------------------------------------------------------

  Future<dynamic> getJson(String path, {Map<String, dynamic>? query}) async {
    final res = await _request(
      () => _dio.get<String>(url(path), queryParameters: query),
    );
    return _decode(res);
  }

  /// POST application/x-www-form-urlencoded, sama seperti $.ajax jQuery.
  Future<dynamic> postForm(String path, [Map<String, dynamic>? data]) async {
    final res = await _request(
      () => _dio.post<String>(
        url(path),
        data: data ?? <String, dynamic>{},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      ),
    );
    return _decode(res);
  }

  /// POST multipart. Endpoint produk membalas redirect (Refresh), jadi
  /// respons tidak di-decode; panggil ulang daftar untuk verifikasi.
  Future<void> postMultipart(String path, FormData data) async {
    final res = await _request(() => _dio.post<String>(url(path), data: data));
    if ((res.statusCode ?? 500) >= 400) {
      throw ApiException('Server error (${res.statusCode})');
    }
  }

  Future<Uint8List> download(String path, {Map<String, dynamic>? query}) async {
    final res = await _request(
      () => _dio.get<List<int>>(
        url(path),
        queryParameters: query,
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    if ((res.statusCode ?? 500) >= 400) {
      throw ApiException('Gagal mengunduh (${res.statusCode})');
    }
    final bytes = Uint8List.fromList((res.data as List<int>));
    // File xlsx adalah ZIP (header "PK"). Selain itu berarti server membalas error/HTML.
    if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw ApiException('Server tidak mengembalikan file Excel');
    }
    return bytes;
  }

  // ---------------------------------------------------------------------

  Future<Response<T>> _request<T>(Future<Response<T>> Function() call) async {
    if (!_ready) await init();
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException(_dioMessage(e));
    }
  }

  String _dioMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi ke server timeout ($_baseUrl)';
      case DioExceptionType.connectionError:
        return 'Tidak bisa terhubung ke server ($_baseUrl). Pastikan Laragon/Apache menyala.';
      default:
        return e.message ?? 'Terjadi kesalahan jaringan';
    }
  }

  dynamic _decode(Response<String> res) {
    final status = res.statusCode ?? 0;
    if (status == 401) throw SessionExpiredException();
    // check_auth() di PHP memakai redirect('Login', 'refresh'): status 200
    // dengan header Refresh dan body kosong.
    if (res.headers.value('refresh') != null ||
        (status >= 300 && status < 400)) {
      throw SessionExpiredException();
    }
    if (status >= 500) throw ApiException('Server error ($status)');
    if (status == 404) throw ApiException('Endpoint tidak ditemukan (404)');

    final body = res.data ?? '';
    if (body.trim().isEmpty) throw SessionExpiredException();
    return _lenientJson(body);
  }

  /// PHP kadang mencetak warning/notice sebelum JSON; ambil JSON-nya saja.
  dynamic _lenientJson(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      for (var i = 0; i < body.length; i++) {
        final c = body[i];
        if (c == '{' || c == '[') {
          try {
            return jsonDecode(body.substring(i));
          } catch (_) {}
        }
      }
      throw ApiException('Respon server tidak valid');
    }
  }
}
