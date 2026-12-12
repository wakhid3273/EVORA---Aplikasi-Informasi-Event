import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import 'super_admin_ui.dart';

class _DashData {
  final Map<String, dynamic> stats;
  final List<EventItem> pendingEvents;
  final List<OrgRequest> pendingOrgs;

  const _DashData({
    required this.stats,
    required this.pendingEvents,
    required this.pendingOrgs,
  });
}

class DashboardPage extends StatefulWidget {
  final Profile? me;
  final ValueChanged<int>? onNavigateTab;
  final VoidCallback? onDataChanged;

  const DashboardPage({
    super.key,
    this.me,
    this.onNavigateTab,
    this.onDataChanged,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashData> _f = _load();

  Future<_DashData> _load() async {
    final results = await Future.wait([
      Api.fetchStats(),
      Api.pendingEvents(),
      Api.allRequests(),
    ]);
    final stats = results[0] as Map<String, dynamic>;
    final pendingEvents = results[1] as List<EventItem>;
    final allOrgs = results[2] as List<OrgRequest>;
    final pendingOrgs = allOrgs.where((r) => r.status == 'pending').toList();
    return _DashData(
      stats: stats,
      pendingEvents: pendingEvents,
      pendingOrgs: pendingOrgs,
    );
  }

  void _reload() {
    setState(() {
      _f = _load();
    });
    widget.onDataChanged?.call();
  }

  String _month(String k) {
    final p = k.split('-');
    return DateFormat('MMM', 'id_ID')
        .format(DateTime(int.parse(p[0]), int.parse(p[1])));
  }

  /// Grid KPI 2x2 bersih bergaya Apple Health / iOS Widget (tanpa banner dekoratif).
  Widget _kpiGrid({
    required int ongoing,
    required int upcoming,
    required int finished,
    required int pendingTotal,
    required int orgs,
    required int users,
  }) =>
      Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _kpiTile(
                  label: 'Event Aktif',
                  value: '${ongoing + upcoming}',
                  detail: '$ongoing jalan · $upcoming jadwal',
                  valueColor: SaColors.navyAnchor,
                  onTap: widget.onNavigateTab == null
                      ? null
                      : () => widget.onNavigateTab!(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _kpiTile(
                  label: 'Menunggu ACC',
                  value: '$pendingTotal',
                  detail:
                      pendingTotal == 0 ? 'Semua selesai' : 'Perlu tinjauan',
                  valueColor:
                      pendingTotal > 0 ? SaColors.accentBlue : SaColors.ink,
                  dotColor: pendingTotal > 0 ? SaColors.accentBlue : null,
                  onTap: widget.onNavigateTab == null
                      ? null
                      : () => widget.onNavigateTab!(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _kpiTile(
                  label: 'Organisasi',
                  value: '$orgs',
                  detail: '$finished event selesai',
                  valueColor: SaColors.ink,
                  onTap: widget.onNavigateTab == null
                      ? null
                      : () => widget.onNavigateTab!(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _kpiTile(
                  label: 'Pengguna',
                  value: '$users',
                  detail: 'Akun terdaftar',
                  valueColor: SaColors.ink,
                ),
              ),
            ],
          ),
        ],
      );

  Widget _kpiTile({
    required String label,
    required String value,
    required String detail,
    required Color valueColor,
    Color? dotColor,
    VoidCallback? onTap,
  }) =>
      SaBentoCard(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SaColors.muted),
                  ),
                ),
                if (dotColor != null)
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: dotColor, shape: BoxShape.circle),
                  )
                else if (onTap != null)
                  Icon(Icons.chevron_right_rounded,
                      size: 17, color: SaColors.muted.withValues(alpha: .6)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: valueColor,
                letterSpacing: -0.9,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: SaColors.muted),
            ),
          ],
        ),
      );

  Widget _moderationAlert(int openReports) {
    if (openReports <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SaBentoCard(
        radius: 18,
        color: SaColors.crimsonBg,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        onTap: widget.onNavigateTab == null
            ? null
            : () => widget.onNavigateTab!(3),
        child: Row(
          children: [
            const Icon(Icons.flag_rounded, size: 18, color: SaColors.crimson),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$openReports laporan moderasi perlu ditindaklanjuti',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SaColors.crimson),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: SaColors.crimson),
          ],
        ),
      ),
    );
  }

  Widget _pendingQueueSection(
      List<EventItem> pendingEvents, List<OrgRequest> pendingOrgs) {
    final total = pendingEvents.length + pendingOrgs.length;
    final previewEvents = pendingEvents.take(3).toList();
    final remainingSlots = 3 - previewEvents.length;
    final previewOrgs = remainingSlots > 0
        ? pendingOrgs.take(remainingSlots).toList()
        : <OrgRequest>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Text(
                'Antrean Tinjauan',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SaColors.ink,
                    letterSpacing: -0.2),
              ),
              if (total > 0) ...[
                const SizedBox(width: 8),
                saStatusPill('$total', SaColors.navyAnchor, SaColors.softBlue),
              ],
              const Spacer(),
              if (widget.onNavigateTab != null && total > 0)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: SaColors.navyAnchor,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: () => widget.onNavigateTab!(2),
                  child: const Text('Lihat semua',
                      style: TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (total == 0)
          const SaBentoCard(
            radius: 20,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 18, color: SaColors.emerald),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tidak ada event atau pengajuan organisasi yang menunggu ACC.',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: SaColors.muted),
                  ),
                ),
              ],
            ),
          )
        else
          SaBentoCard(
            radius: 22,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < previewEvents.length; i++) ...[
                  if (i > 0)
                    const Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: SaColors.border),
                  _pendingEventRow(previewEvents[i]),
                ],
                for (var i = 0; i < previewOrgs.length; i++) ...[
                  if (previewEvents.isNotEmpty || i > 0)
                    const Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: SaColors.border),
                  _pendingOrgRow(previewOrgs[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _pendingEventRow(EventItem e) => InkWell(
        onTap: widget.me == null
            ? (widget.onNavigateTab == null
                ? null
                : () => widget.onNavigateTab!(2))
            : () async {
                await openEvent(context, widget.me!, e.id);
                _reload();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        saStatusPill(typeLabel(e.type), SaColors.navyAnchor,
                            SaColors.softBlue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            e.orgName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SaColors.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SaColors.ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded,
                  size: 19, color: SaColors.navyAnchor),
            ],
          ),
        ),
      );

  Widget _pendingOrgRow(OrgRequest r) => InkWell(
        onTap: widget.onNavigateTab == null
            ? null
            : () => widget.onNavigateTab!(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        saStatusPill(
                            'Pengajuan Org', SaColors.amber, SaColors.amberBg),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r.faculty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SaColors.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.orgName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SaColors.ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded,
                  size: 19, color: SaColors.navyAnchor),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: SaColors.navyAnchor,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: AsyncView<_DashData>(
            future: _f,
            onRetry: _reload,
            builder: (c, data) {
              final s = data.stats;
              final ongoing = (s['ongoing'] as num?)?.toInt() ?? 0;
              final upcoming = (s['upcoming'] as num?)?.toInt() ?? 0;
              final finished = (s['finished'] as num?)?.toInt() ?? 0;
              final pendingEvents = (s['pending_events'] as num?)?.toInt() ?? 0;
              final pendingOrgs = (s['pending_orgs'] as num?)?.toInt() ?? 0;
              final openReports = (s['open_reports'] as num?)?.toInt() ?? 0;
              final orgs = (s['orgs'] as num?)?.toInt() ?? 0;
              final users = (s['users'] as num?)?.toInt() ?? 0;

              final byType = Map<String, int>.from(s['by_type'] ?? const {});
              final byMonth = Map<String, int>.from(s['by_month'] ?? const {});

              final donutSlices = [
                SaDonutSlice(label: 'Event Umum', value: byType['info'] ?? 0, color: SaColors.navyAnchor),
                SaDonutSlice(label: 'Wajib Daftar', value: byType['registration'] ?? 0, color: SaColors.amber),
                SaDonutSlice(label: 'Donasi', value: byType['donation'] ?? 0, color: SaColors.emerald),
              ];

              final barItems = [
                for (final e in byMonth.entries)
                  (label: _month(e.key), value: e.value),
              ];

              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 780;
                  return ListView(
                    physics: saScrollPhysics,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                    children: [
                      _kpiGrid(
                        ongoing: ongoing,
                        upcoming: upcoming,
                        finished: finished,
                        pendingTotal: pendingEvents + pendingOrgs,
                        orgs: orgs,
                        users: users,
                      ),
                      _moderationAlert(openReports),
                      const SizedBox(height: 20),
                      _pendingQueueSection(
                          data.pendingEvents, data.pendingOrgs),
                      const SizedBox(height: 20),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: SaVerticalBarChart(
                                title: 'Tren Event Bulanan',
                                subtitle: '6 bulan terakhir (WIB)',
                                items: barItems,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: SaDonutChart(
                                title: 'Distribusi Jenis Event',
                                subtitle: 'Event berstatus disetujui',
                                slices: donutSlices,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        SaVerticalBarChart(
                          title: 'Tren Event Bulanan',
                          subtitle: '6 bulan terakhir (WIB)',
                          items: barItems,
                        ),
                        const SizedBox(height: 14),
                        SaDonutChart(
                          title: 'Distribusi Jenis Event',
                          subtitle: 'Event berstatus disetujui',
                          slices: donutSlices,
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      );
}
