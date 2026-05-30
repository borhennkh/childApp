// "How are you feeling today?" — a gentle, once-a-day mood check-in for the kid.
// Self-contained: checks whether today is done, shows 5 friendly faces, and
// thanks the child after they tap. Never nags.

import 'package:flutter/material.dart';

import '../data/wellbeing_api.dart';

class MoodCheckinCard extends StatefulWidget {
  const MoodCheckinCard({super.key, required this.childId});
  final String childId;

  @override
  State<MoodCheckinCard> createState() => _MoodCheckinCardState();
}

class _MoodCheckinCardState extends State<MoodCheckinCard> {
  static const _faces = ['😢', '🙁', '😐', '🙂', '😄'];
  static const _labels = ['Very sad', 'Sad', 'Okay', 'Good', 'Great'];

  bool _loading = true;
  bool _done = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (widget.childId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    final done = await WellbeingApi().checkedInToday(widget.childId);
    if (!mounted) return;
    setState(() {
      _done = done;
      _loading = false;
    });
  }

  Future<void> _pick(int mood) async {
    setState(() => _submitting = true);
    final ok = await WellbeingApi().submitMood(widget.childId, mood);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _done = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || widget.childId.isEmpty) return const SizedBox.shrink();

    return Card(
      color: const Color(0xFFF3EEFF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _done
            ? Row(children: const [
                Icon(Icons.favorite, color: Colors.deepPurple),
                SizedBox(width: 10),
                Expanded(child: Text('Thanks for sharing how you feel today! 💜',
                    style: TextStyle(fontWeight: FontWeight.w600))),
              ])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('How are you feeling today?',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  _submitting
                      ? const Center(child: Padding(
                          padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(5, (i) {
                            return GestureDetector(
                              onTap: () => _pick(i + 1),
                              child: Column(children: [
                                Text(_faces[i], style: const TextStyle(fontSize: 34)),
                                const SizedBox(height: 2),
                                Text(_labels[i], style: const TextStyle(fontSize: 10, color: Colors.black54)),
                              ]),
                            );
                          }),
                        ),
                ],
              ),
      ),
    );
  }
}
