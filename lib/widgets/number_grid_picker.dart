import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';

enum GridHintMode { none, frequency, delay }

class NumberGridPicker extends StatelessWidget {
  const NumberGridPicker({
    super.key,
    required this.selected,
    required this.onToggle,
    this.lottery = LotteryType.megasena,
    this.maxSelection = 20,
    this.stats,
    this.hintMode = GridHintMode.none,
    this.highlightNumbers = const {},
  });

  final Set<int> selected;
  final ValueChanged<int> onToggle;
  final LotteryType lottery;
  final int maxSelection;
  final HistoryStats? stats;
  final GridHintMode hintMode;
  final Set<int> highlightNumbers;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pool = lottery.poolSize;
    final cols = lottery.gridColumns;
    final brand = lottery.brandColor;
    final brandDark = lottery.brandDarkColor;

    int minFreq = 0, maxFreq = 1, maxDelay = 1;
    if (stats != null && stats!.totalDraws > 0) {
      minFreq = stats!.leastFrequent.first.frequency;
      maxFreq = stats!.mostFrequent.first.frequency;
      maxDelay = stats!.mostDelayed.first.delay.clamp(1, 999);
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: cols == 5 ? 1.15 : 1.05,
      ),
      itemCount: pool,
      itemBuilder: (context, index) {
        final number = index + 1;
        final isSelected = selected.contains(number);
        final isHighlighted = highlightNumbers.contains(number);
        final stat = stats?.byNumber[number];

        String? subLabel;
        Color? hintTint;
        if (stat != null && hintMode == GridHintMode.frequency) {
          subLabel = '${stat.frequency}x';
          final norm =
              ((stat.frequency - minFreq) / (maxFreq - minFreq).clamp(1, 9999))
                  .clamp(0.0, 1.0);
          hintTint = Color.lerp(
            const Color(0xFF4BA3E3),
            const Color(0xFFE65100),
            norm,
          );
        } else if (stat != null && hintMode == GridHintMode.delay) {
          subLabel = '${stat.delay}a';
          final norm = (stat.delay / maxDelay).clamp(0.0, 1.0);
          hintTint = Color.lerp(brand, const Color(0xFFD93025), norm);
        }

        Color bg;
        Color fg;
        Color borderColor;

        if (isSelected) {
          bg = brand;
          fg = Colors.white;
          borderColor = brandDark;
        } else if (isHighlighted) {
          bg = MegaColors.gold.withValues(alpha: isDark ? 0.25 : 0.22);
          fg = isDark ? MegaColors.gold : MegaColors.goldDark;
          borderColor = MegaColors.gold;
        } else if (hintTint != null && hintMode != GridHintMode.none) {
          bg = hintTint.withValues(alpha: isDark ? 0.22 : 0.12);
          fg = isDark ? Colors.white : const Color(0xFF132218);
          borderColor = hintTint.withValues(alpha: 0.45);
        } else {
          bg = isDark ? MegaColors.cardDarkElevated : Colors.white;
          fg = isDark ? const Color(0xFFDCEBE0) : const Color(0xFF1A2E21);
          borderColor = isDark
              ? const Color(0xFF2B4133)
              : const Color(0xFFD4E2D8);
        }

        return InkWell(
          onTap: () {
            if (!isSelected && selected.length >= maxSelection) {
              HapticFeedback.heavyImpact();
              return;
            }
            HapticFeedback.selectionClick();
            onToggle(number);
          },
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: brand.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  pad2(number),
                  style: TextStyle(
                    fontSize: cols == 5 ? 17 : 15,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    color: fg,
                    height: 1,
                  ),
                ),
                if (subLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subLabel,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.9)
                          : (hintTint ?? fg.withValues(alpha: 0.7)),
                      height: 1,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
