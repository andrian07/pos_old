import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import '../services/pos_service.dart';

class AuthState extends ChangeNotifier {
  final PosService _svc = PosService();

  SessionUser? user;
  bool booting = true;

  bool get loggedIn => user != null;

  /// Saat aplikasi dibuka: pulihkan sesi bila cookie masih valid.
  Future<void> boot() async {
    await ApiClient.instance.init();
    try {
      user = await _svc.me();
    } catch (_) {
      user = null;
    }
    booting = false;
    notifyListeners();
  }

  /// Mengembalikan pesan error atau null bila sukses.
  Future<String?> login(String username, String password) async {
    try {
      final err = await _svc.login(username, password);
      if (err != null) return err;
      user = await _svc.me();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    await _svc.logout();
    user = null;
    notifyListeners();
  }

  /// Dipanggil layar mana pun saat server membalas sesi habis.
  void sessionExpired() {
    if (user == null) return;
    user = null;
    notifyListeners();
  }
}
