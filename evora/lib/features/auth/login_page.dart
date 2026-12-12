import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/auth_repository.dart';
import '../super_admin/super_admin_ui.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _register = false, _loading = false, _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  void _setMode(bool register) {
    if (_loading || _register == register) return;
    HapticFeedback.selectionClick();
    _form.currentState?.reset();
    setState(() => _register = register);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final repo = ref.read(authRepoProvider);
    try {
      if (_register) {
        final needsConfirm = await repo.signUp(_email.text, _pass.text, _name.text);
        if (needsConfirm && mounted) {
          toast(context, 'Akun dibuat. Cek email untuk verifikasi, lalu masuk.');
          setState(() => _register = false);
        }
      } else {
        await repo.signInWithPassword(_email.text, _pass.text);
      }
    } catch (e) {
      var m = errMsg(e);
      if (m.contains('Invalid login credentials')) m = 'Email atau password salah';
      if (m.contains('already registered')) m = 'Email sudah terdaftar, silakan masuk';
      if (mounted) toast(context, m, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _inputDeco(String label, IconData icon, {Widget? suffixIcon}) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: SaColors.muted, fontSize: 14, fontWeight: FontWeight.w500),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error) ? SaColors.crimson : SaColors.navyAnchor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        errorStyle: const TextStyle(color: SaColors.crimson, fontSize: 12, fontWeight: FontWeight.w600),
        filled: true,
        fillColor: const Color(0xFFF2F5FB),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        prefixIcon: Icon(icon, size: 20, color: SaColors.muted),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: SaColors.navyAnchor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.5),
        ),
      );

  Widget _header() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: SaColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2B3256C2),
                  blurRadius: 26,
                  spreadRadius: -4,
                  offset: Offset(0, 12),
                ),
                BoxShadow(
                  color: Color(0x0D161E2E),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: SizedBox(
                height: 46,
                width: 66,
                child: OverflowBox(
                  maxHeight: 118,
                  maxWidth: 118,
                  child: Image.asset(
                    'assets/images/logo_evora.png',
                    height: 118,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.event_available_rounded,
                      color: SaColors.navyAnchor,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Evora',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: SaColors.ink,
              letterSpacing: -0.9,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Portal event & donasi kampus',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: SaColors.muted,
            ),
          ),
        ],
      );

  Widget _modeSwitcher() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE9EFF9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            for (final item in const [(false, 'Masuk'), (true, 'Daftar')])
              Expanded(
                child: GestureDetector(
                  onTap: () => _setMode(item.$1),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _register == item.$1 ? SaColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _register == item.$1
                          ? const [
                              BoxShadow(
                                color: Color(0x16161E2E),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      item.$2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: _register == item.$1 ? FontWeight.w700 : FontWeight.w600,
                        color: _register == item.$1 ? SaColors.navyAnchor : SaColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _submitButton() => Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: _loading
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [SaColors.navyDeep, SaColors.navyAnchor, Color(0xFF4E79EC)],
                ),
          color: _loading ? SaColors.border : null,
          boxShadow: _loading
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x3D3256C2),
                    blurRadius: 18,
                    spreadRadius: -2,
                    offset: Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _loading ? null : _submit,
            child: Center(
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: SaColors.surface),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _register ? 'Buat Akun' : 'Masuk',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: SaColors.surface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18, color: SaColors.surface),
                      ],
                    ),
            ),
          ),
        ),
      );

  Widget _formCard() => Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
        decoration: BoxDecoration(
          color: const Color(0xF5FFFFFF),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x16161E2E),
              blurRadius: 34,
              spreadRadius: -6,
              offset: Offset(0, 14),
            ),
            BoxShadow(
              color: Color(0x103256C2),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _modeSwitcher(),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Align(
                  key: ValueKey(_register),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _register ? 'Lengkapi data untuk mendaftar' : 'Selamat datang kembali',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: SaColors.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_register) ...[
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDeco('Nama lengkap', Icons.person_outline_rounded),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDeco('Email', Icons.mail_outline_rounded),
                      validator: (v) {
                        final s = v?.trim() ?? '';
                        if (s.isEmpty) return 'Wajib diisi';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Format email tidak valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      textInputAction: _register ? TextInputAction.next : TextInputAction.done,
                      onFieldSubmitted: _register ? null : (_) => _submit(),
                      decoration: _inputDeco(
                        'Password',
                        Icons.lock_outline_rounded,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 20,
                            color: SaColors.muted,
                          ),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Wajib diisi';
                        if (v.length < 8) return 'Minimal 8 karakter';
                        return null;
                      },
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pass2,
                        obscureText: _hide,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: _inputDeco('Ulangi password', Icons.lock_outline_rounded),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Wajib diisi';
                          if (v != _pass.text) return 'Password tidak cocok';
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _submitButton(),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFEEF3FB),
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _MeshAuroraPainter()),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: saScrollPhysics,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - value)),
                          child: child,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _header(),
                          const SizedBox(height: 24),
                          _formCard(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Latar mesh aurora + ombak berlapis + aksen orbit bintang yang terinspirasi dari logo EVORA.
class _MeshAuroraPainter extends CustomPainter {
  const _MeshAuroraPainter();

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final p = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pendaran aurora lembut di latar belakang
    canvas.drawCircle(
      Offset(w * 0.88, h * 0.14),
      w * 0.65,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x303256C2), Color(0x003256C2)],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.88, h * 0.14), radius: w * 0.65)),
    );
    canvas.drawCircle(
      Offset(w * 0.12, h * 0.82),
      w * 0.58,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x285C85F2), Color(0x005C85F2)],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.12, h * 0.82), radius: w * 0.58)),
    );

    // 2. Ombak berlapis di bagian atas (mengalir lembut dari kiri atas ke kanan)
    final topWaveBack = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.12)
      ..cubicTo(w * 0.72, h * 0.21, w * 0.34, h * 0.06, 0, h * 0.22)
      ..close();
    canvas.drawPath(
      topWaveBack,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x382643A3), Color(0x225C85F2)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.25)),
    );

    final topWaveFront = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.78, 0)
      ..cubicTo(w * 0.52, h * 0.14, w * 0.28, h * 0.09, 0, h * 0.17)
      ..close();
    canvas.drawPath(
      topWaveFront,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x523256C2), Color(0x245C85F2)],
        ).createShader(Rect.fromLTWH(0, 0, w * 0.8, h * 0.2)),
    );

    // Garis orbit tipis di atas
    final topOrbit = Path()
      ..moveTo(0, h * 0.24)
      ..cubicTo(w * 0.32, h * 0.11, w * 0.70, h * 0.23, w, h * 0.135);
    canvas.drawPath(
      topOrbit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x363256C2),
    );

    // 3. Ombak berlapis di bagian bawah (mengalir lembut dari kanan bawah ke kiri)
    final botWaveBack = Path()
      ..moveTo(0, h)
      ..lineTo(w, h)
      ..lineTo(w, h * 0.76)
      ..cubicTo(w * 0.68, h * 0.88, w * 0.32, h * 0.79, 0, h * 0.90)
      ..close();
    canvas.drawPath(
      botWaveBack,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x205C85F2), Color(0x403256C2)],
        ).createShader(Rect.fromLTWH(0, h * 0.75, w, h * 0.25)),
    );

    final botWaveFront = Path()
      ..moveTo(w * 0.18, h)
      ..lineTo(w, h)
      ..lineTo(w, h * 0.82)
      ..cubicTo(w * 0.72, h * 0.92, w * 0.44, h * 0.88, w * 0.18, h)
      ..close();
    canvas.drawPath(
      botWaveFront,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: [Color(0x2C5C85F2), Color(0x522643A3)],
        ).createShader(Rect.fromLTWH(w * 0.18, h * 0.8, w * 0.82, h * 0.2)),
    );

    // Garis orbit tipis di bawah
    final botOrbit = Path()
      ..moveTo(0, h * 0.88)
      ..cubicTo(w * 0.34, h * 0.76, w * 0.68, h * 0.87, w, h * 0.735);
    canvas.drawPath(
      botOrbit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x363256C2),
    );

    // 4. Aksen bintang 4-sisi halus khas logo EVORA
    _drawSparkle(canvas, Offset(w * 0.84, h * 0.18), 11, const Color(0x553256C2));
    _drawSparkle(canvas, Offset(w * 0.14, h * 0.26), 7, const Color(0x455C85F2));
    _drawSparkle(canvas, Offset(w * 0.16, h * 0.80), 9, const Color(0x4D3256C2));
    _drawSparkle(canvas, Offset(w * 0.86, h * 0.72), 6.5, const Color(0x420EA5A4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
