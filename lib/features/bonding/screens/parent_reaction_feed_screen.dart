// /reactions — child-facing view of parent reactions. Read-only.
// In v1 it is a simple list view of Kudos sorted by sentAt. A future iteration
// can layer the per-activity overlay badges spec-style.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';

class ParentReactionFeedScreen extends StatelessWidget {
  const ParentReactionFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<BondingRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text("Grown-up's Reactions")),
      body: RefreshIndicator(
        onRefresh: repo.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final k in repo.kudos.where((k) => k.message != null && k.message!.isNotEmpty))
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bolt, color: Colors.amber),
                  title: Text(k.message!),
                  subtitle: Text(_relative(k.sentAt)),
                ),
              ),
            if (repo.kudos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: Text('No reactions yet.')),
              ),
          ],
        ),
      ),
    );
  }

  String _relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
