import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/pos_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _showOld = false, _showNew = false, _showConf = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_old.text.isEmpty || _new.text.isEmpty) {
      await showError(context, 'Password lama dan baru wajib diisi');
      return;
    }
    final np = _new.text;
    if (np.length < 8 ||
        !RegExp('[A-Z]').hasMatch(np) ||
        !RegExp('[a-z]').hasMatch(np) ||
        !RegExp('[0-9]').hasMatch(np)) {
      await showError(context, 'Password baru belum memenuhi syarat');
      return;
    }
    if (_new.text != _confirm.text) {
      await showError(context, 'Konfirmasi password baru tidak sama');
      return;
    }
    setState(() => _busy = true);
    final err = await guarded(
      context,
      () => PosService().changePassword(_old.text, _new.text),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      await showError(context, err);
      return;
    }
    _old.clear();
    _new.clear();
    _confirm.clear();
    showToast(context, 'Saved!');
  }

  void _reset() {
    setState(() {
      _old.clear();
      _new.clear();
      _confirm.clear();
    });
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController c,
    bool shown,
    VoidCallback toggle, {
    VoidCallback? onSubmit,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(Icons.lock_outline, color: Brand.blue, size: 22),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: Color(0xFF0B2A6B),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: c,
        obscureText: !shown,
        onChanged: (_) => setState(() {}),
        onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          suffixIcon: IconButton(
            onPressed: toggle,
            icon: Icon(
              shown ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: const Color(0xFF0B2A6B),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _rule(String text, bool ok) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(
          ok ? Icons.check_circle_outline : Icons.radio_button_unchecked,
          color: ok ? const Color(0xFF16A05A) : const Color(0xFF9AA8C2),
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    ),
  );

  Widget _illustration() => SizedBox(
    height: 190,
    width: 260,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 200,
          height: 170,
          decoration: const BoxDecoration(
            color: Color(0xFFDCE9FF),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 170,
          height: 120,
          decoration: BoxDecoration(
            gradient: Brand.buttonGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: Brand.softShadow(),
          ),
          child: const Icon(Icons.lock, color: Colors.white, size: 60),
        ),
        Positioned(
          bottom: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: Brand.softShadow(),
            ),
            child: const Text(
              '* * * * *',
              style: TextStyle(
                color: Brand.blue,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const Positioned(
          right: 14,
          bottom: 20,
          child: Icon(Icons.verified_user, color: Brand.blue, size: 64),
        ),
      ],
    ),
  );

  Widget _left() {
    final p = _new.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _illustration(),
        const SizedBox(height: 8),
        const Text(
          'Ubah Password',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B2A6B),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Gunakan password yang kuat dan\nmudah Anda ingat.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.shield_outlined, color: Brand.blue),
                  SizedBox(width: 8),
                  Text(
                    'Syarat Password:',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _rule('Minimal 8 karakter', p.length >= 8),
              _rule(
                'Mengandung huruf besar (A–Z)',
                RegExp('[A-Z]').hasMatch(p),
              ),
              _rule(
                'Mengandung huruf kecil (a–z)',
                RegExp('[a-z]').hasMatch(p),
              ),
              _rule('Mengandung angka (0–9)', RegExp('[0-9]').hasMatch(p)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _right() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _field(
        'Password Lama',
        'Masukkan password lama',
        _old,
        _showOld,
        () => setState(() => _showOld = !_showOld),
      ),
      const SizedBox(height: 26),
      _field(
        'Password Baru',
        'Masukkan password baru',
        _new,
        _showNew,
        () => setState(() => _showNew = !_showNew),
      ),
      const SizedBox(height: 26),
      _field(
        'Konfirmasi Password Baru',
        'Ulangi password baru',
        _confirm,
        _showConf,
        () => setState(() => _showConf = !_showConf),
        onSubmit: _save,
      ),
      const SizedBox(height: 40),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _reset,
                icon: const Icon(Icons.refresh),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Brand.blue,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 56,
              child: FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Simpan'),
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.blue,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Ubah Password',
      icon: Icons.key_outlined,
      subtitle: 'Perbarui password akun Anda untuk menjaga keamanan data.',
      child: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Container(
                padding: const EdgeInsets.all(34),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: Brand.softShadow(),
                ),
                child: LayoutBuilder(
                  builder: (context, c) {
                    if (c.maxWidth < 800) {
                      return Column(
                        children: [
                          _left(),
                          const SizedBox(height: 28),
                          _right(),
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 5, child: Center(child: _left())),
                          Container(
                            width: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 34),
                            color: const Color(0xFFE3EAF5),
                          ),
                          Expanded(
                            flex: 6,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: _right(),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
