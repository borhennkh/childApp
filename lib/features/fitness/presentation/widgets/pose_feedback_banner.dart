import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';

/// A playful floating banner that slides up when [message] is non-null.
///
/// Currently shows simulated feedback messages.
/// Structure is ready to display real pose feedback once native integration
/// is added — just pass the message string from the platform channel.
class PoseFeedbackBanner extends StatelessWidget {
  final String? message;

  const PoseFeedbackBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final visible = message != null && message!.isNotEmpty;

    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 2.2),
      duration: Duration(milliseconds: visible ? 340 : 220),
      curve: visible ? Curves.easeOutBack : Curves.easeIn,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: Duration(milliseconds: visible ? 260 : 160),
        child: Align(
          child: Text(
            message ?? '',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.2,
              shadows: [
                const Shadow(
                  color: Colors.black54,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
                Shadow(
                  color: AppTheme.gradientStart.withValues(alpha: 0.6),
                  blurRadius: 20,
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
