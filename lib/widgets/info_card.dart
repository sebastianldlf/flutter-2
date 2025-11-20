import 'package:flutter/material.dart';

class InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final Color? color;
  final IconData? icon;

  const InfoCard({
    super.key,
    required this.title,
    required this.value,
    this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color accentColor = color ?? theme.colorScheme.primary;
    final bool withGradient = color != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: withGradient
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accentColor,
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.08),
                    accentColor,
                  ),
                ],
              )
            : null,
        color: withGradient ? null : theme.colorScheme.surface,
        border: Border.all(
          color: accentColor.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w600,
                    color: withGradient
                        ? Colors.white.withValues(alpha: 0.8)
                        : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
              if (icon != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: withGradient
                        ? Colors.white.withValues(alpha: 0.2)
                        : accentColor.withValues(alpha: 0.08),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: withGradient ? Colors.white : accentColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: withGradient ? Colors.white : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

