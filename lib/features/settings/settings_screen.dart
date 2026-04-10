import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/character_service.dart';
import '../../core/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Mirror of CharacterService.notifier — drives the local UI only.
  late String _selectedCharacter;

  @override
  void initState() {
    super.initState();
    // Capitalise for display ('orson' → 'Orson')
    final raw = CharacterService.notifier.value;
    _selectedCharacter = raw[0].toUpperCase() + raw.substring(1);
  }

  void _selectCharacter(String displayName) {
    setState(() => _selectedCharacter = displayName);
    CharacterService.save(displayName.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.skyBackground,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _BackButton(onTap: () => Navigator.of(context).pop()),
              ),

              const SizedBox(height: 36),

              // ── Title ────────────────────────────────────────────────────
              Center(
                child: Text(
                  'Settings',
                  style: GoogleFonts.nunito(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                    shadows: [
                      Shadow(
                        color: const Color(0xFF6366F1).withOpacity(0.6),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 52),

              // ── Section label ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(
                  'Choose your friend',
                  style: GoogleFonts.nunito(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withOpacity(0.55),
                    letterSpacing: 0.4,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Character cards ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: _CharacterCard(
                        name: 'Orson',
                        imagePath: 'lib/assets/images/Avatars/Orson.png',
                        accentColor: const Color(0xFF8B5CF6),
                        selected: _selectedCharacter == 'Orson',
                        floatDelay: Duration.zero,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _selectCharacter('Orson');
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _CharacterCard(
                        name: 'Merv',
                        imagePath: 'lib/assets/images/Avatars/Merv.png',
                        accentColor: const Color(0xFFF59E0B),
                        selected: _selectedCharacter == 'Merv',
                        floatDelay: const Duration(milliseconds: 700),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _selectCharacter('Merv');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Back button
// ─────────────────────────────────────────────────────────────────────────────
class _BackButton extends StatefulWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  State<_BackButton> createState() => _BackButtonState();
}

class _BackButtonState extends State<_BackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: _pressed
            ? const Duration(milliseconds: 80)
            : const Duration(milliseconds: 380),
        curve: _pressed ? Curves.easeIn : Curves.elasticOut,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.08),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(0.06),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white.withOpacity(0.85),
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Character card — real avatar image with floating animation and radial halo
// ─────────────────────────────────────────────────────────────────────────────
class _CharacterCard extends StatefulWidget {
  final String name;
  final String imagePath;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;
  final Duration floatDelay;

  const _CharacterCard({
    required this.name,
    required this.imagePath,
    required this.accentColor,
    required this.selected,
    required this.onTap,
    required this.floatDelay,
  });

  @override
  State<_CharacterCard> createState() => _CharacterCardState();
}

class _CharacterCardState extends State<_CharacterCard>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _floatCtrl;
  late final Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _floatAnim = Tween<double>(begin: 2.0, end: -4.0).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );
    // Stagger so the two cards don't move in unison
    Future.delayed(widget.floatDelay, () {
      if (mounted) _floatCtrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      // Outer scale: selected lift (1.05 when selected)
      child: AnimatedScale(
        scale: widget.selected ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        // Inner scale: press feedback
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration: _pressed
              ? const Duration(milliseconds: 80)
              : const Duration(milliseconds: 420),
          curve: _pressed ? Curves.easeIn : Curves.elasticOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            height: 210,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              // Same base for both cards — never tinted by character color
              color: Colors.white.withOpacity(0.06),
              border: Border.all(
                color: widget.selected
                    ? widget.accentColor.withOpacity(0.70)
                    : Colors.white.withOpacity(0.10),
                width: widget.selected ? 2.0 : 1.0,
              ),
              boxShadow: widget.selected
                  ? [
                      // Soft colored glow from the border outward
                      BoxShadow(
                        color: widget.accentColor.withOpacity(0.28),
                        blurRadius: 24,
                        spreadRadius: 0,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // ── Avatar + halo (floats) ────────────────────────────────
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _floatAnim,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: child,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Radial halo behind avatar
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 260),
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      widget.accentColor.withOpacity(
                                          widget.selected ? 0.38 : 0.14),
                                      widget.accentColor.withOpacity(0.0),
                                    ],
                                    stops: const [0.35, 1.0],
                                  ),
                                ),
                              ),
                              // Avatar image with drop shadow
                              Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.22),
                                      blurRadius: 16,
                                      spreadRadius: 0,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    widget.imagePath,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.name,
                          style: GoogleFonts.nunito(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: widget.selected
                                ? Colors.white
                                : Colors.white.withOpacity(0.45),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Selected checkmark badge ──────────────────────────────
                Positioned(
                  top: 12,
                  right: 12,
                  child: AnimatedScale(
                    scale: widget.selected ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.elasticOut,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.accentColor,
                        boxShadow: [
                          BoxShadow(
                            color: widget.accentColor.withOpacity(0.55),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
