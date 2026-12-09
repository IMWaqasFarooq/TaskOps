import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/assistant_cubit.dart';
import '../widgets/message_bubble.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  static Route<void> route() => MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (context) => AssistantCubit(askAssistant: context.read()),
          child: const AssistantPage(),
        ),
      );

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _input = TextEditingController();

  static const _suggestions = [
    "What's assigned to me?",
    'Which tasks are high priority?',
    "What's due this week?",
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final message = text ?? _input.text;
    if (message.trim().isEmpty) return;
    context.read<AssistantCubit>().send(message);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant')),
      body: BlocBuilder<AssistantCubit, AssistantState>(
        builder: (context, state) => Column(
          children: [
            Expanded(
              child: state.messages.isEmpty ? _EmptyState(suggestions: _suggestions, onTap: _send) : _messages(state),
            ),
            if (state.error != null) _ErrorBar(message: state.error!, canRetry: state.canRetry),
            _Composer(controller: _input, enabled: !state.sending, onSend: _send),
          ],
        ),
      ),
    );
  }

  Widget _messages(AssistantState state) {
    final messages = state.messages.reversed.toList();
    final extra = state.sending ? 1 : 0;
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: messages.length + extra,
      itemBuilder: (_, i) => i < extra ? const TypingBubble() : MessageBubble(message: messages[i - extra]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.suggestions, required this.onTap});

  final List<String> suggestions;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text('Ask about your tasks', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'It can find, create and update tasks you have access to.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final suggestion in suggestions)
                  ActionChip(label: Text(suggestion), onPressed: () => onTap(suggestion)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBar extends StatelessWidget {
  const _ErrorBar({required this.message, required this.canRetry});

  final String message;
  final bool canRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(
        children: [
          Expanded(child: Text(message, style: TextStyle(color: scheme.onErrorContainer))),
          if (canRetry) TextButton(onPressed: context.read<AssistantCubit>().retry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.enabled, required this.onSend});

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                textInputAction: TextInputAction.send,
                onSubmitted: enabled ? (_) => onSend() : null,
                decoration: const InputDecoration(
                  hintText: 'Message',
                  border: OutlineInputBorder(),
                  isDense: true,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Send',
              onPressed: enabled ? onSend : null,
              icon: const Icon(Icons.arrow_upward),
            ),
          ],
        ),
      ),
    );
  }
}
