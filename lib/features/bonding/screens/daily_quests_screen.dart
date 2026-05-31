// /quests — today's 3 missions for the kid.
//
// Reads from GET /v2/gamification/quests/today/<pairing_id>. Each quest card
// shows emoji + title + progress bar + reward + a "Done!" stamp when the
// reward has already landed in the wallet.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';

class DailyQuestsScreen extends StatefulWidget {
  const DailyQuestsScreen({super.key});

  @override
  State<DailyQuestsScreen> createState() => _DailyQuestsScreenState();
}

class _DailyQuestsScreenState extends State<DailyQuestsScreen> {
  final _api = BondingApi();
  bool _loading = true;
  List<DailyQuest> _quests = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pairingId = context.read<BondingRepository>().pairingId;
    if (pairingId == null) {
      setState(() {
        _error = 'Not signed in yet.';
        _loading = false;
      });
      return;
    }
    try {
      final qs = await _api.todaysQuests(pairingId);
      if (!mounted) return;
      setState(() {
        _quests = qs;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load quests: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's Quests"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(children: const [
                Padding(
                  padding: EdgeInsets.all(80),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ])
            : _error != null
                ? ListView(children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text(_error!)),
                    ),
                  ])
                : _quests.isEmpty
                    ? ListView(children: const [
                        Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: Text('No quests today.')),
                        ),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _quests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _QuestCard(quest: _quests[i]),
                      ),
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});
  final DailyQuest quest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = quest.completed;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(quest.emoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quest.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        quest.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
                if (done)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Done!',
                      style: TextStyle(
                        color: Color(0xFF166534),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: quest.progressFraction,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  done ? Colors.green : const Color(0xFFEC4899),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${quest.progress} / ${quest.target}',
                  style: theme.textTheme.bodySmall,
                ),
                Row(children: [
                  if (quest.rewardStars > 0) ...[
                    const Text('⭐', style: TextStyle(fontSize: 16)),
                    Text(' ${quest.rewardStars}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                  if (quest.rewardGems > 0) ...[
                    const SizedBox(width: 10),
                    const Text('💎', style: TextStyle(fontSize: 16)),
                    Text(' ${quest.rewardGems}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
