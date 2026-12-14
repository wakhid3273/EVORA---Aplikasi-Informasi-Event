import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../super_admin/super_admin_ui.dart';
import '../user/events_page.dart';
import '../user/joined_events_page.dart';
import '../user/profile_page.dart';
import '../user/saved_page.dart';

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

class UserShell extends ConsumerStatefulWidget {
  final Profile me;
  const UserShell({super.key, required this.me});
  @override
  ConsumerState<UserShell> createState() => _UserShellState();
}

class _UserShellState extends ConsumerState<UserShell> {
  int _i = 0;
  int _unread = 0;
  Timer? _timer;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      EventsPage(me: widget.me),
      JoinedEventsPage(me: widget.me),
      SavedPage(me: widget.me),
      ProfilePage(me: widget.me),
    ];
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
      if (mounted && _unread != n) setState(() => _unread = n);
    } catch (_) {}
  }

  void _goTab(int idx) {
    if (idx == _i) return;
    HapticFeedback.selectionClick();
    setState(() => _i = idx);
  }

  Future<void> _openNotifs() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
    _refreshUnread();
  }

  Widget _logoMark({double visibleHeight = 28}) {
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

  Widget _notifButton() => Container(
        margin: const EdgeInsets.only(right: 6),
        decoration: const BoxDecoration(
          color: SaColors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x12161E2E), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: IconButton(
          tooltip: 'Notifikasi',
          visualDensity: VisualDensity.compact,
          icon: Badge(
            isLabelVisible: _unread > 0,
            backgroundColor: SaColors.accentBlue,
            label: Text('$_unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            child: const Icon(Icons.notifications_outlined, size: 20, color: SaColors.ink),
          ),
          onPressed: _openNotifs,
        ),
      );

  Widget _avatarShortcut() {
    final displayName = (widget.me.fullName ?? '').trim().isNotEmpty ? widget.me.fullName!.trim() : widget.me.email;
    final initial = displayName[0].toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(right: 4, left: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _goTab(3),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: _i == 3 ? Border.all(color: SaColors.navyAnchor, width: 2) : null,
          ),
          child: CircleAvatar(
            radius: 17,
            backgroundColor: _i == 3 ? SaColors.navyAnchor : SaColors.softBlue,
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: _i == 3 ? SaColors.surface : SaColors.navyAnchor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (label: 'Beranda', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
      (label: 'Diikuti', icon: Icons.event_available_outlined, activeIcon: Icons.event_available_rounded),
      (label: 'Tersimpan', icon: Icons.bookmark_border_rounded, activeIcon: Icons.bookmark_rounded),
      (label: 'Profil', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isDesktop = constraints.maxWidth >= 1040;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: isDesktop ? 240 : 78,
                  decoration: const BoxDecoration(
                    color: EvoraColors.white,
                    border: Border(right: BorderSide(color: EvoraColors.border)),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: isDesktop ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 18 : 12, vertical: 16),
                          child: Row(
                            mainAxisAlignment: isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
                            children: [
                              _logoMark(visibleHeight: 28),
                              if (isDesktop) ...[
                                const SizedBox(width: 10),
                                const Text(
                                  'Evora',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: EvoraColors.primaryNavy),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 12 : 10),
                            children: [
                              for (var idx = 0; idx < items.length; idx++) ...[
                                _SidebarItem(
                                  icon: _i == idx ? items[idx].activeIcon : items[idx].icon,
                                  label: items[idx].label,
                                  selected: _i == idx,
                                  extended: isDesktop,
                                  onTap: () => setState(() => _i = idx),
                                ),
                                const SizedBox(height: 4),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: EdgeInsets.all(isDesktop ? 12 : 10),
                          child: _SidebarItem(
                            icon: Icons.logout_rounded,
                            label: 'Keluar',
                            selected: false,
                            extended: isDesktop,
                            danger: true,
                            onTap: () => ref.read(authRepoProvider).signOut(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
                              items[_i].label,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: EvoraColors.primaryNavy),
                            ),
                            const Spacer(),
                            _notifButton(),
                            _avatarShortcut(),
                          ],
                        ),
                      ),
                      Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: SaColors.canvas,
          extendBody: true,
          body: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
                  child: Row(
                    children: [
                      _logoMark(visibleHeight: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          items[_i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: SaColors.ink,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      _notifButton(),
                      _avatarShortcut(),
                    ],
                  ),
                ),
              ),
              Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  SaColors.canvas.withValues(alpha: 0.0),
                  SaColors.canvas.withValues(alpha: 0.85),
                  SaColors.canvas,
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
            child: SafeArea(
              top: false,
              child: RepaintBoundary(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Center(
                    heightFactor: 1.0,
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                      decoration: BoxDecoration(
                        color: SaColors.surface,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.1),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x29161E2E),
                            blurRadius: 28,
                            spreadRadius: -4,
                            offset: Offset(0, 12),
                          ),
                          BoxShadow(
                            color: Color(0x143256C2),
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var idx = 0; idx < items.length; idx++) ...[
                            if (idx > 0) const SizedBox(width: 6),
                            _FloatingDockItem(
                              icon: _i == idx ? items[idx].activeIcon : items[idx].icon,
                              label: items[idx].label,
                              selected: _i == idx,
                              badge: 0,
                              badgeColor: SaColors.accentBlue,
                              onTap: () => _goTab(idx),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class AdminShell extends ConsumerStatefulWidget {
  final Profile me;
  const AdminShell({super.key, required this.me});
  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _i = 0;
  int _unread = 0;
  String? _orgLogoUrl;
  String? _orgName;
  bool _orgDeactivated = false;
  Timer? _timer;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      AdminEventsPage(me: widget.me),
      OrgProfilePage(
        me: widget.me,
        onLogoUpdated: (url) {
          if (mounted) setState(() => _orgLogoUrl = url);
        },
      ),
    ];
    _refreshUnread();
    _loadOrgStatus();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      _refreshUnread();
      _loadOrgStatus();
    });
  }

  Future<void> _loadOrgStatus() async {
    try {
      final org = await Api.myOrg();
      if (!mounted) return;
      final deactivated = org != null && !org.isActive;
      if (org?.logoUrl != _orgLogoUrl || org?.name != _orgName || deactivated != _orgDeactivated) {
        setState(() {
          _orgLogoUrl = org?.logoUrl;
          _orgName = org?.name;
          _orgDeactivated = deactivated;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshUnread() async {
    try {
      final n = await Api.unreadCount();
      if (mounted && _unread != n) setState(() => _unread = n);
    } catch (_) {}
  }

  void _goTab(int idx) {
    if (idx == _i) return;
    HapticFeedback.selectionClick();
    setState(() => _i = idx);
  }

  Future<void> _openNotifs() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
    _refreshUnread();
  }

  Widget _logoMark({double visibleHeight = 28}) {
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

  Widget _roleChip() => Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
          decoration: BoxDecoration(
            color: EvoraColors.primaryBlue,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'PENYELENGGARA',
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: EvoraColors.white,
              letterSpacing: 0.4,
            ),
          ),
        ),
      );

  Widget _notifButton() => Container(
        margin: const EdgeInsets.only(right: 6),
        decoration: const BoxDecoration(
          color: SaColors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x12161E2E), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: IconButton(
          tooltip: 'Notifikasi',
          visualDensity: VisualDensity.compact,
          icon: Badge(
            isLabelVisible: _unread > 0,
            backgroundColor: SaColors.accentBlue,
            label: Text('$_unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            child: const Icon(Icons.notifications_outlined, size: 20, color: SaColors.ink),
          ),
          onPressed: _openNotifs,
        ),
      );

  Widget _menuButton() {
    final displayName = (widget.me.fullName ?? '').trim().isNotEmpty ? widget.me.fullName!.trim() : 'Penyelenggara';
    final initial = displayName[0].toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(right: 4, left: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _goTab(1),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: _i == 1 ? Border.all(color: SaColors.navyAnchor, width: 2) : null,
          ),
          child: CircleAvatar(
            radius: 17,
            backgroundColor: _i == 1 ? SaColors.navyAnchor : SaColors.softBlue,
            backgroundImage: _orgLogoUrl == null ? null : NetworkImage(_orgLogoUrl!),
            child: _orgLogoUrl != null
                ? null
                : Text(
                    initial,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: _i == 1 ? SaColors.surface : SaColors.navyAnchor,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _deactivatedView() => Scaffold(
        backgroundColor: SaColors.canvas,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: SaBentoCard(
                  radius: 26,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: SaColors.crimsonBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.block_rounded, size: 32, color: SaColors.crimson),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Organisasi Dinonaktifkan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: SaColors.ink,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _orgName != null
                            ? 'Organisasi "$_orgName" telah dinonaktifkan oleh Super Admin. Silakan hubungi Super Admin untuk mengaktifkan kembali.'
                            : 'Organisasi Anda telah dinonaktifkan oleh Super Admin. Silakan hubungi Super Admin untuk mengaktifkan kembali.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13.5, color: SaColors.muted, height: 1.5),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: SaColors.crimson,
                            foregroundColor: SaColors.surface,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                          onPressed: () => ref.read(authRepoProvider).signOut(),
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: SaColors.muted),
                        onPressed: _loadOrgStatus,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Cek status lagi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_orgDeactivated) return _deactivatedView();
    const items = [
      (label: 'Event Saya', icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded),
      (label: 'Organisasi', icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isDesktop = constraints.maxWidth >= 1040;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: isDesktop ? 248 : 78,
                  decoration: const BoxDecoration(
                    color: EvoraColors.white,
                    border: Border(right: BorderSide(color: EvoraColors.border)),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: isDesktop ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 14 : 12, vertical: 16),
                          child: Row(
                            mainAxisAlignment: isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
                            children: [
                              _logoMark(visibleHeight: 28),
                              if (isDesktop) ...[
                                const SizedBox(width: 10),
                                const Text(
                                  'Evora',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: EvoraColors.primaryNavy),
                                ),
                                const SizedBox(width: 8),
                                _roleChip(),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 12 : 10),
                            children: [
                              for (var idx = 0; idx < items.length; idx++) ...[
                                _SidebarItem(
                                  icon: _i == idx ? items[idx].activeIcon : items[idx].icon,
                                  label: items[idx].label,
                                  selected: _i == idx,
                                  extended: isDesktop,
                                  onTap: () => setState(() => _i = idx),
                                ),
                                const SizedBox(height: 4),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: EdgeInsets.all(isDesktop ? 12 : 10),
                          child: Column(
                            crossAxisAlignment: isDesktop ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                            children: [
                              _SidebarItem(
                                icon: Icons.manage_accounts_outlined,
                                label: 'Akun login',
                                selected: false,
                                extended: isDesktop,
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me))),
                              ),
                              const SizedBox(height: 4),
                              _SidebarItem(
                                icon: Icons.logout_rounded,
                                label: 'Keluar',
                                selected: false,
                                extended: isDesktop,
                                danger: true,
                                onTap: () => ref.read(authRepoProvider).signOut(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
                              items[_i].label,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: EvoraColors.primaryNavy),
                            ),
                            const Spacer(),
                            _notifButton(),
                            const SizedBox(width: 4),
                            _menuButton(),
                          ],
                        ),
                      ),
                      Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: SaColors.canvas,
          extendBody: true,
          body: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
                  child: Row(
                    children: [
                      _logoMark(visibleHeight: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          items[_i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: SaColors.ink,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      _notifButton(),
                      _menuButton(),
                    ],
                  ),
                ),
              ),
              Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  SaColors.canvas.withValues(alpha: 0.0),
                  SaColors.canvas.withValues(alpha: 0.85),
                  SaColors.canvas,
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
            child: SafeArea(
              top: false,
              child: RepaintBoundary(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Center(
                    heightFactor: 1.0,
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                      decoration: BoxDecoration(
                        color: SaColors.surface,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.1),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x29161E2E),
                            blurRadius: 28,
                            spreadRadius: -4,
                            offset: Offset(0, 12),
                          ),
                          BoxShadow(
                            color: Color(0x143256C2),
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var idx = 0; idx < items.length; idx++) ...[
                            if (idx > 0) const SizedBox(width: 6),
                            _FloatingDockItem(
                              icon: _i == idx ? items[idx].activeIcon : items[idx].icon,
                              label: items[idx].label,
                              selected: _i == idx,
                              badge: 0,
                              badgeColor: SaColors.accentBlue,
                              onTap: () => _goTab(idx),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SuperAdminShell extends ConsumerStatefulWidget {
  final Profile me;
  const SuperAdminShell({super.key, required this.me});
  @override
  ConsumerState<SuperAdminShell> createState() => _SuperAdminShellState();
}

class _SuperAdminShellState extends ConsumerState<SuperAdminShell> {
  int _i = 0;
  int _unread = 0;
  int _pendingApprovals = 0;
  int _openReports = 0;
  Timer? _timer;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(me: widget.me, onNavigateTab: _goTab, onDataChanged: _refreshBadges),
      AllEventsPage(me: widget.me),
      ApprovalsPage(me: widget.me, onDataChanged: _refreshBadges),
      ModerationPage(me: widget.me, onDataChanged: _refreshBadges),
      const OrgsPage(),
    ];
    _refreshBadges();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => _refreshBadges());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshBadges() async {
    try {
      final results = await Future.wait([
        Api.unreadCount(),
        Api.superAdminBadgeCounts(),
      ]);
      final unread = results[0] as int;
      final counts = results[1] as ({int pendingApprovals, int openReports});
      if (!mounted) return;
      if (_unread == unread &&
          _pendingApprovals == counts.pendingApprovals &&
          _openReports == counts.openReports) {
        return;
      }
      setState(() {
        _unread = unread;
        _pendingApprovals = counts.pendingApprovals;
        _openReports = counts.openReports;
      });
    } catch (_) {}
  }

  void _goTab(int index) {
    if (index < 0 || index > 4 || index == _i) return;
    HapticFeedback.selectionClick();
    setState(() => _i = index);
  }

  Future<void> _openNotifs() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
    _refreshBadges();
  }

  Widget _logoMark({double visibleHeight = 28}) {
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

  Widget _roleChip() => Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
          decoration: BoxDecoration(
            color: EvoraColors.primaryNavy,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'SUPER ADMIN',
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: EvoraColors.white,
              letterSpacing: 0.4,
            ),
          ),
        ),
      );

  Widget _notifButton({bool onDark = false}) => Container(
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          color: onDark ? SaColors.navyElevated : SaColors.surface,
          shape: BoxShape.circle,
          boxShadow: onDark
              ? null
              : const [
                  BoxShadow(color: Color(0x12161E2E), blurRadius: 10, offset: Offset(0, 3)),
                ],
        ),
        child: IconButton(
          tooltip: 'Notifikasi',
          visualDensity: VisualDensity.compact,
          icon: Badge(
            isLabelVisible: _unread > 0,
            backgroundColor: SaColors.accentBlue,
            label: Text('$_unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            child: Icon(Icons.notifications_outlined, size: 20, color: onDark ? SaColors.surface : SaColors.ink),
          ),
          onPressed: _openNotifs,
        ),
      );

  Widget _menuButton({bool onDark = false}) {
    final displayName = (widget.me.fullName ?? '').trim().isNotEmpty ? widget.me.fullName!.trim() : 'Super Admin';
    final initial = displayName[0].toUpperCase();
    return PopupMenuButton<String>(
      tooltip: 'Menu akun',
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (v) {
        if (v == 'account') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me)));
        } else if (v == 'logout') {
          ref.read(authRepoProvider).signOut();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: SaColors.ink),
              ),
              Text(
                widget.me.email,
                style: const TextStyle(fontSize: 11.5, color: SaColors.muted),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'account',
          child: Row(children: [
            Icon(Icons.manage_accounts_outlined, size: 18, color: SaColors.ink),
            SizedBox(width: 10),
            Text('Akun login'),
          ]),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(children: [
            Icon(Icons.logout_rounded, size: 18, color: SaColors.crimson),
            SizedBox(width: 10),
            Text('Keluar', style: TextStyle(color: SaColors.crimson, fontWeight: FontWeight.w700)),
          ]),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: 12, left: 4),
        child: CircleAvatar(
          radius: 17,
          backgroundColor: onDark ? SaColors.navyElevated : SaColors.softBlue,
          child: Text(
            initial,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: onDark ? SaColors.surface : SaColors.navyAnchor,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navItems = [
      (label: 'Dashboard', icon: Icons.space_dashboard_outlined, activeIcon: Icons.space_dashboard_rounded, badge: 0, badgeColor: EvoraColors.primaryBlue),
      (label: 'Event', icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded, badge: 0, badgeColor: EvoraColors.primaryBlue),
      (label: 'ACC', icon: Icons.fact_check_outlined, activeIcon: Icons.fact_check_rounded, badge: _pendingApprovals, badgeColor: EvoraColors.primaryBlue),
      (label: 'Moderasi', icon: Icons.shield_outlined, activeIcon: Icons.shield_rounded, badge: _openReports, badgeColor: EvoraColors.danger),
      (label: 'Organisasi', icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, badge: 0, badgeColor: EvoraColors.primaryBlue),
    ];

    final desktopLabels = ['Dashboard', 'Semua Event', 'Persetujuan', 'Moderasi', 'Organisasi'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isDesktop = constraints.maxWidth >= 1040;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: isDesktop ? 248 : 78,
                  decoration: const BoxDecoration(
                    color: EvoraColors.white,
                    border: Border(right: BorderSide(color: EvoraColors.border)),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: isDesktop ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 14 : 12, vertical: 16),
                          child: Row(
                            mainAxisAlignment: isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
                            children: [
                              _logoMark(visibleHeight: 28),
                              if (isDesktop) ...[
                                const SizedBox(width: 10),
                                const Text(
                                  'Evora',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: EvoraColors.primaryNavy),
                                ),
                                const SizedBox(width: 8),
                                _roleChip(),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 12 : 10),
                            children: [
                              for (var idx = 0; idx < navItems.length; idx++) ...[
                                _SaSidebarItem(
                                  icon: _i == idx ? navItems[idx].activeIcon : navItems[idx].icon,
                                  label: desktopLabels[idx],
                                  selected: _i == idx,
                                  extended: isDesktop,
                                  badge: navItems[idx].badge,
                                  badgeColor: navItems[idx].badgeColor,
                                  onTap: () => _goTab(idx),
                                ),
                                const SizedBox(height: 4),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: EdgeInsets.all(isDesktop ? 12 : 10),
                          child: Column(
                            crossAxisAlignment: isDesktop ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                            children: [
                              _SidebarItem(
                                icon: Icons.manage_accounts_outlined,
                                label: 'Akun login',
                                selected: false,
                                extended: isDesktop,
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me))),
                              ),
                              const SizedBox(height: 4),
                              _SidebarItem(
                                icon: Icons.logout_rounded,
                                label: 'Keluar',
                                selected: false,
                                extended: isDesktop,
                                danger: true,
                                onTap: () => ref.read(authRepoProvider).signOut(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
                              desktopLabels[_i],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: EvoraColors.primaryNavy,
                              ),
                            ),
                            const Spacer(),
                            _notifButton(),
                            const SizedBox(width: 4),
                            _menuButton(),
                          ],
                        ),
                      ),
                      Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: SaColors.canvas,
          extendBody: true,
          body: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
                  child: Row(
                    children: [
                      _logoMark(visibleHeight: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          desktopLabels[_i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: SaColors.ink,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      _notifButton(),
                      _menuButton(),
                    ],
                  ),
                ),
              ),
              Expanded(child: _SmoothTabStack(index: _i, children: _pages)),
            ],
          ),
          bottomNavigationBar: IgnorePointer(
            ignoring: false,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    SaColors.canvas.withValues(alpha: 0.0),
                    SaColors.canvas.withValues(alpha: 0.85),
                    SaColors.canvas,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
              child: SafeArea(
                top: false,
                child: RepaintBoundary(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                      decoration: BoxDecoration(
                        color: SaColors.surface,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.1),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x29161E2E),
                            blurRadius: 28,
                            spreadRadius: -4,
                            offset: Offset(0, 12),
                          ),
                          BoxShadow(
                            color: Color(0x143256C2),
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var idx = 0; idx < navItems.length; idx++)
                            _FloatingDockItem(
                              icon: _i == idx ? navItems[idx].activeIcon : navItems[idx].icon,
                              label: navItems[idx].label,
                              selected: _i == idx,
                              badge: navItems[idx].badge,
                              badgeColor: navItems[idx].badgeColor,
                              onTap: () => _goTab(idx),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SaSidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool extended;
  final int badge;
  final Color badgeColor;
  final VoidCallback onTap;

  const _SaSidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.extended,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? EvoraColors.primaryNavy : EvoraColors.secondaryText;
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
                Badge(
                  isLabelVisible: !extended && badge > 0,
                  backgroundColor: badgeColor,
                  label: Text('$badge', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                  child: Icon(icon, size: 20, color: fg),
                ),
                if (extended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: EvoraColors.white),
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

class _SmoothTabStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _SmoothTabStack({required this.index, required this.children});

  @override
  State<_SmoothTabStack> createState() => _SmoothTabStackState();
}

class _SmoothTabStackState extends State<_SmoothTabStack> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late final Animation<double> _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(covariant _SmoothTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _ctrl.forward(from: 0.25);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: IndexedStack(index: widget.index, children: widget.children),
      );
}

class _FloatingDockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final Color badgeColor;
  final VoidCallback onTap;

  const _FloatingDockItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 13),
          decoration: BoxDecoration(
            color: selected ? SaColors.navyAnchor : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x333256C2),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                backgroundColor: selected ? SaColors.crimson : badgeColor,
                label: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: SaColors.surface),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: selected ? SaColors.surface : SaColors.muted,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 7),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: SaColors.surface,
                            letterSpacing: -0.1,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
}
