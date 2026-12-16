import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../logic/expense.dart';
import '../theme.dart';

/// EndShift v3.7 · 8 大账单分类专属工业几何图标
IconData expenseCategoryIcon(ExpenseCategory cat) {
  switch (cat) {
    case ExpenseCategory.dining:
      return Icons.restaurant_sharp;
    case ExpenseCategory.consumption:
      return Icons.shopping_bag_outlined;
    case ExpenseCategory.fare:
      return Icons.commute_sharp;
    case ExpenseCategory.medical:
      return Icons.medical_services_outlined;
    case ExpenseCategory.investment:
      return Icons.trending_up_sharp;
    case ExpenseCategory.education:
      return Icons.menu_book_sharp;
    case ExpenseCategory.bills:
      return Icons.receipt_long_outlined;
    case ExpenseCategory.other:
      return Icons.category_outlined;
  }
}

/// 终末地瑞士工业风 · 分类图标徽章（替代纯数字 01/02 序号）
class ExpenseCategoryIconBox extends StatelessWidget {
  final ExpenseCategory category;
  final double size;
  final double iconSize;
  final bool filled;

  const ExpenseCategoryIconBox({
    super.key,
    required this.category,
    this.size = 36,
    this.iconSize = 18,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final accent = Color(category.colorHex);
    final bg = filled
        ? accent
        : accent.withValues(alpha: pal.isDark ? 0.18 : 0.12);
    final border = filled
        ? accent
        : accent.withValues(alpha: pal.isDark ? 0.55 : 0.42);
    final fg = filled ? Colors.white : accent;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border, width: 1.1),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(
              expenseCategoryIcon(category),
              size: iconSize,
              color: fg,
            ),
          ),
          if (!filled)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 2.5, color: accent),
            ),
        ],
      ),
    );
  }
}

/// 终末地瑞士工业风 · 环形分布图（CustomPaint + 居中总支出 HUD）
class ExpenseDonutSlice {
  final ExpenseCategory category;
  final double amount;
  final Color color;

  const ExpenseDonutSlice({
    required this.category,
    required this.amount,
    required this.color,
  });
}

class ExpenseDonutChart extends StatelessWidget {
  final List<ExpenseDonutSlice> slices;
  final double total;
  final String centerTitle;
  final String centerAmount;
  final String centerSub;
  final double size;
  final double strokeWidth;

  const ExpenseDonutChart({
    super.key,
    required this.slices,
    required this.total,
    required this.centerTitle,
    required this.centerAmount,
    required this.centerSub,
    this.size = 186,
    this.strokeWidth = 22,
  });

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutRingPainter(
              slices: slices,
              total: total,
              strokeWidth: strokeWidth,
              trackColor: pal.subPanel,
              dividerColor: pal.panel,
            ),
          ),
          SizedBox(
            width: size - strokeWidth * 2 - 18,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: pal.ink2,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerAmount,
                    style: EfMono.num(
                      20,
                      weight: FontWeight.w900,
                      color: pal.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  centerSub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: pal.ink2,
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

class _DonutRingPainter extends CustomPainter {
  final List<ExpenseDonutSlice> slices;
  final double total;
  final double strokeWidth;
  final Color trackColor;
  final Color dividerColor;

  _DonutRingPainter({
    required this.slices,
    required this.total,
    required this.strokeWidth,
    required this.trackColor,
    required this.dividerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || slices.isEmpty) return;

    final gapRad = slices.length > 1 ? 0.028 : 0.0;
    double startAngle = -math.pi / 2;

    for (final s in slices) {
      if (s.amount <= 0) continue;
      final frac = (s.amount / total).clamp(0.0, 1.0);
      final rawSweep = frac * 2 * math.pi;
      final sweep = math.max(0.02, rawSweep - gapRad);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = s.color;
      canvas.drawArc(rect, startAngle + gapRad / 2, sweep, false, paint);
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) =>
      oldDelegate.total != total ||
      oldDelegate.slices.length != slices.length ||
      oldDelegate.trackColor != trackColor;
}
