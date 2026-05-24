import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ai_assistant/data/ai_repository.dart';
import '../../ai_assistant/domain/ai_entities.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
class AiAssistantPage extends ConsumerStatefulWidget {
  const AiAssistantPage({super.key});

  @override
  ConsumerState<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends ConsumerState<AiAssistantPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  String? _conversationId;
  final List<AiMessageEntity> _messages = [];
  bool _sending = false;
  bool _loadingConversation = false;
  String? _loadingConversationId;

  static const _suggestions = [
    'Audit this store',
    'Improve product page',
    'Generate SEO description',
    'Analyze conversion funnel',
    'Generate client report',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _controller.text).trim();
    if (message.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _messages.add(AiMessageEntity(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        role: 'user',
        content: message,
        createdAt: DateTime.now(),
      ));
      _controller.clear();
    });
    _scrollToBottom();

    try {
      final result = await ref.read(aiRepositoryProvider).sendMessage(
            conversationId: _conversationId,
            message: message,
          );
      if (!mounted) return;
      setState(() {
        _conversationId = result.conversationId;
        _messages.add(result.message);
      });
      ref.invalidate(aiConversationsProvider);
    } catch (e) {
      if (!mounted) return;
      if (e.toString().contains('subscription_required')) {
        context.go(AppRoutes.pricing);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadConversation(String id) async {
    setState(() {
      _loadingConversation = true;
      _loadingConversationId = id;
    });
    try {
      final msgs = await ref.read(aiRepositoryProvider).fetchMessages(id);
      if (!mounted) return;
      setState(() {
        _conversationId = id;
        _messages
          ..clear()
          ..addAll(msgs);
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load conversation: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loadingConversation = false;
          _loadingConversationId = null;
        });
      }
    }
  }

  void _newChat() {
    setState(() {
      _conversationId = null;
      _messages.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(aiConversationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: 260,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text('History',
                      style: Theme.of(context).textTheme.labelLarge),
                ),
                TextButton(
                  onPressed: _newChat,
                  child: const Text('+ New chat'),
                ),
                Expanded(
                  child: conversationsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        children: [
                          Text('$e', style: const TextStyle(fontSize: 12)),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(aiConversationsProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                    data: (convs) {
                      if (convs.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Text(
                            'No conversations yet',
                            style: TextStyle(fontSize: 12),
                          ),
                        );
                      }
                      return ListView(
                        children: convs.map((c) {
                          final loading = _loadingConversation &&
                              _loadingConversationId == c.id;
                          return ListTile(
                            dense: true,
                            selected: c.id == _conversationId,
                            title: Text(c.title, maxLines: 2),
                            trailing: loading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : null,
                            onTap: loading
                                ? null
                                : () => _loadConversation(c.id),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: AppColors.accent),
                      SizedBox(width: AppSpacing.md),
                      Text('Shopify AI Partner',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Expanded(
                  child: _loadingConversation && _messages.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : _messages.isEmpty
                          ? const EmptyState(
                              title: 'Ask your Shopify AI',
                              description:
                                  'Get SEO, conversion, and product page recommendations specialized for Shopify freelancers.',
                              icon: Icons.auto_awesome_outlined,
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(AppSpacing.xl),
                              itemCount: _messages.length +
                                  (_sending ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (_sending && i == _messages.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(AppSpacing.lg),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return _ChatBubble(message: _messages[i]);
                              },
                            ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    children: _suggestions
                        .map(
                          (s) => Padding(
                            padding:
                                const EdgeInsets.only(right: AppSpacing.sm),
                            child: ActionChip(
                              label: Text(s, style: const TextStyle(fontSize: 12)),
                              onPressed: _sending ? null : () => _send(s),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !_sending,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Ask about SEO, audits, conversion...',
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      AppButton(
                        label: 'Send',
                        variant: AppButtonVariant.accent,
                        isLoading: _sending,
                        onPressed: _sending ? null : () => _send(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final AiMessageEntity message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.accent
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(16),
          border: isUser
              ? null
              : Border.all(
                  color: isDark
                      ? AppColors.borderDark
                      : AppColors.borderLight,
                ),
        ),
        child: Text(
          message.content,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: isUser ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}
