import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../admin/admin_events_page.dart';
import '../admin/org_profile_page.dart';
import '../auth/account_page.dart';
import '../common/notifications_page.dart';
import '../super_admin/all_events_page.dart';
import '../super_admin/approvals_page.dart';
import '../super_admin/dashboard_page.dart';
import '../super_admin/moderation_page.dart';
import '../super_admin/orgs_page.dart';
import '../user/events_page.dart';
import '../user/profile_page.dart';
import '../user/saved_page.dart';

typedef ShellTab = ({String label, IconData icon, Widget page});

class _Shell extends ConsumerStatefulWidget {
  final String title;
  final Profile me;
  final bool hasAccountPage;
  final List<ShellTab> tabs;
  const _Shell(this.title, this.me, this.tabs, {this.hasAccountPage = false});
  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  int _i = 0, _unread = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _refreshUnread());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshUnread() async {
    try {
      final n = await Api.unreadCount();
      if (mounted) setState(() => _unread = n);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title), actions: [
          IconButton(
            tooltip: 'Notifikasi',
            icon: Badge(isLabelVisible: _unread > 0, label: Text('$_unread'), child: const Icon(Icons.notifications_outlined)),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
              _refreshUnread();
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'account') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me)));
              } else {
                ref.read(authRepoProvider).signOut();
              }
            },
            itemBuilder: (_) => [
              if (widget.hasAccountPage) const PopupMenuItem(value: 'account', child: Text('Akun login')),
              const PopupMenuItem(value: 'logout', child: Text('Keluar')),
            ],
          ),
        ]),
        body: IndexedStack(index: _i, children: [for (final t in widget.tabs) t.page]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          destinations: [for (final t in widget.tabs) NavigationDestination(icon: Icon(t.icon), label: t.label)],
        ),
      );
}

class UserShell extends StatelessWidget {
  final Profile me;
  const UserShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora', me, [
        (label: 'Beranda', icon: Icons.event, page: EventsPage(me: me)),
        (label: 'Tersimpan', icon: Icons.bookmark, page: SavedPage(me: me)),
        (label: 'Profil', icon: Icons.person, page: ProfilePage(me: me)),
      ]);
}

class AdminShell extends StatelessWidget {
  final Profile me;
  const AdminShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora Penyelenggara', me, hasAccountPage: true, [
        (label: 'Event Saya', icon: Icons.list_alt, page: AdminEventsPage(me: me)),
        (label: 'Organisasi', icon: Icons.groups, page: OrgProfilePage(me: me)),
      ]);
}

class SuperAdminShell extends StatelessWidget {
  final Profile me;
  const SuperAdminShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora Super Admin', me, hasAccountPage: true, [
        (label: 'Dashboard', icon: Icons.dashboard, page: const DashboardPage()),
        (label: 'Event', icon: Icons.event, page: AllEventsPage(me: me)),
        (label: 'Persetujuan', icon: Icons.fact_check, page: ApprovalsPage(me: me)),
        (label: 'Moderasi', icon: Icons.flag, page: ModerationPage(me: me)),
        (label: 'Organisasi', icon: Icons.groups, page: const OrgsPage()),
      ]);
}
