import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../state/auth_state.dart';
import '../widgets/common.dart';
import '../widgets/server_dialog.dart';
import '../widgets/decor.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _bg = 'asset/bg_login (3).png';
  static const _bgW = 1672.0, _bgH = 941.0;
  // Posisi kartu kaca pada gambar latar (piksel gambar asli).
  static const _cardCx = 1156.0,
      _cardCy = 463.0,
      _cardW = 556.0,
      _cardH = 618.0;
  static const _rememberKey = 'roxy_remember_user';

  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _passFocus = FocusNode();
  bool _busy = false;
  bool _obscure = true;
  bool _remember = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final saved = p.getString(_rememberKey);
      if (saved != null && saved.isNotEmpty && mounted) {
        setState(() {
          _user.text = saved;
          _remember = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final username = _user.text.trim();
    final err = await context.read<AuthState>().login(username, _pass.text);
    if (err == null) {
      final p = await SharedPreferences.getInstance();
      if (_remember) {
        await p.setString(_rememberKey, username);
      } else {
        await p.remove(_rememberKey);
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) await showError(context, err);
  }

  Future<void> _server() async {
    await showServerDialog(context);
    if (mounted) setState(() {});
  }

  void _forgot() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_reset, color: Brand.blue, size: 40),
        title: const Text('Lupa password?'),
        content: const Text(
          'Hubungi Owner/Admin toko. Password dapat direset menjadi 12345 lewat Master User.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06245E),
      body: LayoutBuilder(
        builder: (context, c) {
          // Skala "cover" gambar latar, agar kartu tetap tepat di area kosong gambar.
          final s = (c.maxWidth / _bgW > c.maxHeight / _bgH)
              ? c.maxWidth / _bgW
              : c.maxHeight / _bgH;
          final dx = (c.maxWidth - _bgW * s) / 2,
              dy = (c.maxHeight - _bgH * s) / 2;
          final cx = dx + _cardCx * s, cy = dy + _cardCy * s;
          final w = (_cardW * s).clamp(380.0, 560.0);
          final minH = (_cardH * s).clamp(560.0, 760.0);
          // Jaga kartu tetap di dalam layar.
          final left = (cx - w / 2).clamp(
            8.0,
            (c.maxWidth - w - 8).clamp(8.0, double.infinity),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(_bg, fit: BoxFit.cover),
              Positioned(
                left: left,
                top: 0,
                bottom: 0,
                width: w,
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: (cy - c.maxHeight / 2).clamp(0.0, 400.0) * 2,
                    ),
                    child: _card(minH),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 12,
                child: TextButton.icon(
                  onPressed: _server,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: const Icon(Icons.dns_outlined, size: 18),
                  label: Text(
                    ApiClient.instance.baseUrl,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(double minH) {
    return Container(
      constraints: BoxConstraints(minHeight: minH),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(48),
        border: Border.all(
          color: Colors.white.withValues(alpha: .7),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x553D8BFF), blurRadius: 50, spreadRadius: 2),
        ],
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAF3FF), Color(0xFFF8FBFF), Color(0xFFE3EEFF)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _CardWavePainter()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 44),
            child: _form(),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    const blue = Color(0xFF0A55E0);
    OutlineInputBorder pill(Color c, [double w = 1.2]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(32),
      borderSide: BorderSide(color: c, width: w),
    );
    InputDecoration deco(String hint, IconData icon, {Widget? suffix}) =>
        InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.text),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 22,
            horizontal: 14,
          ),
          border: pill(const Color(0xFFCFDAEE)),
          enabledBorder: pill(const Color(0xFFCFDAEE)),
          focusedBorder: pill(blue, 1.6),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.shopping_cart_outlined,
          size: 56,
          color: Color(0xFF1A6BFF),
        ),
        const SizedBox(height: 8),
        const Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
            children: [
              TextSpan(
                text: 'ROXY ',
                style: TextStyle(color: Color(0xFF0B2A6B)),
              ),
              TextSpan(
                text: 'CELL',
                style: TextStyle(color: Color(0xFF1A6BFF)),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const Text(
          'HP & Accessories Store',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF0B1F4D), fontSize: 16),
        ),
        const SizedBox(height: 44),
        TextField(
          controller: _user,
          autofocus: true,
          decoration: deco('Username', Icons.person_outline),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _passFocus.requestFocus(),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _pass,
          focusNode: _passFocus,
          obscureText: _obscure,
          decoration: deco(
            'Password',
            Icons.lock_outline,
            suffix: IconButton(
              icon: Icon(
                _obscure ? Icons.visibility_off : Icons.visibility,
                color: AppColors.text,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            InkWell(
              onTap: () => setState(() => _remember = !_remember),
              borderRadius: BorderRadius.circular(6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                      side: const BorderSide(
                        color: Color(0xFF5B6B8C),
                        width: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Ingat saya', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: _forgot,
              child: const Text(
                'Lupa password?',
                style: TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(
              colors: [Color(0xFF0A6CF0), Color(0xFF0636B8)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x660A55E0),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32),
              ),
            ),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.login, size: 22),
                      SizedBox(width: 10),
                      Text(
                        'Login',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Lengkung biru di pojok kanan atas dan kiri bawah kartu.
class _CardWavePainter extends CustomPainter {
  const _CardWavePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final top = Path()
      ..moveTo(w * .55, 0)
      ..cubicTo(w * .75, h * .02, w * .95, h * .06, w, h * .12)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      top,
      Paint()..color = const Color(0xFF2F8BFF).withValues(alpha: .9),
    );
    final top2 = Path()
      ..moveTo(w * .35, 0)
      ..cubicTo(w * .6, h * .01, w * .85, h * .08, w, h * .22)
      ..lineTo(w, h * .12)
      ..cubicTo(w * .95, h * .06, w * .75, h * .02, w * .55, 0)
      ..close();
    canvas.drawPath(
      top2,
      Paint()..color = const Color(0xFFB6D6FF).withValues(alpha: .7),
    );

    final bottom = Path()
      ..moveTo(0, h * .88)
      ..cubicTo(w * .12, h * .93, w * .3, h * .98, w * .45, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottom,
      Paint()..color = const Color(0xFF2F8BFF).withValues(alpha: .85),
    );
    final bottom2 = Path()
      ..moveTo(0, h * .82)
      ..cubicTo(w * .18, h * .87, w * .38, h * .95, w * .6, h)
      ..lineTo(w * .45, h)
      ..cubicTo(w * .3, h * .98, w * .12, h * .93, 0, h * .88)
      ..close();
    canvas.drawPath(
      bottom2,
      Paint()..color = const Color(0xFFB6D6FF).withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
