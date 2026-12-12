import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Palet warna Super Admin — selaras persis dengan biru logo EVORA + Apple Frosted Surface.
abstract final class SaColors {
  static const navyAnchor = Color(0xFF3256C2);
  static const navyDeep = Color(0xFF2643A3);
  static const navyElevated = Color(0xFF4770E0);
  static const canvas = Color(0xFFF3F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFE9EFF8);
  static const border = Color(0xFFE2E8F2);
  static const ink = Color(0xFF161E2E);
  static const muted = Color(0xFF64748B);
  static const accentBlue = Color(0xFF3862D8);
  static const softBlue = Color(0xFFE5ECFF);

  // Status bersih & harmonis ala Apple HIG
  static const emerald = Color(0xFF10B981);
  static const emeraldBg = Color(0xFFD1FAE5);
  static const amber = Color(0xFFD97706);
  static const amberBg = Color(0xFFFEF3C7);
  static const crimson = Color(0xFFE11D48);
  static const crimsonBg = Color(0xFFFFE4E6);
  static const teal = Color(0xFF0EA5A4);
}

/// Scroll physics halus membal ala iOS.
const saScrollPhysics = BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

/// Kapsul status halus tanpa garis tepi kaku.
Widget saStatusPill(String label, Color fg, Color bg, {IconData? icon}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.05,
            ),
          ),
        ],
      ),
    );

/// Kartu squircle modern tanpa garis tepi kaku — dengan efek tekan lembut ala iPhone.
class SaBentoCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  const SaBentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = 22,
  });

  @override
  State<SaBentoCard> createState() => _SaBentoCardState();
}

class _SaBentoCardState extends State<SaBentoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      side: widget.borderColor != null ? BorderSide(color: widget.borderColor!, width: 1) : BorderSide.none,
    );

    final card = Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161E2E),
            blurRadius: 22,
            spreadRadius: -3,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x04161E2E),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: widget.color ?? SaColors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: widget.onTap == null
            ? Padding(padding: widget.padding, child: widget.child)
            : InkWell(
                splashColor: SaColors.accentBlue.withValues(alpha: .06),
                highlightColor: SaColors.accentBlue.withValues(alpha: .03),
                onHighlightChanged: (v) => setState(() => _pressed = v),
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                },
                child: Padding(padding: widget.padding, child: widget.child),
              ),
      ),
    );

    if (widget.onTap == null) return card;

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: card,
    );
  }
}

/// Header halaman bersih (tetap dipertahankan untuk halaman lain yang memakainya).
class SaPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const SaPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SaColors.ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      );
}

/// Search bar bergaya iOS Spotlight (pill terisi lembut, tanpa garis tepi kaku).
class SaSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const SaSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: SaColors.ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 14, color: SaColors.muted, fontWeight: FontWeight.w500),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: SaColors.muted),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.cancel_rounded, size: 18, color: SaColors.muted),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          isDense: true,
          filled: true,
          fillColor: SaColors.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: SaColors.accentBlue, width: 1.5),
          ),
        ),
      );
}

/// Segmented control halus bergaya iOS / macOS (pill putih melayang di atas track lembut).
class SaSegmentedTabs extends StatelessWidget {
  final List<({String label, int? count})> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  const SaSegmentedTabs({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFDFE6F0),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (index != i) {
                      HapticFeedback.selectionClick();
                      onChanged(i);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                    decoration: BoxDecoration(
                      color: index == i ? SaColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: index == i
                          ? const [
                              BoxShadow(
                                color: Color(0x140F172A),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            tabs[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: index == i ? FontWeight.w700 : FontWeight.w600,
                              color: index == i ? SaColors.navyAnchor : SaColors.muted,
                            ),
                          ),
                        ),
                        if (tabs[i].count != null && tabs[i].count! > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: index == i ? SaColors.navyAnchor : SaColors.navyAnchor.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${tabs[i].count}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: index == i ? SaColors.surface : SaColors.navyAnchor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Filter chip kapsul halus tanpa garis kaku, lengkap dengan animasi & haptic.
class SaFilterChips extends StatelessWidget {
  final List<({String value, String label, int? count})> items;
  final String selected;
  final ValueChanged<String> onSelected;

  const SaFilterChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _buildChip(items[i]),
            ],
          ],
        ),
      );

  Widget _buildChip(({String value, String label, int? count}) item) {
    final active = item.value == selected;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onSelected(item.value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? SaColors.navyAnchor : SaColors.surface,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: active ? SaColors.navyAnchor.withValues(alpha: .2) : const Color(0x080F172A),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: active ? SaColors.surface : SaColors.ink,
              ),
            ),
            if (item.count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: active ? SaColors.surface.withValues(alpha: .2) : SaColors.canvas,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${item.count}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active ? SaColors.surface : SaColors.muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Data segmen untuk Donut Chart pure Flutter.
class SaDonutSlice {
  final String label;
  final int value;
  final Color color;
  const SaDonutSlice({required this.label, required this.value, required this.color});
}

/// Donut chart bergaya Apple Fitness / Health (ujung bulat, ringan, bersih).
class SaDonutChart extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<SaDonutSlice> slices;

  const SaDonutChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.slices,
  });

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.value);

    return SaBentoCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.3),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: SaColors.muted),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(118, 118),
                      painter: _DonutPainter(slices: slices, total: total),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: SaColors.ink,
                            letterSpacing: -0.6,
                            height: 1.05,
                          ),
                        ),
                        const Text(
                          'Event',
                          style: TextStyle(fontSize: 11, color: SaColors.muted, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    for (final s in slices)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: SaColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              '${s.value}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: SaColors.ink,
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 36,
                              child: Text(
                                total == 0 ? '0%' : '${((s.value / total) * 100).round()}%',
                                textAlign: TextAlign.end,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: SaColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<SaDonutSlice> slices;
  final int total;

  _DonutPainter({required this.slices, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 15.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final bgPaint = Paint()
      ..color = SaColors.canvas
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, bgPaint);

    if (total <= 0) return;

    var start = -math.pi / 2;
    final nonZero = slices.where((s) => s.value > 0).length;
    final gap = nonZero > 1 ? 0.14 : 0.0;

    for (final s in slices) {
      if (s.value <= 0) continue;
      final sweep = (s.value / total) * math.pi * 2;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start + gap / 2, math.max(0.04, sweep - gap), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => oldDelegate.total != total || oldDelegate.slices != slices;
}

/// Grafik batang vertikal bergaya Apple Screen Time (batang kapsul bulat, lega & bersih).
class SaVerticalBarChart extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<({String label, int value})> items;

  const SaVerticalBarChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = items.fold<int>(1, (m, e) => e.value > m ? e.value : m);

    return SaBentoCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.3),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: SaColors.muted),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 152,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${items[i].value}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: i == items.length - 1 ? SaColors.accentBlue : SaColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: LayoutBuilder(
                                builder: (ctx, c) {
                                  final ratio = items[i].value / maxVal;
                                  final barH = math.max(10.0, c.maxHeight * ratio);
                                  final isLatest = i == items.length - 1;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeOutCubic,
                                    width: 24,
                                    height: barH,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: isLatest ? SaColors.navyAnchor : const Color(0xFFCBD5E1),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: i == items.length - 1 ? FontWeight.w700 : FontWeight.w600,
                              color: i == items.length - 1 ? SaColors.ink : SaColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
