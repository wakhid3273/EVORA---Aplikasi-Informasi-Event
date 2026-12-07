import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../data/models.dart';

Widget pill(String t, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: .22), width: 0.8),
      ),
      child: Text(
        t,
        style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600, letterSpacing: 0.1),
      ),
    );

String typeLabel(String t) => switch (t) { 'donation' => 'Donasi', 'registration' => 'Wajib Daftar', _ => 'Event Umum' };
Color typeColor(String t) => switch (t) {
      'donation' => EvoraColors.success,
      'registration' => EvoraColors.purple,
      _ => EvoraColors.primaryBlue,
    };

String timeLabel(String t) => switch (t) { 'ongoing' => 'Berlangsung', 'upcoming' => 'Akan datang', _ => 'Selesai' };
Color timeColor(String t) => switch (t) {
      'ongoing' => EvoraColors.warning,
      'upcoming' => EvoraColors.teal,
      _ => EvoraColors.secondaryText,
    };

String approvalLabel(String a) => switch (a) {
      'draft' => 'Draft',
      'pending' => 'Menunggu ACC',
      'approved' => 'Disetujui',
      'rejected' => 'Ditolak',
      'cancelled' => 'Dibatalkan',
      _ => a
    };
Color approvalColor(String a) => switch (a) {
      'approved' => EvoraColors.success,
      'pending' => EvoraColors.warning,
      'rejected' => EvoraColors.danger,
      _ => EvoraColors.secondaryText,
    };

/// Pembungkus responsif agar konten tetap nyaman dan tidak terlalu melebar di tablet/desktop.
class EvoraContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  const EvoraContainer({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Kartu putih minimalis dengan border lembut dan bayangan halus.
class EvoraCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  const EvoraCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.color,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? EvoraColors.white,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? EvoraColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A243B70),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                child: padding != null ? Padding(padding: padding!, child: child) : child,
              )
            : (padding != null ? Padding(padding: padding!, child: child) : child),
      ),
    );
  }
}

/// Dropdown bersih dengan sudut membulat 12dp dan lebar menu sama persis dengan pemicu.
class EvoraDropdown<T> extends StatelessWidget {
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  final IconData? icon;

  const EvoraDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final selectedLabel = items.firstWhere((e) => e.$1 == value, orElse: () => items.first).$2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return PopupMenuButton<int>(
          tooltip: '',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          color: EvoraColors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: EvoraColors.border),
          ),
          constraints: BoxConstraints(
            minWidth: w,
            maxWidth: w,
            maxHeight: 300,
          ),
          onSelected: (idx) => onChanged(items[idx].$1),
          itemBuilder: (_) => [
            for (var i = 0; i < items.length; i++)
              PopupMenuItem<int>(
                value: i,
                height: 42,
                child: Row(children: [
                  Expanded(
                    child: Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: items[i].$1 == value ? FontWeight.w600 : FontWeight.w400,
                        color: items[i].$1 == value ? EvoraColors.primaryNavy : EvoraColors.mainText,
                      ),
                    ),
                  ),
                  if (items[i].$1 == value) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.check_rounded, size: 16, color: EvoraColors.primaryBlue),
                  ],
                ]),
              ),
          ],
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: EvoraColors.lightBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EvoraColors.border),
            ),
            child: Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: EvoraColors.secondaryText),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  selectedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: EvoraColors.mainText),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: EvoraColors.secondaryText),
            ]),
          ),
        );
      },
    );
  }
}

/// Grid event responsif (1 kolom di mobile, 2 kolom di tablet, 3 kolom di desktop lebar).
class ResponsiveEventList extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final EdgeInsetsGeometry padding;

  const ResponsiveEventList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final cols = w >= 1100 ? 3 : (w >= 680 ? 2 : 1);
          if (cols == 1) {
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: padding,
              itemCount: itemCount,
              itemBuilder: (c, i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: itemBuilder(c, i),
              ),
            );
          }

          final rows = (itemCount / cols).ceil();
          const gap = 14.0;
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            itemCount: rows,
            itemBuilder: (c, rowIdx) {
              return Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < cols; col++) ...[
                      if (col > 0) const SizedBox(width: gap),
                      Expanded(
                        child: rowIdx * cols + col < itemCount
                            ? itemBuilder(c, rowIdx * cols + col)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      );
}

