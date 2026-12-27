import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/firebase_auth_service.dart';
import '../services/messaging_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/app_snack.dart';
import 'chat_detail_screen.dart';
import 'notifications_screen.dart';
import '../design_system/motion.dart';

/// Real-time 1-1 messaging inbox (Firestore `conversations`).
/// Public directory profiles have no VetAware account yet, so they
/// cannot be messaged — starting a chat needs the other person's
/// VetAware user ID.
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
                'Enter the other person\'s VetAware user ID. Public '
                'directory profiles are not on VetAware yet and '
                'cannot receive messages.',
              ),
              const SizedBox(height: 8),
              Text(
                'Your user ID: ${FirebaseAuthService.uid ?? '—'}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF76716C),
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
    final otherUid = uidController.text.trim();
    final otherName = nameController.text.trim().isEmpty
        ? 'VetAware user'
        : nameController.text.trim();
    // Dispose after the dialog exit animation finishes.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      uidController.dispose();
      nameController.dispose();
    });
    if (confirmed != true || !mounted) return;
    try {
      final id = await _repository.ensureConversation(
        otherUid: otherUid,
        otherName: otherName,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        VetPageRoute<void>(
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
        backgroundColor: Color(0xFFF4F3F0),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF4F3F0),
          foregroundColor: const Color(0xFF282828),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: const Text('Messages'),
        ),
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
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
            return const SkeletonList(count: 4);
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
                      color: Color(0xFF76716C),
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
                    Icon(
                      Icons.forum_rounded,
                      size: 52,
                      color: Color(0xFF171717),
                    ),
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
            padding: const EdgeInsets.all(20),
            itemCount: conversations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final conversation = conversations[i];
              final unread = conversation.unreadFor(myUid);
              final muted = conversation.isMutedFor(myUid);
              final typing = conversation.otherIsTyping(myUid);
              final name = conversation.otherName(myUid);
              return ScrollReveal(
                index: i,
                child: PressScale(
                  child: Card(
                    color: Colors.white,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const [
                          Color(0xFFDCD1ED),
                          Color(0xFFC8DFDC),
                          Color(0xFFF8E5A5),
                          Color(0xFFB9C6E3),
                        ][name.codeUnits.fold<int>(0, (a, b) => a + b) % 4],
                        child: Text(
                          name.isEmpty ? '?' : name[0].toUpperCase(),
                          style: TextStyle(
                            color: Color(0xFF282828),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (muted)
                            const Icon(
                              Icons.notifications_off_rounded,
                              size: 17,
                              color: Color(0xFF76716C),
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
                          color: typing ? Color(0xFF171717) : null,
                          fontWeight: unread > 0
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: AnimatedBadge(
                        count: unread,
                        backgroundColor: Color(0xFF171717),
                      ),
                      onTap: () => Navigator.of(context).push(
                        VetPageRoute<void>(
                          builder: (_) => ChatDetailScreen(
                            conversationId: conversation.id,
                            otherUid: conversation.otherUid(myUid),
                            otherName: name,
                            repository: _repository,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: PressScale(
        child: FloatingActionButton.extended(
          backgroundColor: Color(0xFF171717),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.edit_square),
          label: const Text('New'),
          onPressed: _newConversation,
        ),
      ),
    );
  }
}
