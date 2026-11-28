import 'package:flutter/material.dart';
import '../core/utils.dart';
import '../data/models.dart';

Widget pill(String t, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
    );

String typeLabel(String t) => switch (t) { 'donation' => 'Donasi', 'registration' => 'Wajib Daftar', _ => 'Event Umum' };
Color typeColor(String t) => switch (t) {
      'donation' => Colors.green.shade700,
      'registration' => Colors.deepPurple,
      _ => Colors.blue.shade700
    };
String timeLabel(String t) => switch (t) { 'ongoing' => 'Berlangsung', 'upcoming' => 'Akan datang', _ => 'Selesai' };
Color timeColor(String t) => switch (t) {
      'ongoing' => Colors.orange.shade800,
      'upcoming' => Colors.teal.shade700,
      _ => Colors.grey.shade700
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
      'approved' => Colors.green.shade700,
      'pending' => Colors.amber.shade900,
      'rejected' => Colors.red.shade700,
      _ => Colors.grey.shade700
    };

class AsyncView<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  final VoidCallback? onRetry;
  const AsyncView({super.key, required this.future, required this.builder, this.onRetry});

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.wifi_off, size: 40),
                  const SizedBox(height: 8),
                  Text('Terjadi kesalahan: ${errMsg(s.error!)}', textAlign: TextAlign.center),
                  if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
                ]),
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
            Icon(icon, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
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
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (e.bannerUrl != null)
              AspectRatio(
                aspectRatio: 16 / 7,
                child: Image.network(e.bannerUrl!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 4, children: [
                  pill(typeLabel(e.type), typeColor(e.type)),
                  if (e.approval == 'approved') pill(timeLabel(e.timeStatus), timeColor(e.timeStatus)),
                  if (showApproval) pill(approvalLabel(e.approval), approvalColor(e.approval)),
                ]),
                const SizedBox(height: 8),
                Text(e.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.groups, size: 16),
                  const SizedBox(width: 6),
                  Flexible(child: Text('${e.orgName} - ${e.orgFaculty}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.schedule, size: 16),
                  const SizedBox(width: 6),
                  Flexible(child: Text(fmtDate(e.startAt))),
                ]),
                if (footer != null) ...[const SizedBox(height: 8), footer!],
              ]),
            ),
          ]),
        ),
      );
}
