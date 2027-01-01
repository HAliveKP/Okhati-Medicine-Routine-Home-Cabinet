import 'package:cloud_functions/cloud_functions.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// App help is available without sending a message to the assistant service.
class MediGuideView extends StatefulWidget {
  const MediGuideView({super.key});

  @override
  State<MediGuideView> createState() => _MediGuideViewState();
}

class _MediGuideViewState extends State<MediGuideView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<({String text, bool user})> _messages = [];
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    final message = text.trim();
    if (message.isEmpty || _sending || message.length > 1000) return;
    setState(() {
      _messages.add((text: message, user: true));
      _sending = true;
      _input.clear();
    });
    _scrollDown();
    String reply;
    try {
      final result =
          await FirebaseFunctions.instance.httpsCallable('aiProxy').call(
        <String, dynamic>{'task': 'chat', 'message': message},
      );
      final data = result.data;
      reply = data is Map && data['reply'] is String
          ? data['reply'] as String
          : 'MediGuide could not load a reply. Please try again.';
    } catch (_) {
      reply = _localHelp(message);
    }
    if (!mounted) return;
    setState(() {
      _messages.add((text: reply, user: false));
      _sending = false;
    });
    _scrollDown();
  }

  String _localHelp(String message) {
    final text = message.toLowerCase();
    if (RegExp(
      r'diagnos|dos(e|age|ing)|symptom|interact|prescri|should i|how much|side effect|overdose|treat|cure|औषधि कति|कति खाने',
    ).hasMatch(text)) {
      return 'Please ask a doctor or pharmacist about symptoms, doses and medicine interactions. MediGuide can help with app navigation.';
    }
    if (text.contains('remind') || text.contains('schedule')) {
      return 'Open Cabinet, select a medicine, and edit its schedule to set reminder times.';
    }
    if (text.contains('add') || text.contains('cabinet')) {
      return 'Open Cabinet and tap Add medicine. Enter the medicine details or scan its package, then review and save.';
    }
    if (text.contains('history') || text.contains('week')) {
      return 'Open History to review dose logs and export your report. Weekly insight is available from the Today screen.';
    }
    if (text.contains('family') || text.contains('invite')) {
      return 'Open Family to view members or create and share an invitation.';
    }
    return 'MediGuide is offline right now. Use Today for doses, Cabinet for medicines, Family for sharing and More for settings.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MediGuide')),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.health_and_safety_outlined),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Help with Okhati. For medical advice, contact your doctor or pharmacist. Messages may be sent to the assistant service.',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: Text('What would you like help with today?'),
                    ),
                  ),
                  if (_messages.isEmpty)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final prompt in const [
                          'How do I add a medicine?',
                          'How do I set reminders?',
                          'Where is my history?',
                        ])
                          ActionChip(
                            label: Text(prompt),
                            onPressed: () => _send(prompt),
                          ),
                      ],
                    ),
                  for (final message in _messages)
                    Align(
                      alignment: message.user
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .82,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: message.user
                              ? AppColors.primaryTint
                              : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(message.text),
                      ),
                    ),
                  if (_sending)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('MediGuide is replying…'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      maxLength: 1000,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Ask about Okhati',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _sending ? null : () => _send(_input.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
