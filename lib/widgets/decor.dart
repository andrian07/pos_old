import 'package:flutter/material.dart';

/// Warna & gradasi desain biru Roxy Cell.
class Brand {
  static const navy = Color(0xFF0B3FA8);
  static const blue = Color(0xFF1A6BFF);
  static const sky = Color(0xFFEAF2FF);
  static const softBorder = Color(0xFFD6E6FF);

  static const buttonGradient = LinearGradient(
    colors: [Color(0xFF0A6CF0), Color(0xFF0636B8)],
  );

  static List<BoxShadow> softShadow([double alpha = .12]) => [
    BoxShadow(
      color: const Color(0xFF1A6BFF).withValues(alpha: alpha),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];
}

/// Latar header: gradasi biru + dua lengkung cahaya.
class HeaderBackground extends StatelessWidget {
  final Widget child;
  const HeaderBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _HeaderPainter(), child: child);
}

class _HeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF06245E), Color(0xFF0A44BE), Color(0xFF1C86FF)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    // lengkung cahaya besar di kanan
    final swoosh = Path()
      ..moveTo(s.width * .55, s.height)
      ..cubicTo(
        s.width * .72,
        s.height * .1,
        s.width * .88,
        s.height * .9,
        s.width,
        -s.height * .2,
      )
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(
      swoosh,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            const Color(0xFF5CC8FF).withValues(alpha: .45),
          ],
        ).createShader(rect),
    );
    // lengkung kecil di bawah logo
    final small = Path()
      ..moveTo(0, s.height)
      ..cubicTo(
        s.width * .08,
        s.height * .55,
        s.width * .16,
        s.height * .95,
        s.width * .26,
        s.height * .6,
      )
      ..lineTo(s.width * .26, s.height)
      ..close();
    canvas.drawPath(
      small,
      Paint()..color = const Color(0xFF3FA9FF).withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Latar kartu konten: gelombang biru muda di bawah.
class WaveBackground extends StatelessWidget {
  const WaveBackground({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(child: CustomPaint(painter: _WavePainter()));
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final back = Path()
      ..moveTo(0, h * .9)
      ..cubicTo(w * .3, h * .74, w * .55, h * 1.02, w, h * .6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      back,
      Paint()..color = const Color(0xFFCFE2FF).withValues(alpha: .55),
    );

    final mid = Path()
      ..moveTo(0, h * .95)
      ..cubicTo(w * .35, h * .84, w * .6, h * 1.0, w, h * .74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      mid,
      Paint()..color = const Color(0xFFB4D2FF).withValues(alpha: .6),
    );

    final front = Path()
      ..moveTo(0, h * .985)
      ..cubicTo(w * .4, h * .92, w * .7, h * 1.02, w, h * .9)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      front,
      Paint()..color = Colors.white.withValues(alpha: .55),
    );

    // garis tipis halus
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .6);
    for (var i = 0; i < 6; i++) {
      final dy = i * 5.0;
      canvas.drawPath(
        Path()
          ..moveTo(0, h * .88 + dy)
          ..cubicTo(
            w * .3,
            h * .72 + dy,
            w * .55,
            h * 1.0 + dy,
            w,
            h * .58 + dy,
          ),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Titik-titik dekoratif.
class DotGrid extends StatelessWidget {
  final int cols;
  final int rows;
  const DotGrid({super.key, this.cols = 8, this.rows = 5});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(cols * 17.0, rows * 17.0),
    painter: _DotPainter(cols, rows),
  );
}

class _DotPainter extends CustomPainter {
  final int cols, rows;
  _DotPainter(this.cols, this.rows);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = const Color(0xFFBBD4F7);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(Offset(c * 17.0 + 3, r * 17.0 + 3), 2, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Kartu putih membulat dengan lengkung biru muda di sudut kanan bawah.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool wave;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.wave = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.softBorder),
        boxShadow: Brand.softShadow(.10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (wave)
            const Positioned.fill(
              child: CustomPaint(painter: _CornerWavePainter()),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class _CornerWavePainter extends CustomPainter {
  const _CornerWavePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * .45, h)
        ..cubicTo(w * .65, h * .95, w * .8, h * .75, w, h * .45)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xFFD3E4FF).withValues(alpha: .7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * .6, h)
        ..cubicTo(w * .75, h * .98, w * .9, h * .85, w, h * .7)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xFFB9D4FF).withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Kotak ikon berlatar biru muda (dipakai di kartu ringkasan).
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final Color background;
  const IconTile(
    this.icon, {
    super.key,
    this.size = 80,
    this.color = Brand.blue,
    this.background = const Color(0xFFDCEAFF),
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(size * .24),
    ),
    child: Icon(icon, size: size * .5, color: color),
  );
}

/// Latar halaman konten: biru sangat muda + gelombang di bawah.
class AppBackdrop extends StatelessWidget {
  final Widget child;
  const AppBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEAF3FF), Color(0xFFF6FAFF)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: WaveBackground()),
          child,
        ],
      ),
    );
  }
}

/// Latar sidebar: gradasi navy -> biru dengan lengkung cahaya di bawah logo.
class SidebarBackground extends StatelessWidget {
  final Widget child;
  const SidebarBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SidebarPainter(), child: child);
}

class _SidebarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF06245E), Color(0xFF0A3A9E), Color(0xFF0E52C8)],
        ).createShader(rect),
    );
    // lengkung cahaya di bawah area logo
    final swoosh = Path()
      ..moveTo(0, 96)
      ..cubicTo(s.width * .3, 130, s.width * .65, 100, s.width, 118)
      ..lineTo(s.width, 60)
      ..cubicTo(s.width * .7, 90, s.width * .35, 60, 0, 70)
      ..close();
    canvas.drawPath(
      swoosh,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x003FA9FF), Color(0xCC2FC4FF)],
        ).createShader(Rect.fromLTWH(0, 60, s.width, 70)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
