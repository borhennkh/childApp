import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

/// Home page with Rive animated mascot character.
/// Uses Data Binding (ViewModel) to fire triggers:
/// anim_wave, anim_happy, anim_sad, anim_angry, anim_idle, etc.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final FileLoader _fileLoader;

  // ViewModel trigger references
  ViewModelInstanceTrigger? _waveTrigger;
  ViewModelInstanceTrigger? _happyTrigger;
  ViewModelInstanceTrigger? _sadTrigger;
  ViewModelInstanceTrigger? _angryTrigger;
  ViewModelInstanceTrigger? _idleTrigger;

  bool _triggersReady = false;

  @override
  void initState() {
    super.initState();
    _fileLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );
  }

  @override
  void dispose() {
    _fileLoader.dispose();
    super.dispose();
  }

  /// Called when the RiveWidgetBuilder finishes loading.
  /// Grabs ViewModel trigger references via Data Binding.
  void _onRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) {
      debugPrint('❌ No ViewModelInstance found');
      return;
    }

    _waveTrigger = vmi.trigger('anim_wave');
    _happyTrigger = vmi.trigger('anim_happy');
    _sadTrigger = vmi.trigger('anim_sad');
    _angryTrigger = vmi.trigger('anim_angry');
    _idleTrigger = vmi.trigger('anim_idle');

    _triggersReady = true;

    debugPrint('✅ Rive ViewModel triggers loaded: '
        'wave=${_waveTrigger != null}, '
        'happy=${_happyTrigger != null}, '
        'sad=${_sadTrigger != null}, '
        'angry=${_angryTrigger != null}, '
        'idle=${_idleTrigger != null}');

    // Auto-wave on first load, then return to idle
    // Small delay to ensure state machine is fully ready
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_waveTrigger != null) {
        _waveTrigger!.trigger();
        debugPrint('👋 Auto-triggered wave animation');
        
        // Return to idle after wave animation completes
        Timer(const Duration(milliseconds: 2500), () {
          _idleTrigger?.trigger();
          debugPrint('🔄 Returned to idle after wave');
        });
      }
    });
  }

  void _fireEmotion(ViewModelInstanceTrigger? t) {
    if (!_triggersReady || t == null) return;
    t.trigger();
    debugPrint('🎭 Fired trigger');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    
    // Mascot sizing and positioning
    final mascotWidth = 322.0; // 15% bigger (280 * 1.15)
    final mascotBottom = size.height * 0.35; // Position on background's carpet

    return Scaffold(
      body: Stack(
        children: [
          // Background image - full screen (includes the room carpet)
          Positioned.fill(
            child: Image.asset(
              'lib/assets/backgrounds/day/day_room_bg.png',
              fit: BoxFit.fill,
            ),
          ),

          // Mascot character - standing on the background's carpet
          Positioned(
            bottom: mascotBottom,
            left: (size.width - mascotWidth) / 2,
            child: GestureDetector(
              onTap: () {
                debugPrint('🖱️ Mascot tapped!');
                _fireEmotion(_waveTrigger);
              },
              child: SizedBox(
                width: mascotWidth,
                height: mascotWidth,
                child: RiveWidgetBuilder(
                  fileLoader: _fileLoader,
                  stateMachineSelector: const StateMachineNamed('Animations'),
                  dataBind: const AutoBind(),
                  onLoaded: _onRiveLoaded,
                  builder: (context, state) {
                    if (state is RiveLoaded) {
                      return RiveWidget(
                        controller: state.controller,
                        fit: Fit.contain,
                      );
                    }
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Bottom carpet overlay - FIXED at bottom for button placement
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: size.height * 0.3,
            child: Image.asset(
              'lib/assets/backgrounds/day/day_bottom_carpet.png',
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}
