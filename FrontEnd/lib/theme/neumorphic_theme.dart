import 'package:flutter/material.dart';

class NeumorphicTheme {
  // --- Colors ---
  static const Color background = Color(0xFFF5F7F6);
  static const Color primary = Color(0xFF22C55E); // Healthy Green
  static const Color secondary = Color(0xFF4ADE80); // Mint Green
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);

  // Macro colors
  static const Color proteinColor = Color(0xFFFF6B6B);
  static const Color fatColor = Color(0xFFF59E0B);
  static const Color carbColor = Color(0xFF8B5CF6);

  // --- Shadows ---
  static List<BoxShadow> get softShadows => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          offset: const Offset(4, 4),
          blurRadius: 10,
          spreadRadius: 0,
        ),
        const BoxShadow(
          color: Colors.white,
          offset: Offset(-4, -4),
          blurRadius: 10,
          spreadRadius: 0,
        ),
      ];

  // --- Decorations ---
  static BoxDecoration get cardDecoration => BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: softShadows,
      );
      
  static BoxDecoration get inputDecoration => BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            offset: const Offset(2, 2),
            blurRadius: 6,
            spreadRadius: 0,
            blurStyle: BlurStyle.inner, // Inset shadow look for input
          ),
          const BoxShadow(
            color: Colors.white,
            offset: Offset(-2, -2),
            blurRadius: 6,
            spreadRadius: 0,
            blurStyle: BlurStyle.inner,
          ),
        ],
      );

  // --- Text Styles ---
  static TextStyle get titleStyle => const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: textPrimary,
      );

  static TextStyle get subtitleStyle => const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: textSecondary,
      );
      
  static TextStyle get bodyStyle => const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: textPrimary,
      );
}

// --- Reusable Global Components ---
class NeuCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  const NeuCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.width,
    this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        padding: padding,
        decoration: NeumorphicTheme.cardDecoration,
        child: child,
      ),
    );
  }
}

class NeuButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isPrimary;
  final Widget? icon;

  const NeuButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isPrimary = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isPrimary ? NeumorphicTheme.primary : NeumorphicTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: NeumorphicTheme.primary.withValues(alpha: 0.3),
                    offset: const Offset(0, 4),
                    blurRadius: 10,
                  )
                ]
              : NeumorphicTheme.softShadows,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              icon!,
              const SizedBox(width: 8),
            ],
            Text(
              text,
              style: TextStyle(
                color: isPrimary ? Colors.white : NeumorphicTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
