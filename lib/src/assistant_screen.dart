import 'package:flutter/material.dart';

import 'assistant_engine.dart';
import 'brand.dart';
import 'data.dart';

/// No AI API key, private customer data, or write-capable tool is used in this
/// preview. The UI only displays metrics returned for the authorized merchant.
class YakAssistantScreen extends StatefulWidget {
  const YakAssistantScreen({
    super.key,
    required this.repo,
    required this.businessId,
  });

  final BazaarData repo;
  final String businessId;

  @override
  State<YakAssistantScreen> createState() => _YakAssistantScreenState();
}

/// Make the assistant's current capabilities unmistakable to users.
class AssistantSafetyNote extends StatelessWidget {
  const AssistantSafetyNote({super.key});

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, color: Palette.green),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Smart Insights Preview · Read-only answers from your shop data. '
              'This version uses transparent rules, not a connected AI model. '
              'It cannot change inventory or record sales.',
              style: TextStyle(
                color: Palette.ink,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ConversationTurn {
  const _ConversationTurn(this.question, this.reply);
  final String question;
  final AssistantReply reply;
}

class _YakAssistantScreenState extends State<YakAssistantScreen> {
  final _question = TextEditingController();
  final _turns = <_ConversationTurn>[];
  late Future<Map<String, dynamic>> _metrics;

  static const _suggestions = [
    'How much did I sell today?',
    'Sales in the last 7 days',
    'What should I restock?',
    'Which products sold best?',
    'Any pending reservations?',
    'How much credit is outstanding?',
  ];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _metrics = widget.repo.assistantMetrics(widget.businessId);
  }

  void _refresh() => setState(() {
    _turns.clear(); // Never display results using stale data after refresh.
    _reload();
  });

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _ask(String text, Map<String, dynamic> snapshot) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 240) {
      if (trimmed.length > 240) {
        toast(context, 'Questions can contain up to 240 characters.');
      }
      return;
    }
    final reply = answerShopQuestion(trimmed, snapshot);
    setState(() {
      _turns.add(_ConversationTurn(trimmed, reply));
      _question.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Yak Assistant'),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh business data',
          onPressed: _refresh,
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _metrics,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    title: 'Unable to load your shop',
                    message: 'Check your internet connection or sign in again, '
                      'then refresh your business data.',
                    icon: Icons.cloud_off_outlined,
                    action: FilledButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                      onPressed: _refresh,
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final metrics = snapshot.data!;
                final asOf = DateTime.tryParse(
                  metrics['as_of']?.toString() ?? '',
                )?.toLocal();

                return Column(
                  children: [
                    const SizedBox(height: 12),
                    const AssistantSafetyNote(),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Ask about ${metrics['shop_name'] ?? 'your shop'}',
                        style: const TextStyle(
                          color: Palette.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        asOf == null
                          ? 'Loaded from your Supabase business records'
                          : 'Figures refreshed at '
                            '${TimeOfDay.fromDateTime(asOf).format(context)}',
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          if (_turns.isEmpty) ...[
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.auto_graph_rounded,
                                      color: Palette.green, size: 30),
                                    SizedBox(height: 10),
                                    Text(
                                      'Your business, explained simply',
                                      style: TextStyle(
                                        color: Palette.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(height: 7),
                                    Text(
                                      'Try one of these questions. All answers '
                                      'come from your actual shop records; '
                                      'there are no demo sales or invented totals.',
                                      style: TextStyle(
                                        color: Palette.muted,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 9,
                              runSpacing: 7,
                              children: [
                                for (final text in _suggestions)
                                  ActionChip(
                                    label: Text(text),
                                    onPressed: () => _ask(text, metrics),
                                    avatar: const Icon(
                                      Icons.arrow_outward, size: 16,
                                      color: Palette.green,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          for (final turn in _turns) _ConversationCard(turn),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _question,
                            maxLength: 240,
                            maxLines: 2,
                            minLines: 1,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (value) => _ask(value, metrics),
                            decoration: const InputDecoration(
                              labelText: 'Ask a business question',
                              hintText: 'Example: Which items need restocking?',
                              prefixIcon: Icon(Icons.chat_bubble_outline),
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          tooltip: 'Ask Yak Assistant',
                          icon: const Icon(Icons.send_rounded),
                          onPressed: () => _ask(_question.text, metrics),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _ConversationCard extends StatelessWidget {
  const _ConversationCard(this.turn);
  final _ConversationTurn turn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(60, 9, 0, 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE3F0E8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Text(turn.question),
            ),
          ),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_graph_rounded,
                    color: Palette.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      turn.reply.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Palette.ink,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              SelectableText(
                turn.reply.body,
                style: const TextStyle(height: 1.55, fontSize: 14),
              ),
              const SizedBox(height: 12),
              Text(
                turn.reply.source,
                style: const TextStyle(
                  color: Palette.muted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
    ],
  );
}
