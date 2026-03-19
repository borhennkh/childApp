import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Animation;

import '../animations/character_animation_controller.dart';

/// A peek overlay that slides Orson in from the right edge of the screen.
///
/// Placement: bottom-right corner, outside the canvas GestureDetector.
/// The widget is fully wrapped in [IgnorePointer] so it never steals touch
/// events from the drawing canvas.
///
/// Wire-up:
///   1. Pass in the [CharacterAnimationController] and [isVisible] flag.
///   2. The controller's [FileLoader] is reused here — no second asset load.
///   3. When Rive finishes loading, [_onRiveLoaded] calls [controller.attach].
class OrsonPeekOverlay extends StatelessWidget {
  const OrsonPeekOverlay({
    super.key,
    required this.controller,
    required this.isVisible,
  });

  final CharacterAnimationController controller;
  final bool isVisible;

  void _onRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) {
      debugPrint('❌ OrsonPeekOverlay: no ViewModelInstance');
      return;
    }
    controller.attach(vmi);
    debugPrint('✅ OrsonPeekOverlay: Rive loaded, controller attached');
  }

  @override
  Widget build(BuildContext context) {
    // Character size: ~130 px wide.
    // Slide-in: translate from (0.4, 0) → (0, 0) so only ~60 % is visible
    // when fully "in" — giving the peeking effect without covering the canvas.
    const double charSize   = 169.0;
    const double peekOffset = 68.0; // how much stays off the right edge

    return Positioned(
      // Sits above the bottom panel (~110 px) + safe area. Adjust if needed.
      bottom: 120,
      right: -peekOffset,
      child: IgnorePointer(
        child: AnimatedSlide(
          offset: isVisible ? Offset.zero : const Offset(1.2, 0),
          duration: const Duration(milliseconds: 420),
          curve: isVisible ? Curves.easeOutBack : Curves.easeIn,
          child: AnimatedOpacity(
            opacity: isVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: SizedBox(
              width: charSize,
              height: charSize,
              child: RiveWidgetBuilder(
                fileLoader: controller.fileLoader,
                stateMachineSelector:
                    const StateMachineNamed('Animations'),
                dataBind: const AutoBind(),
                onLoaded: _onRiveLoaded,
                builder: (context, state) {
                  if (state is RiveLoaded) {
                    return RiveWidget(
                      controller: state.controller,
                      fit: Fit.contain,
                    );
                  }
                  // Show nothing while the asset loads —
                  // the slide-in animation handles the entrance timing.
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
