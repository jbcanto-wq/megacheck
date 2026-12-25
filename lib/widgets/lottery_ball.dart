import 'package:material_ui/material_ui.dart';

import '../services/formatters.dart';
import '../theme/app_theme.dart';

enum BallVariant {
  emerald,
  purple,
  gold,
  amber,
  muted,
  danger,
  outlined,
  whiteOnGreen,
}

class LotteryBall extends StatelessWidget {
  const LotteryBall({
    super.key,
    required this.number,
    this.size = 40,
    this.variant = BallVariant.emerald,
    this.onTap,
    this.showShadow = true,
  });

  final int number;
  final double size;
  final BallVariant variant;
  final VoidCallback? onTap;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    List<Color> gradient;
    Color textColor;
    Border? border;
    Color shadowColor = Colors.black.withValues(alpha: 0.18);

    switch (variant) {
      case BallVariant.emerald:
        gradient = const [Color(0xFF1CC56A), Color(0xFF009739), Color(0xFF006728)];
        textColor = Colors.white;
        shadowColor = MegaColors.primary.withValues(alpha: 0.32);
      case BallVariant.purple:
        gradient = const [Color(0xFFD654CD), Color(0xFF930089), Color(0xFF5A0054)];
        textColor = Colors.white;
        shadowColor = const Color(0xFF930089).withValues(alpha: 0.32);
      case BallVariant.gold:
        gradient = const [Color(0xFFFFCF5C), Color(0xFFF5A623), Color(0xFFC27209)];
        textColor = const Color(0xFF2D1B00);
        shadowColor = MegaColors.gold.withValues(alpha: 0.38);
      case BallVariant.amber:
        gradient = const [Color(0xFFFFE599), Color(0xFFF2C94C), Color(0xFFC99B1D)];
        textColor = const Color(0xFF2F2300);
        shadowColor = const Color(0xFFD4A017).withValues(alpha: 0.3);
      case BallVariant.danger:
        gradient = const [Color(0xFFF2645A), Color(0xFFD93025), Color(0xFF9C1B12)];
        textColor = Colors.white;
        shadowColor = MegaColors.danger.withValues(alpha: 0.32);
      case BallVariant.muted:
        gradient = isDark
            ? const [Color(0xFF2B3D32), Color(0xFF1F2D24)]
            : const [Color(0xFFE5ECE7), Color(0xFFD0DBD3)];
        textColor = isDark ? const Color(0xFF8FA496) : const Color(0xFF5A6B60);
        shadowColor = Colors.black.withValues(alpha: 0.08);
      case BallVariant.outlined:
        gradient = isDark
            ? const [Color(0xFF16241B), Color(0xFF16241B)]
            : const [Colors.white, Colors.white];
        textColor = isDark ? MegaColors.emeraldLight : MegaColors.primaryDark;
        border = Border.all(
          color: isDark ? MegaColors.emeraldLight : MegaColors.primary,
          width: 1.5,
        );
        shadowColor = Colors.transparent;
      case BallVariant.whiteOnGreen:
        gradient = const [Color(0xFFFFFFFF), Color(0xFFEBF5EE)];
        textColor = const Color(0xFF1A2B20);
        shadowColor = Colors.black.withValues(alpha: 0.2);
    }

    final ball = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.32, -0.36),
          radius: 0.92,
          colors: gradient,
        ),
        border: border,
        boxShadow: showShadow && shadowColor.a > 0
            ? [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: size * 0.22,
                  offset: Offset(0, size * 0.08),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        pad2(number),
        style: TextStyle(
          color: textColor,
          fontSize: size * 0.39,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          height: 1,
        ),
      ),
    );

    if (onTap == null) return ball;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: ball,
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
    this.fontSize = 11.5,
  });

  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
