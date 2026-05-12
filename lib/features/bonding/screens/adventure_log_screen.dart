// /adventure-log — chronological log of completed co-adventures.

import 'package:flutter/material.dart';

import '../data/bonding_api.dart';
import '../models/bonding_models.dart';

class AdventureLogScreen extends StatefulWidget {
  const AdventureLogScreen({super.key, required this.pairingId});
  final String pairingId;

  @override
  State<AdventureLogScreen> createState() => _AdventureLogScreenState();
}

class _AdventureLogScreenState extends State<AdventureLogScreen> {
  final _api = BondingApi();
  late Future<List<CoAdventure>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.adventureLog(widget.pairingId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adventure Log')),
      body: FutureBuilder<List<CoAdventure>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const Center(child: Text('No adventures yet. Pick one from the Hub!'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final a = items[i];
              return ListTile(
                leading: Icon(_iconFor(a.status), color: _colorFor(a.status)),
                title: Text(a.title),
                subtitle: Text(a.description),
                trailing: Text(a.status,
                    style: const TextStyle(fontSize: 11, color: Colors.black54)),
              );
            },
          );
        },
      ),
    );
  }

  IconData _iconFor(String s) {
    switch (s) {
      case 'VERIFIED':
        return Icons.check_circle;
      case 'CHILD_DONE':
        return Icons.hourglass_top;
      case 'EXPIRED':
        return Icons.cancel;
      default:
        return Icons.adjust;
    }
  }

  Color _colorFor(String s) {
    switch (s) {
      case 'VERIFIED':
        return Colors.green;
      case 'CHILD_DONE':
        return Colors.amber;
      case 'EXPIRED':
        return Colors.grey;
      default:
        return Colors.blueAccent;
    }
  }
}
