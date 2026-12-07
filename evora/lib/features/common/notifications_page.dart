import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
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
  void _reload() => setState(() {
        _f = Api.fetchNotifs();
      });

  IconData _icon(String t) => switch (t) {
        'org_approved' => Icons.verified_outlined,
        'org_rejected' => Icons.cancel_outlined,
        'event_approved' => Icons.check_circle_outline_rounded,
        'event_rejected' => Icons.highlight_off_rounded,
        _ => Icons.notifications_outlined
      };

  Future<void> _credentials(AppNotif n) async {
    final email = n.data['email'] as String;
    final pass = n.data['password'] as String;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Akun Penyelenggara'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: EvoraColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Salin sekarang. Password hanya ditampilkan SEKALI lalu dihapus dari sistem.',
                style: TextStyle(color: EvoraColors.danger, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 14),
            _copyRow(ctx, 'Email', email),
            const SizedBox(height: 8),
            _copyRow(ctx, 'Password', pass),
            const SizedBox(height: 12),
            const Text(
              'Keluar dari akun ini, masuk dengan email & password di atas, lalu ganti password.',
              style: TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
            ),
          ]),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Saya sudah menyalin'))],
      ),
    );
  }

  Widget _copyRow(BuildContext ctx, String l, String v) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: EvoraColors.lightBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: EvoraColors.border),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l, style: const TextStyle(fontSize: 11, color: EvoraColors.secondaryText)),
              SelectableText(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: EvoraColors.mainText)),
            ]),
          ),
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18, color: EvoraColors.primaryBlue),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: v));
              toast(ctx, '$l disalin');
            },
          ),
        ]),
      );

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
        body: EvoraContainer(
          maxWidth: 720,
          child: AsyncView<List<AppNotif>>(
            future: _f,
            onRetry: _reload,
            builder: (c, list) => list.isEmpty
                ? const EmptyState(icon: Icons.notifications_none_rounded, text: 'Belum ada notifikasi')
                : RefreshIndicator(
                    color: EvoraColors.primaryBlue,
                    onRefresh: () async {
                      _reload();
                      await _f;
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      itemBuilder: (c, i) {
                        final n = list[i];
                        final unread = n.readAt == null;
                        return EvoraCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          color: unread ? EvoraColors.softBlue.withValues(alpha: .28) : EvoraColors.white,
                          borderColor: unread ? EvoraColors.primaryBlue.withValues(alpha: .35) : EvoraColors.border,
                          onTap: () => _open(n),
                          padding: const EdgeInsets.all(16),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: unread ? EvoraColors.softBlue : EvoraColors.lightBackground,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _icon(n.type),
                                size: 20,
                                color: unread ? EvoraColors.primaryNavy : EvoraColors.secondaryText,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                                        color: EvoraColors.mainText,
                                      ),
                                    ),
                                  ),
                                  if (unread)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: EvoraColors.primaryBlue,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ]),
                                if (n.body != null && n.body!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(n.body!, style: const TextStyle(fontSize: 13.5, color: EvoraColors.mainText)),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  fmtDate(n.createdAt),
                                  style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
                                ),
                              ]),
                            ),
                            if (n.data['password'] != null) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.key_rounded, size: 18, color: EvoraColors.primaryBlue),
                            ],
                          ]),
                        );
                      },
                    ),
                  ),
          ),
        ),
      );
}