/// Sliver responsif untuk daftar event agar header filter di atasnya ikut tergulir.
class SliverResponsiveEventList extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final EdgeInsetsGeometry padding;

  const SliverResponsiveEventList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: padding,
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.crossAxisExtent;
            final cols = w >= 1100 ? 3 : (w >= 680 ? 2 : 1);
            if (cols == 1) {
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (c, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: itemBuilder(c, i),
                  ),
                  childCount: itemCount,
                ),
              );
            }

            final rows = (itemCount / cols).ceil();
            const gap = 14.0;
            return SliverList(
              delegate: SliverChildBuilderDelegate(
                (c, rowIdx) => Padding(
                  padding: const EdgeInsets.only(bottom: gap),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var col = 0; col < cols; col++) ...[
                        if (col > 0) const SizedBox(width: gap),
                        Expanded(
                          child: rowIdx * cols + col < itemCount
                              ? itemBuilder(c, rowIdx * cols + col)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
                childCount: rows,
              ),
            );
          },
        ),
      );
}

class AsyncView<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  final VoidCallback? onRetry;
  const AsyncView({super.key, required this.future, required this.builder, this.onRetry});

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: EvoraColors.primaryBlue),
            );
          }
          if (s.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: EvoraCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: EvoraColors.dangerSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.wifi_off_rounded, size: 28, color: EvoraColors.danger),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Gagal memuat data',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        errMsg(s.error!),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                      ),
                      if (onRetry != null) ...[
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            );
          }
          return builder(c, s.data as T);
        },
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: EvoraColors.softBlue,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: EvoraColors.primaryNavy),
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: EvoraColors.secondaryText,
                height: 1.5,
              ),
            ),
          ]),
        ),
      );
}

class EventCard extends StatelessWidget {
  final EventItem e;
  final VoidCallback onTap;
  final bool showApproval;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;
  final bool isJoined;
  final DonationDetail? donation;
  final Widget? footer;

  const EventCard({
    super.key,
    required this.e,
    required this.onTap,
    this.showApproval = false,
    this.isBookmarked = false,
    this.onBookmarkTap,
    this.isJoined = false,
    this.donation,
    this.footer,
  });

  Widget _bookmarkBtn() => Material(
        color: EvoraColors.white.withValues(alpha: .94),
        shape: const CircleBorder(side: BorderSide(color: EvoraColors.border, width: 0.8)),
        elevation: 1,
        shadowColor: const Color(0x1A243B70),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onBookmarkTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 20,
              color: isBookmarked ? EvoraColors.primaryBlue : EvoraColors.mainText,
            ),
          ),
        ),
      );

  Widget _infoRow(IconData icon, String text) => Row(children: [
        Icon(icon, size: 16, color: EvoraColors.secondaryText),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final badges = Wrap(spacing: 6, runSpacing: 6, children: [
      pill(typeLabel(e.type), typeColor(e.type)),
      if (e.approval == 'approved') pill(timeLabel(e.timeStatus), timeColor(e.timeStatus)),
      if (isJoined) pill('Terdaftar', EvoraColors.success),
      if (showApproval) pill(approvalLabel(e.approval), approvalColor(e.approval)),
    ]);

    return EvoraCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (e.bannerUrl != null)
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  e.bannerUrl!,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: EvoraColors.softBlue.withValues(alpha: .45),
                    child: const Center(
                      child: Icon(Icons.event_outlined, size: 36, color: EvoraColors.primaryBlue),
                    ),
                  ),
                ),
              ),
              if (onBookmarkTap != null)
                Positioned(
                  top: 10,
                  right: 10,
                  child: _bookmarkBtn(),
                ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (e.bannerUrl == null && onBookmarkTap != null)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: badges),
                const SizedBox(width: 8),
                _bookmarkBtn(),
              ])
            else
              badges,
            const SizedBox(height: 10),
            Text(
              e.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: EvoraColors.mainText,
                    height: 1.3,
                  ),
            ),
            const SizedBox(height: 10),
            _infoRow(Icons.groups_outlined, '${e.orgName} - ${e.orgFaculty}'),
            const SizedBox(height: 5),
            if (e.type == 'donation') ...[
              _infoRow(
                Icons.savings_outlined,
                donation?.targetAmount != null
                    ? 'Target dana: ${fmtRupiah(donation!.targetAmount!)}'
                    : 'Target dana: Fleksibel',
              ),
              const SizedBox(height: 5),
              _infoRow(
                Icons.event_outlined,
                donation?.deadline != null
                    ? 'Batas donasi: ${fmtDate(donation!.deadline!)}'
                    : 'Batas donasi: Tanpa batas waktu',
              ),
            ] else ...[
              _infoRow(Icons.schedule_outlined, fmtDate(e.startAt)),
              if (e.type == 'info') ...[
                const SizedBox(height: 5),
                _infoRow(
                  e.locationType == 'online' ? Icons.videocam_outlined : Icons.place_outlined,
                  e.locationType == 'online'
                      ? (e.meetingUrl ?? 'Online')
                      : (e.location ?? 'Lokasi belum diisi'),
                ),
              ],
            ],
            if (footer != null) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              footer!,
            ],
          ]),
        ),
      ]),
    );
  }
}
