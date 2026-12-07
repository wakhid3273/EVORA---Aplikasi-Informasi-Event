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
  final Widget? footer;
  const EventCard({super.key, required this.e, required this.onTap, this.showApproval = false, this.footer});

  @override
  Widget build(BuildContext context) => EvoraCard(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (e.bannerUrl != null)
            AspectRatio(
              aspectRatio: 16 / 7,
              child: Image.network(
                e.bannerUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: EvoraColors.softBlue.withValues(alpha: .45),
                  child: const Center(
                    child: Icon(Icons.event_outlined, size: 36, color: EvoraColors.primaryBlue),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                pill(typeLabel(e.type), typeColor(e.type)),
                if (e.approval == 'approved') pill(timeLabel(e.timeStatus), timeColor(e.timeStatus)),
                if (showApproval) pill(approvalLabel(e.approval), approvalColor(e.approval)),
              ]),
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
              Row(children: [
                const Icon(Icons.groups_outlined, size: 16, color: EvoraColors.secondaryText),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${e.orgName} - ${e.orgFaculty}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                  ),
                ),
              ]),
              const SizedBox(height: 5),
              Row(children: [
                const Icon(Icons.schedule_outlined, size: 16, color: EvoraColors.secondaryText),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    fmtDate(e.startAt),
                    style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                  ),
                ),
              ]),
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
