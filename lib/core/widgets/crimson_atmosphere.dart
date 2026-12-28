import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Atmospheric obsidian background with the signature deep crimson radial glow
/// fading smoothly down from the top center of the screen.
class CrimsonBackdrop extends StatelessWidget {
  final Widget child;
  final Color glowColor;
  final double glowHeight;

  const CrimsonBackdrop({
    super.key,
    required this.child,
    this.glowColor = AppTheme.burgundyDeep,
    this.glowHeight = 360,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: ColoredBox(color: AppTheme.scaffoldBackgroundColor),
        ),
        Positioned(
          top: -80,
          left: -60,
          right: -60,
          height: glowHeight + 80,
          child: RepaintBoundary(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.45),
                    radius: 0.95,
                    colors: [
                      glowColor.withValues(alpha: 0.92),
                      glowColor.withValues(alpha: 0.38),
                      AppTheme.scaffoldBackgroundColor.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Circular translucent glass icon button matching the top header style.
class GlassCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;
  final Color iconColor;

  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 42,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: Colors.white.withValues(alpha: 0.07),
      shape: CircleBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Pill-shaped grouped action icons on the right side of the header.
class GlassActionPill extends StatelessWidget {
  final List<Widget> children;

  const GlassActionPill({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Iconic hero balance with bold white integer digits and muted decimal part,
/// e.g. `18,813` `.00` `INR`, plus optional eye-toggle privacy mask.
class SplitDecimalBalance extends StatelessWidget {
  final double amount;
  final String currencyLabel;
  final bool hidden;
  final double fontSize;
  final Color integerColor;
  final Color decimalColor;

  const SplitDecimalBalance({
    super.key,
    required this.amount,
    this.currencyLabel = 'INR',
    this.hidden = false,
    this.fontSize = 38,
    this.integerColor = Colors.white,
    this.decimalColor = const Color(0xFF6B7280),
  });

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '₹ ••••••',
            style: TextStyle(
              color: integerColor,
              fontSize: fontSize * 0.85,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
        ],
      );
    }

    final formatted = NumberFormat('#,##,##0.00', 'en_IN').format(amount.abs());
    final dotIndex = formatted.indexOf('.');
    final intPart = dotIndex >= 0 ? formatted.substring(0, dotIndex) : formatted;
    final decPart = dotIndex >= 0 ? formatted.substring(dotIndex) : '.00';
    final prefix = amount < -0.005 ? '-' : '';

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$prefix₹$intPart',
              style: TextStyle(
                color: integerColor,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            TextSpan(
              text: decPart,
              style: TextStyle(
                color: decimalColor,
                fontSize: fontSize * 0.82,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (currencyLabel.isNotEmpty)
              TextSpan(
                text: '  $currencyLabel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: fontSize * 0.36,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Circular quick-action button styled like the signature action dock
/// (vibrant crimson primary button + dark glass secondary buttons).
class CircularQuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  final Color? primaryColor;

  const CircularQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
    this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isPrimary
        ? (primaryColor ?? AppTheme.primaryColor)
        : Colors.white.withValues(alpha: 0.08);
    final border = isPrimary
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.1);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bg,
                gradient: isPrimary
                    ? LinearGradient(
                        colors: [
                          primaryColor ?? AppTheme.primaryBright,
                          (primaryColor ?? AppTheme.primaryColor)
                              .withValues(alpha: 0.88),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                border: Border.all(color: border, width: 1),
                boxShadow: isPrimary
                    ? [
                        BoxShadow(
                          color: (primaryColor ?? AppTheme.primaryColor)
                              .withValues(alpha: 0.42),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              style: TextStyle(
                color: isPrimary ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Top header bar reused across the 5 main tabs: circular button on left,
/// centered title, and translucent pill action group on right.
class VaultHeaderBar extends StatelessWidget {
  final String title;
  final VoidCallback onSettingsTap;
  final List<Widget> rightActions;

  const VaultHeaderBar({
    super.key,
    required this.title,
    required this.onSettingsTap,
    this.rightActions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(
          children: [
            GlassCircleButton(
              icon: Icons.person_outline_rounded,
              tooltip: 'Settings',
              onPressed: onSettingsTap,
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (rightActions.isNotEmpty)
              GlassActionPill(children: rightActions)
            else
              const SizedBox(width: 42),
          ],
        ),
      ),
    );
  }
}
