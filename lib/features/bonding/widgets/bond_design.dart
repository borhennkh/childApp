// Shared design tokens for the child-app bonding/scoring screens.
//
// Goal: match the home screen's game-y vibe (vibrant gradients, soft shadows,
// rounded corners, big icons) instead of generic Material defaults. Each
// screen pulls its own gradient flavour from BondPalette so the trophy room
// reads "purple", quests read "amber", vault reads "pink" etc. — keeping
// the visual link to the corresponding home-screen button colour.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BondPalette {
  BondPalette._();

  // ── Hero gradients (match the home-screen button colours) ──────────────
  static const purpleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
  );
  static const amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
  );
  static const pinkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEC4899), Color(0xFFDB2777)],
  );
  static const tealGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
  );

  // ── Solid accent colours (the gradient anchors) ─────────────────────────
  static const purple = Color(0xFF8B5CF6);
  static const purpleDark = Color(0xFF6D28D9);
  static const amber = Color(0xFFF59E0B);
  static const amberDark = Color(0xFFD97706);
  static const pink = Color(0xFFEC4899);
  static const pinkDark = Color(0xFFDB2777);
  static const teal = Color(0xFF14B8A6);
  static const tealDark = Color(0xFF0D9488);

  // ── Surface / text ─────────────────────────────────────────────────────
  static const bg = Color(0xFFFAF7FF);              // very faint purple wash
  static const cardBg = Colors.white;
  static const textPrimary = Color(0xFF1F1B3A);     // near-black, slight purple
  static const textSecondary = Color(0xFF6B6789);
  static const textMuted = Color(0xFFB0AECA);
  static const divider = Color(0xFFEDE9F7);

  // ── Currency colours ───────────────────────────────────────────────────
  static const starGold = Color(0xFFFFB800);
  static const gemBlue = Color(0xFF3B82F6);
}

class BondText {
  BondText._();

  static TextStyle hero({double size = 28, Color color = Colors.white}) =>
      GoogleFonts.fredoka(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.1,
      );

  static TextStyle title({double size = 18, Color? color}) =>
      GoogleFonts.fredoka(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color ?? BondPalette.textPrimary,
        height: 1.2,
      );

  static TextStyle body({double size = 14, Color? color}) =>
      GoogleFonts.nunito(
        fontSize: size,
        fontWeight: FontWeight.w500,
        color: color ?? BondPalette.textSecondary,
      );

  static TextStyle label({double size = 12, Color? color, FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.nunito(
        fontSize: size,
        fontWeight: weight,
        color: color ?? BondPalette.textPrimary,
        letterSpacing: 0.3,
      );
}

/// Hero header with a gradient background, optional emoji + title + subtitle,
/// and a "close" button on the right that pops the route. Use as the top of
/// every bonding screen so the kid sees consistent navigation chrome.
class BondHero extends StatelessWidget {
  const BondHero({
    super.key,
    required this.title,
    required this.gradient,
    this.subtitle,
    this.emoji,
    this.trailing,
    this.bottom,
    this.height = 200,
  });

  final String title;
  final String? subtitle;
  final String? emoji;
  final LinearGradient gradient;
  final Widget? trailing;
  final Widget? bottom;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
          ),
          // Decorative blobs
          Positioned(
            top: -40,
            right: -30,
            child: _blob(110, Colors.white.withOpacity(0.10)),
          ),
          Positioned(
            bottom: 30,
            left: -20,
            child: _blob(60, Colors.white.withOpacity(0.08)),
          ),
          // Content
          Padding(
            padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 20,
                right: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _CircleIconBtn(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    if (trailing != null) trailing!,
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (emoji != null) ...[
                      Text(emoji!, style: const TextStyle(fontSize: 36)),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: BondText.hero(size: 26)),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle!,
                              style: BondText.body(
                                size: 13,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (bottom != null) ...[
                  const Spacer(),
                  bottom!,
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _CircleIconBtn extends StatelessWidget {
  const _CircleIconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.20),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

/// Reusable shimmer-like skeleton tile for loading states. Pulses opacity to
/// avoid pulling in a heavy shimmer package.
class BondSkeleton extends StatefulWidget {
  const BondSkeleton({
    super.key,
    this.height = 16,
    this.width = double.infinity,
    this.radius = 8,
  });
  final double height;
  final double width;
  final double radius;

  @override
  State<BondSkeleton> createState() => _BondSkeletonState();
}

class _BondSkeletonState extends State<BondSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = (_ctrl.value * 0.5) + 0.25;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: BondPalette.purple.withOpacity(t * 0.15),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Centered empty-state widget with a big emoji, headline, hint, and an
/// optional CTA button. Used when a kid has no quests, no kudos, no badges
/// yet, etc.
class BondEmptyState extends StatelessWidget {
  const BondEmptyState({
    super.key,
    required this.emoji,
    required this.title,
    this.hint,
    this.ctaLabel,
    this.onCta,
  });

  final String emoji;
  final String title;
  final String? hint;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BondPalette.purple.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 56)),
            ),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style: BondText.title(size: 18)),
            if (hint != null) ...[
              const SizedBox(height: 8),
              Text(hint!,
                  textAlign: TextAlign.center,
                  style: BondText.body(size: 13)),
            ],
            if (ctaLabel != null && onCta != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onCta,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BondPalette.purple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(ctaLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rounded card with soft shadow + 20-radius corners. The standard
/// container for any "content tile" on bonding screens.
class BondCard extends StatelessWidget {
  const BondCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? BondPalette.cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: BondPalette.purple.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: card,
      ),
    );
  }
}
