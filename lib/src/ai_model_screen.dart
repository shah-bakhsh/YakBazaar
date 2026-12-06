import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ai_model_client.dart';
import 'assistant_screen.dart';
import 'data.dart';
import 'brand.dart';

const _defaultAiServerUrl = String.fromEnvironment(
  'YAK_AI_SERVER_URL',
  defaultValue: 'http://127.0.0.1:8088',
);

/// Clearly distinguishes paid model inference from deterministic Smart Insights.
class YakModelDisclosure extends StatelessWidget {
  const YakModelDisclosure({super.key});

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, color: Palette.green),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Real AI model · Read-only shop analytics. '
              'This mode connects to a separate Dart server, and needs a '
              'server-side API key. No provider secrets live in Flutter. '
              'Questions are independent; confirm important figures '
              'against your sales records.',
              style: TextStyle(color: Palette.ink, height: 1.45),
            ),
          ),
        ],
      ),
    ),
  );
}

class YakModelAssistantScreen extends StatefulWidget {
  const YakModelAssistantScreen({
    super.key,
    required this.businessId,
  });

  final String businessId;

  @override
  State<YakModelAssistantScreen> createState() => _YakModelAssistantScreenState();
}

class _AnswerTurn {
  const _AnswerTurn(this.question, this.answer);
  final String question;
  final YakModelReply answer;
}

class _YakModelAssistantScreenState extends State<YakModelAssistantScreen> {
  final _controller = TextEditingController();
  late final YakModelClient _client;
  final _conversation = <_AnswerTurn>[];
  bool _loading = false;
  String? _error;
  bool _offerInsights = false;

  static const prompts = [
    'Explain my sales today',
    'How is my inventory?',
    'What sold best this week?',
    'How much credit is outstanding?',
  ];

  @override
  void initState() {
    super.initState();
    _client = YakModelClient(serverUrl: Uri.parse(_defaultAiServerUrl));
  }

  @override
  void dispose() {
    _controller.dispose();
    _client.close();
    super.dispose();
  }

  Future<void> _ask(String text) async {
    if (_loading) return;
    final question = text.trim();
    if (question.isEmpty) return;
    if (question.length > 500) {
      setState(() => _error = 'Questions can contain at most 500 characters.');
      return;
    }
    final accessToken = Supabase.instance.client.auth.currentSession?.accessToken;
    if (accessToken == null) {
      setState(() => _error = 'Sign in to your shop to use model-backed AI.');
      return;
    }
    setState(() {
      _offerInsights = false;
      _loading = true;
      _error = null;
    });
    try {
      final reply = await _client.ask(
        token: accessToken,
        businessId: widget.businessId,
        question: question,
      );
      if (!mounted) return;
      setState(() {
        _conversation.add(_AnswerTurn(question, reply));
        _controller.clear();
      });
    } on YakModelException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _offerInsights = true;
        _controller.text = question;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Yak Assistant · AI'),
      actions: [
        IconButton(
          tooltip: 'Clear AI conversation',
          icon: const Icon(Icons.delete_outline),
          onPressed: _loading ? null : () => setState(() {
            _conversation.clear();
            _error = null;
          }),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 790),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                const SizedBox(height: 10),
                const YakModelDisclosure(),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    children: [
                      if (_conversation.isEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(6, 15, 6, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ask your business a question',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: Palette.ink,
                                )),
                              SizedBox(height: 7),
                              Text('Responses use your authorized '
                                'shop summary. Each question starts fresh.',
                                style: TextStyle(
                                  color: Palette.muted, height: 1.5,
                                )),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final prompt in prompts)
                              ActionChip(
                                label: Text(prompt),
                                avatar: const Icon(Icons.arrow_outward,
                                  size: 17, color: Palette.green),
                                onPressed: _loading ? null : () => _ask(prompt),
                              ),
                          ],
                        ),
                      ],
                      for (final turn in _conversation) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(60, 14, 0, 8),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F0E8),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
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
                                const Text('AI explanation',
                                  style: TextStyle(
                                    color: Palette.green,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  )),
                                const SizedBox(height: 12),
                                SelectableText(turn.answer.text,
                                  style: const TextStyle(height: 1.55)),
                                const SizedBox(height: 12),
                                Text(turn.answer.source,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Palette.muted,
                                  )),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  Card(
                    color: const Color(0xFFFFEFEA),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline,
                            color: Palette.red),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_error!, style: const TextStyle(color: Palette.ink)),
                              if (_offerInsights)
                                TextButton(
                                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                                    builder: (_) => YakAssistantScreen(
                                      businessId: widget.businessId,
                                      repo: BazaarData(Supabase.instance.client),
                                    ),
                                  )),
                                  child: const Text('Open shop insights'),
                                ),
                            ]),
                          ),
                          IconButton(
                            tooltip: 'Dismiss error',
                            onPressed: () => setState(() => _error = null),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        maxLines: 2,
                        minLines: 1,
                        maxLength: 500,
                        textInputAction: TextInputAction.send,
                        enabled: !_loading,
                        onSubmitted: _ask,
                        decoration: const InputDecoration(
                          labelText: 'Ask Yak Assistant AI',
                          hintText: 'Example: Explain today’s sales',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      tooltip: 'Send question to AI',
                      onPressed: _loading
                        ? null : () => _ask(_controller.text),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
