// /vault — child-facing animated vault progress tracker.
// Age-adaptive via AgeAdaptiveWidgetFactory.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../widgets/age_adaptive_factory.dart';

class FamilyVaultScreen extends StatelessWidget {
  const FamilyVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<BondingRepository>();
    final vault = repo.vault;
    final factory = AgeAdaptiveWidgetFactory(repo.ageGroup);

    return Scaffold(
      appBar: AppBar(title: const Text('Family Vault')),
      body: RefreshIndicator(
        onRefresh: repo.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (vault == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: Center(child: Text('No active vault yet.')),
              )
            else
              factory.buildVaultTracker(
                current: vault.currentBondTokens,
                target: vault.targetBondTokens,
                description: vault.description,
                reward: vault.realWorldReward,
              ),
            const SizedBox(height: 16),
            const Text('Recent BondTokens', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            // The contribution log is fetched lazily by the repository when
            // the vault is opened; the inline summary is enough for now.
            const Text('Each Sync Day, kindness act and Co-Adventure win adds tokens.'),
          ],
        ),
      ),
    );
  }
}
