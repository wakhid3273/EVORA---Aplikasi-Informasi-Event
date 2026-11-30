import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late Future<List<AppNotif>> _f = Api.fetchNotifs();
  void _reload() => setState(() { _f = Api.fetchNotifs(); });

  IconData _icon(String t) => switch (t) {
        'org_approved' => Icons.verified,
        'org_rejected' => Icons.cancel,
        'event_approved' => Icons.check_circle,
        'event_rejected' => Icons.highlight_off,
        _ => Icons.notifications
      };

  Future<void> _credentials(AppNotif n) async {
    final email = n.data['email'] as String;
    final pass = n.data['password'] as String;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Akun Penyelenggara'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Salin sekarang. Password hanya ditampilkan SEKALI lalu dihapus dari sistem.',
              style: TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          _copyRow(ctx, 'Email', email),
          _copyRow(ctx, 'Password', pass),
          const SizedBox(height: 8),
          const Text('Keluar dari akun ini, masuk dengan email & password di atas, lalu ganti password.', style: TextStyle(fontSize: 12)),
        ]),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Saya sudah menyalin'))],
      ),
    );
  }

  Widget _copyRow(BuildContext ctx, String l, String v) => Row(children: [
        Expanded(child: SelectableText('$l: $v')),
        IconButton(
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: v));
              toast(ctx, '$l disalin');
            }),
      ]);

  Future<void> _open(AppNotif n) async {
    try {
      if (n.type == 'org_approved' && n.data['password'] != null) await _credentials(n);
      if (n.readAt == null || n.data['password'] != null) await Api.markRead(n.id);
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifikasi')),
        body: AsyncView<List<AppNotif>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? const EmptyState(icon: Icons.notifications_none, text: 'Belum ada notifikasi')
              : RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _f;
                  },
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (c, i) {
                      final n = list[i];
                      final unread = n.readAt == null;
                      return ListTile(
                        leading: Icon(_icon(n.type), color: unread ? Theme.of(c).colorScheme.primary : Colors.grey),
                        title: Text(n.title, style: TextStyle(fontWeight: unread ? FontWeight.bold : FontWeight.normal)),
                        subtitle: Text('${n.body ?? ''}\n${fmtDate(n.createdAt)}'),
                        isThreeLine: true,
                        trailing: n.data['password'] != null ? const Icon(Icons.key) : null,
                        onTap: () => _open(n),
                      );
                    },
                  ),
                ),
        ),
      );
}
