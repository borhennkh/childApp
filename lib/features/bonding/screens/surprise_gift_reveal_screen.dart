// /gift/:id — full-screen surprise gift reveal animation.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';

class SurpriseGiftRevealScreen extends StatefulWidget {
  const SurpriseGiftRevealScreen({super.key, required this.gift});
  final SurpriseGift gift;

  @override
  State<SurpriseGiftRevealScreen> createState() => _SurpriseGiftRevealScreenState();
}

class _SurpriseGiftRevealScreenState extends State<SurpriseGiftRevealScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<BondingRepository>();
    return Scaffold(
      backgroundColor: const Color(0xFFFFEAA7),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: Tween(begin: 0.85, end: 1.05).animate(
                CurvedAnimation(parent: _c, curve: Curves.easeInOut),
              ),
              child: Icon(
                _opened ? Icons.celebration : Icons.card_giftcard,
                size: 160,
                color: Colors.deepOrange,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _opened ? '+${widget.gift.stars} Stars!' : 'You got a surprise!',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            if (_opened && widget.gift.voiceNote.isNotEmpty) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text('"${widget.gift.voiceNote}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
              ),
            ],
            const SizedBox(height: 36),
            ElevatedButton.icon(
              icon: const Icon(Icons.favorite),
              label: Text(_opened ? 'Yay!' : 'Open it!'),
              onPressed: () async {
                if (!_opened) {
                  setState(() => _opened = true);
                  await repo.markGiftSeen(widget.gift.id);
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
