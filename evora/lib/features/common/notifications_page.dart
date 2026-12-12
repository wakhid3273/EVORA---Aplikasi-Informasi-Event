import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late Future<List<AppNotif>> _f = Api.fetchNotifs();
  String _filter = 'all';

  void _reload() => setState(() {
        _f = Api.fetchNotifs();
      });

  IconData _icon(String t) => switch (t) {
        'org_approved' => Icons.verified_rounded,
        'org_rejected' => Icons.cancel_rounded,
        'event_approved' => Icons.check_circle_rounded,
        'event_rejected' => Icons.highlight_off_rounded,
        _ => Icons.notifications_rounded,
      };

  (Color, Color) _iconColors(String t, bool unread) => switch (t) {
        'org_approved' || 'event_approved' => (SaColors.emerald, SaColors.emeraldBg),
        'org_rejected' || 'event_rejected' => (SaColors.crimson, SaColors.crimsonBg),
        _ => unread ? (SaColors.navyAnchor, SaColors.softBlue) : (SaColors.muted, SaColors.canvas),
      };

  Future<void> _credentials(AppNotif n) async {
    final email = n.data['email'] as String;
    final pass = n.data['password'] as String;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Akun Penyelenggara', style: TextStyle(fontWeight: FontWeight.w800, color: SaColors.ink)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SaColors.crimsonBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Salin sekarang. Password hanya ditampilkan SEKALI lalu dihapus dari sistem.',
                  style: TextStyle(color: SaColors.crimson, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),
              _copyRow(ctx, 'Email', email),
              const SizedBox(height: 8),
              _copyRow(ctx, 'Password', pass),
              const SizedBox(height: 12),
              const Text(
                'Keluar dari akun ini, masuk dengan email & password di atas, lalu ganti password.',
                style: TextStyle(fontSize: 12, color: SaColors.muted),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: SaColors.navyAnchor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Saya sudah menyalin', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _copyRow(BuildContext ctx, String l, String v) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: SaColors.canvas,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SaColors.muted)),
                  SelectableText(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: SaColors.ink)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18, color: SaColors.navyAnchor),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: v));
                toast(ctx, '$l disalin');
              },
            ),
          ],
        ),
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
        backgroundColor: SaColors.canvas,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Row(
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: SaColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0x14161E2E), blurRadius: 10, offset: Offset(0, 3)),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Kembali',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: SaColors.ink),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Notifikasi',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: SaColors.ink,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: EvoraContainer(
                maxWidth: 720,
                child: RefreshIndicator(
                  color: SaColors.navyAnchor,
                  onRefresh: () async {
                    _reload();
                    await _f;
                  },
                  child: AsyncView<List<AppNotif>>(
                    future: _f,
                    onRetry: _reload,
                    builder: (c, list) {
                      final unreadCount = list.where((n) => n.readAt == null).length;
                      final filtered = _filter == 'unread' ? list.where((n) => n.readAt == null).toList() : list;

                      return ListView(
                        physics: saScrollPhysics,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        children: [
                          if (list.isNotEmpty) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: SaFilterChips(
                                    selected: _filter,
                                    onSelected: (v) => setState(() => _filter = v),
                                    items: [
                                      (value: 'all', label: 'Semua', count: list.length),
                                      (value: 'unread', label: 'Belum Dibaca', count: unreadCount),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (filtered.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 72),
                              child: EmptyState(
                                icon: Icons.notifications_none_rounded,
                                text: list.isEmpty ? 'Belum ada notifikasi' : 'Tidak ada notifikasi yang belum dibaca',
                              ),
                            )
                          else
                            for (final n in filtered) _buildNotifCard(n),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildNotifCard(AppNotif n) {
    final unread = n.readAt == null;
    final (icFg, icBg) = _iconColors(n.type, unread);
    return SaBentoCard(
      radius: 22,
      margin: const EdgeInsets.only(bottom: 12),
      color: unread ? SaColors.surface : SaColors.surface.withValues(alpha: .85),
      borderColor: unread ? SaColors.navyAnchor.withValues(alpha: .28) : null,
      onTap: () => _open(n),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: icBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_icon(n.type), size: 20, color: icFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                          color: SaColors.ink,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: SaColors.navyAnchor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                if (n.body != null && n.body!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(n.body!, style: const TextStyle(fontSize: 13, color: SaColors.ink, height: 1.4)),
                ],
                const SizedBox(height: 6),
                Text(
                  fmtDate(n.createdAt),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: SaColors.muted),
                ),
              ],
            ),
          ),
          if (n.data['password'] != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: SaColors.softBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.key_rounded, size: 16, color: SaColors.navyAnchor),
            ),
          ],
        ],
      ),
    );
  }
}
