// /kudos — sorted list of received kudos with unread indicator.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';

class KudosInboxScreen extends StatefulWidget {
  const KudosInboxScreen({super.key});

  @override
  State<KudosInboxScreen> createState() => _KudosInboxScreenState();
}

class _KudosInboxScreenState extends State<KudosInboxScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh on open so kudos sent by the parent after launch appear.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BondingRepository>().refreshAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<BondingRepository>();
    final items = repo.kudos.where((k) => k.safetyStatus == 'APPROVED').toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Kindness Inbox')),
      body: RefreshIndicator(
        onRefresh: repo.refreshAll,
        child: items.isEmpty
            ? ListView(children: const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 80, horizontal: 24),
                  child: Center(child: Text('Nothing yet — your grown-up will send something soon!')),
                ),
              ])
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final k = items[i];
                  return ListTile(
                    leading: _iconFor(k),
                    title: Text(k.message ?? _titleFor(k)),
                    subtitle: Text(_relative(k.sentAt)),
                    trailing: k.seenAt == null
                        ? const Icon(Icons.fiber_manual_record, color: Colors.deepPurple, size: 12)
                        : null,
                    onTap: () async {
                      if (k.seenAt == null) {
                        await repo.markKudosSeen(k.id);
                      }
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _iconFor(Kudos k) {
    switch (k.type) {
      case 'STICKER':
        return const Icon(Icons.emoji_emotions, color: Colors.amber, size: 32);
      case 'VOICE_NOTE':
        return const Icon(Icons.mic, color: Colors.deepPurple, size: 32);
      default:
        return const Icon(Icons.celebration, color: Colors.pink, size: 32);
    }
  }

  String _titleFor(Kudos k) {
    switch (k.type) {
      case 'STICKER':
        return 'A sticker from your grown-up';
      case 'VOICE_NOTE':
        return 'Voice note from your grown-up';
      default:
        return 'Kindness';
    }
  }

  String _relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
