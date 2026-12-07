import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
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

  Future<void> _openNotifs() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
    _refreshUnread();
  }

  Widget _notifButton() => IconButton(
        tooltip: 'Notifikasi',
        icon: Badge(
          isLabelVisible: _unread > 0,
          backgroundColor: EvoraColors.primaryBlue,
          label: Text('$_unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
          child: const Icon(Icons.notifications_outlined),
        ),
        onPressed: _openNotifs,
      );

  Widget _menuButton() => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded),
        onSelected: (v) {
          if (v == 'account') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me)));
          } else {
            ref.read(authRepoProvider).signOut();
          }
        },
        itemBuilder: (_) => [
          if (widget.hasAccountPage)
            const PopupMenuItem(
              value: 'account',
              child: Row(children: [
                Icon(Icons.manage_accounts_outlined, size: 18, color: EvoraColors.mainText),
                SizedBox(width: 10),
                Text('Akun login'),
              ]),
            ),
          const PopupMenuItem(
            value: 'logout',
            child: Row(children: [
              Icon(Icons.logout_rounded, size: 18, color: EvoraColors.danger),
              SizedBox(width: 10),
              Text('Keluar', style: TextStyle(color: EvoraColors.danger)),
            ]),
          ),
        ],
      );

  Widget _logoMark({double visibleHeight = 30}) {
    // logo_evora.png is 1254x1254 with ~38.6% vertical graphic content (700x484).
    final assetSize = visibleHeight / 0.386;
    final boxWidth = visibleHeight * (700 / 484);
    return SizedBox(
      height: visibleHeight,
      width: boxWidth,
      child: OverflowBox(
        maxHeight: assetSize,
        maxWidth: assetSize,
        child: Image.asset(
          'assets/images/logo_evora.png',
          height: assetSize,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.event_available_rounded,
            color: EvoraColors.primaryNavy,
            size: visibleHeight,
          ),
        ),
      ),
    );
  }

  Widget _sidebar(BuildContext context, {required bool extended}) => Container(
        width: extended ? 240 : 76,
        decoration: const BoxDecoration(
          color: EvoraColors.white,
          border: Border(right: BorderSide(color: EvoraColors.border)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: extended ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: extended ? 20 : 12, vertical: 18),
                child: Row(
                  mainAxisAlignment: extended ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    _logoMark(visibleHeight: 30),
                    if (extended) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: EvoraColors.primaryNavy,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: extended ? 12 : 10),
                  children: [
                    for (var idx = 0; idx < widget.tabs.length; idx++) ...[
                      _SidebarItem(
                        icon: widget.tabs[idx].icon,
                        label: widget.tabs[idx].label,
                        selected: _i == idx,
                        extended: extended,
                        onTap: () => setState(() => _i = idx),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: EdgeInsets.all(extended ? 12 : 10),
                child: Column(
                  crossAxisAlignment: extended ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                  children: [
                    if (widget.hasAccountPage) ...[
                      _SidebarItem(
                        icon: Icons.manage_accounts_outlined,
                        label: 'Akun login',
                        selected: false,
                        extended: extended,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me))),
                      ),
                      const SizedBox(height: 4),
                    ],
                    _SidebarItem(
                      icon: Icons.logout_rounded,
                      label: 'Keluar',
                      selected: false,
                      extended: extended,
                      danger: true,
                      onTap: () => ref.read(authRepoProvider).signOut(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          final isDesktop = constraints.maxWidth >= 1040;

          if (isWide) {
            return Scaffold(
              body: Row(
                children: [
                  _sidebar(context, extended: isDesktop),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 64,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: const BoxDecoration(
                            color: EvoraColors.white,
                            border: Border(bottom: BorderSide(color: EvoraColors.border)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                widget.tabs[_i].label,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: EvoraColors.mainText,
                                ),
                              ),
                              const Spacer(),
                              _notifButton(),
                              if (widget.hasAccountPage) ...[
                                const SizedBox(width: 4),
                                _menuButton(),
                              ],
                            ],
                          ),
                        ),
                        Expanded(
                          child: IndexedStack(index: _i, children: [for (final t in widget.tabs) t.page]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: 16,
              title: Row(children: [
                _logoMark(visibleHeight: 30),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    widget.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: EvoraColors.primaryNavy,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ]),
              actions: [
                _notifButton(),
                if (widget.hasAccountPage) _menuButton() else const SizedBox(width: 6),
              ],
            ),
            body: IndexedStack(index: _i, children: [for (final t in widget.tabs) t.page]),
            bottomNavigationBar: Container(
              decoration: const BoxDecoration(
                color: EvoraColors.white,
                border: Border(top: BorderSide(color: EvoraColors.border)),
              ),
              child: NavigationBar(
                selectedIndex: _i,
                onDestinationSelected: (v) => setState(() => _i = v),
                destinations: [
                  for (final t in widget.tabs) NavigationDestination(icon: Icon(t.icon), label: t.label),
                ],
              ),
            ),
          );
        },
      );
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool extended;
  final bool danger;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.extended,
    this.danger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = danger
        ? EvoraColors.danger
        : (selected ? EvoraColors.primaryNavy : EvoraColors.secondaryText);
    return Tooltip(
      message: extended ? '' : label,
      child: Material(
        color: selected ? EvoraColors.softBlue : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: extended ? 14 : 12, vertical: 11),
            child: Row(
              mainAxisAlignment: extended ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: fg),
                if (extended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class UserShell extends StatelessWidget {
  final Profile me;
  const UserShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora', me, [
        (label: 'Beranda', icon: Icons.event_outlined, page: EventsPage(me: me)),
        (label: 'Tersimpan', icon: Icons.bookmark_border_rounded, page: SavedPage(me: me)),
        (label: 'Profil', icon: Icons.person_outline_rounded, page: ProfilePage(me: me)),
      ]);
}

class AdminShell extends StatelessWidget {
  final Profile me;
  const AdminShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora Penyelenggara', me, hasAccountPage: true, [
        (label: 'Event Saya', icon: Icons.list_alt_rounded, page: AdminEventsPage(me: me)),
        (label: 'Organisasi', icon: Icons.groups_outlined, page: OrgProfilePage(me: me)),
      ]);
}

class SuperAdminShell extends StatelessWidget {
  final Profile me;
  const SuperAdminShell({super.key, required this.me});
  @override
  Widget build(BuildContext context) => _Shell('Evora Super Admin', me, hasAccountPage: true, [
        (label: 'Dashboard', icon: Icons.dashboard_outlined, page: const DashboardPage()),
        (label: 'Event', icon: Icons.event_outlined, page: AllEventsPage(me: me)),
        (label: 'Persetujuan', icon: Icons.fact_check_outlined, page: ApprovalsPage(me: me)),
        (label: 'Moderasi', icon: Icons.flag_outlined, page: ModerationPage(me: me)),
        (label: 'Organisasi', icon: Icons.groups_outlined, page: const OrgsPage()),
      ]);
}
