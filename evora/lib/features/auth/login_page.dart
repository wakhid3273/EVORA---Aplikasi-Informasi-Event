import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/auth_repository.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  static const _navy = Color(0xFF243B70);
  static const _primaryBlue = Color(0xFF4169E1);
  static const _softBlue = Color(0xFFDCE7FF);
  static const _background = Color(0xFFF7F8FD);
  static const _white = Color(0xFFFFFFFF);
  static const _mainText = Color(0xFF1E293B);
  static const _secondaryText = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _errorRed = Color(0xFFDC2626);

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
      if (mounted) toast(context, m);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _inputDeco(String label, IconData icon, {Widget? suffixIcon}) => InputDecoration(
        labelText: label,
        labelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error) ? _errorRed : _secondaryText,
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
          ),
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error) ? _errorRed : _primaryBlue,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        errorStyle: const TextStyle(color: _errorRed, fontSize: 12, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: _white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Icon(icon, size: 20),
        ),
        prefixIconColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.error)
              ? _errorRed
              : (states.contains(WidgetState.focused) ? _primaryBlue : _secondaryText),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 24),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _primaryBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorRed, width: 1.6),
        ),
      );

  Widget _header() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 92,
            width: 140,
            child: OverflowBox(
              maxHeight: 210,
              maxWidth: 210,
              child: Image.asset(
                'assets/images/logo_evora.png',
                height: 210,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _softBlue,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.event_available_rounded, color: _navy, size: 36),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Evora',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: _navy,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Info kegiatan & donasi kampus',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: _secondaryText,
              height: 1.35,
            ),
          ),
        ],
      );

  Widget _submitButton() {
    final disabled = _loading;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: disabled
            ? null
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [_navy, Color(0xFF2D4D94)],
              ),
        color: disabled ? _border : null,
        boxShadow: disabled
            ? null
            : const [
                BoxShadow(
                  color: Color(0x2E243B70),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : _submit,
          child: SizedBox(
            height: 50,
            child: Center(
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _white),
                    )
                  : Text(
                      _register ? 'Daftar' : 'Masuk',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: disabled ? _secondaryText : _white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _switchLink() => Center(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _loading ? null : () => setState(() => _register = !_register),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 13.5, color: _secondaryText),
                children: [
                  TextSpan(
                    text: _register ? 'Sudah punya akun? ' : 'Belum punya akun? ',
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                  TextSpan(
                    text: _register ? 'Masuk' : 'Daftar',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: _primaryBlue),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

  Widget _formCard() => Container(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _border.withValues(alpha: .75), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12243B70),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _register ? 'Buat Akun Baru' : 'Selamat Datang',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _mainText,
                  letterSpacing: -0.3,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _register
                    ? 'Daftar untuk mengikuti event dan donasi kampus'
                    : 'Masuk untuk mengakses informasi event kampus',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: _secondaryText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              if (_register) ...[
                TextFormField(
                  controller: _name,
                  decoration: _inputDeco('Nama', Icons.person_outline_rounded),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDeco('Email', Icons.mail_outline_rounded),
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return 'Wajib diisi';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                decoration: _inputDeco(
                  'Password',
                  Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: _secondaryText,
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
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pass2,
                  obscureText: _hide,
                  decoration: _inputDeco(
                    'Ulangi password',
                    Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20,
                        color: _secondaryText,
                      ),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Wajib diisi';
                    if (v != _pass.text) return 'Password tidak cocok';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 22),
              _submitButton(),
              const SizedBox(height: 14),
              _switchLink(),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _background,
        body: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _AuthBackgroundPainter()),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 410),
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
          ],
        ),
      );
}

class _AuthBackgroundPainter extends CustomPainter {
  const _AuthBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle soft glow behind main content
    final glowPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFFFFF), Color(0x00F7F8FD)],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.5, h * 0.45), radius: w * 0.8));
    canvas.drawCircle(Offset(w * 0.5, h * 0.45), w * 0.8, glowPaint);

    // Top-left curved wave 1 (larger soft blue)
    final topWave1 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.52, 0)
      ..quadraticBezierTo(w * 0.34, h * 0.14, 0, h * 0.19)
      ..close();
    canvas.drawPath(
      topWave1,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x454169E1), Color(0x28DCE7FF)],
        ).createShader(Rect.fromLTWH(0, 0, w * 0.55, h * 0.22)),
    );

    // Top-left curved wave 2 (inner accent)
    final topWave2 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.34, 0)
      ..quadraticBezierTo(w * 0.22, h * 0.095, 0, h * 0.13)
      ..close();
    canvas.drawPath(
      topWave2,
      Paint()..color = const Color(0x384169E1),
    );

    // Top-left delicate curved line
    final topLine = Path()
      ..moveTo(w * 0.62, 0)
      ..quadraticBezierTo(w * 0.38, h * 0.15, 0, h * 0.21);
    canvas.drawPath(
      topLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x354169E1),
    );

    // Bottom-right curved wave 1 (larger soft blue)
    final botWave1 = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.35, h)
      ..quadraticBezierTo(w * 0.62, h * 0.85, w, h * 0.77)
      ..close();
    canvas.drawPath(
      botWave1,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x2CDCE7FF), Color(0x4D4169E1)],
        ).createShader(Rect.fromLTWH(w * 0.35, h * 0.75, w * 0.65, h * 0.25)),
    );

    // Bottom-right curved wave 2 (inner accent)
    final botWave2 = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.56, h)
      ..quadraticBezierTo(w * 0.76, h * 0.89, w, h * 0.84)
      ..close();
    canvas.drawPath(
      botWave2,
      Paint()..color = const Color(0x384169E1),
    );

    // Bottom-right delicate curved line
    final botLine = Path()
      ..moveTo(w * 0.24, h)
      ..quadraticBezierTo(w * 0.54, h * 0.83, w, h * 0.74);
    canvas.drawPath(
      botLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x354169E1),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
