import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/firebase_auth_service.dart';
import '../services/messaging_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_snack.dart';
import 'chat_detail_screen.dart';
import 'notifications_screen.dart';

/// Real-time 1-1 messaging inbox (Firestore `conversations`).
/// Sample doctor profiles have no VetAware account, so they cannot be
/// messaged — starting a chat needs the other person's real user ID,
/// which the UI states plainly instead of faking a conversation.
class MessagesScreen extends StatefulWidget {
  final MessagingRepository? repository;
  const MessagesScreen({super.key, this.repository});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late final MessagingRepository _repository =
      widget.repository ?? MessagingRepository();

  Future<void> _newConversation() async {
    final uidController = TextEditingController();
    final nameController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New message'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter the other person\'s VetAware user ID. Sample doctor '
                'profiles are demos without accounts and cannot receive '
                'messages.',
              ),
              const SizedBox(height: 8),
              Text(
                'Your user ID: ${FirebaseAuthService.uid ?? '—'}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy my user ID'),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: FirebaseAuthService.uid ?? ''),
                  );
                  if (dialogContext.mounted) {
                    showAppSnack(dialogContext, 'Your user ID copied.');
                  }
                },
              ),
              TextField(
                controller: uidController,
                decoration: const InputDecoration(labelText: 'Their user ID'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Their name (for your inbox)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Start chat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final otherUid = uidController.text.trim();
      final otherName = nameController.text.trim().isEmpty
          ? 'VetAware user'
          : nameController.text.trim();
      final id = await _repository.ensureConversation(
        otherUid: otherUid,
        otherName: otherName,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatDetailScreen(
            conversationId: id,
            otherUid: otherUid,
            otherName: otherName,
            repository: _repository,
          ),
        ),
      );
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_repository.isSignedIn) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Messages')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'Sign in to use messages — chats are tied to your account.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final myUid = _repository.myUid;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          const NotificationBellButton(),
          IconButton(
            tooltip: 'New message',
            icon: const Icon(Icons.edit_square),
            onPressed: _newConversation,
          ),
        ],
      ),
      body: StreamBuilder<List<ChatConversation>>(
        stream: _repository.watchConversations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: AppTheme.muted,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    AppButton(label: 'Retry', onPressed: () => setState(() {})),
                  ],
                ),
              ),
            );
          }
          final conversations = snapshot.data ?? const [];
          if (conversations.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.forum_rounded, size: 52, color: context.accent),
                    const SizedBox(height: 14),
                    Text(
                      'No conversations yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Start a chat with a veterinarian or another '
                      'VetAware user using their user ID.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    AppButton(
                      label: 'New message',
                      icon: Icons.edit_square,
                      onPressed: _newConversation,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            itemCount: conversations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final conversation = conversations[i];
              final unread = conversation.unreadFor(myUid);
              final muted = conversation.isMutedFor(myUid);
              final typing = conversation.otherIsTyping(myUid);
              final name = conversation.otherName(myUid);
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: context.accentSoft,
                    child: Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: TextStyle(
                        color: context.accentDeep,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (muted)
                        const Icon(
                          Icons.notifications_off_rounded,
                          size: 17,
                          color: AppTheme.muted,
                        ),
                    ],
                  ),
                  subtitle: Text(
                    typing
                        ? 'Typing…'
                        : conversation.lastMessage.isEmpty
                        ? 'Say hello'
                        : conversation.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: typing ? context.accent : null,
                      fontWeight: unread > 0
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: unread > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.accent,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusPill,
                            ),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChatDetailScreen(
                        conversationId: conversation.id,
                        otherUid: conversation.otherUid(myUid),
                        otherName: name,
                        repository: _repository,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: context.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_square),
        label: const Text('New'),
        onPressed: _newConversation,
      ),
    );
  }
}
