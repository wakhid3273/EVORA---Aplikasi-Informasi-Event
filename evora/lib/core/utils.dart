import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

SupabaseClient get sb => Supabase.instance.client;

/// Semua waktu disimpan UTC di database, ditampilkan & diinput dalam WIB (UTC+7).
DateTime toWib(DateTime d) => d.toUtc().add(const Duration(hours: 7));
DateTime wibToUtc(DateTime w) => DateTime.utc(w.year, w.month, w.day, w.hour - 7, w.minute);
String fmtDate(DateTime d) => '${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(toWib(d))} WIB';
String fmtDay(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(toWib(d));
String fmtRupiah(num n) =>
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(n);

bool _looksLikeError(String m) {
  final s = m.toLowerCase();
  const hints = [
    'gagal',
    'error',
    'salah',
    'wajib',
    'minimal',
    'harus',
    'tidak valid',
    'tidak cocok',
    'tidak sama',
    'tidak ada perubahan',
    'ditolak',
    'exception',
    'failed',
    'invalid',
    'maksimal',
    'sudah terdaftar',
    'masih memiliki',
    'masih ada pengajuan',
  ];
  return hints.any(s.contains);
}

void toast(BuildContext c, String m, {bool? isError}) {
  final err = isError ?? _looksLikeError(m);
  final bg = err ? const Color(0xFFE11D48) : const Color(0xFF10B981);
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              err ? Icons.error_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                m,
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
}

String errMsg(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) return e.message;
  if (e is FunctionException) {
    final d = e.details;
    if (d is Map && d['error'] != null) return '${d['error']}';
    return '${d ?? e.reasonPhrase}';
  }
  return e.toString().replaceFirst('Exception: ', '');
}

String? nz(String s) => s.trim().isEmpty ? null : s.trim();

Future<bool> confirm(BuildContext c, String title, String msg) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya')),
      ],
    ),
  );
  return r ?? false;
}

/// Mengembalikan null jika dibatalkan, '' jika dikosongkan.
Future<String?> askText(BuildContext c, String title, String label,
    {String? initial, bool multiline = false, String okText = 'Kirim', bool obscure = false}) async {
  final ctrl = TextEditingController(text: initial);
  final r = await showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: obscure,
          maxLines: obscure ? 1 : (multiline ? 3 : 1),
          decoration: InputDecoration(labelText: label),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: Text(okText)),
      ],
    ),
  );
  return r;
}

Future<void> openUrl(String url) async {
  final u = Uri.parse(url.startsWith('http') ? url : 'https://$url');
  await launchUrl(u, mode: LaunchMode.externalApplication);
}

String _intlPhone(String p) {
  var d = p.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) d = '62${d.substring(1)}';
  return d;
}

Future<void> callPhone(String p) => launchUrl(Uri.parse('tel:${p.replaceAll(' ', '')}'));
Future<void> openWhatsapp(String p, {String? text}) => launchUrl(
    Uri.parse('https://wa.me/${_intlPhone(p)}${text == null ? '' : '?text=${Uri.encodeComponent(text)}'}'),
    mode: LaunchMode.externalApplication);
