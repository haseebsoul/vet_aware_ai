import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import '../widgets/app_snack.dart';

/// Bell with unread badge, for app bars.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: NotificationService.instance.watchNotifications(),
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const []).where((n) => !n.read).length;
        return IconButton(
          tooltip: 'Notifications',
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            backgroundColor: Color(0xFF171717),
            child: const Icon(Icons.notifications_rounded, color: Color(0xFF171717)),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationsScreen(),
            ),
          ),
        );
      },
    );
  }
}

/// In-app notification center: message / AI / report events, quiet-hours
/// settings. No push backend exists yet — the screen says so plainly;
/// events arrive while the app is in use (Firestore-backed when signed in).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_service.ensureLoaded());
  }

  Future<void> _pickHour({required bool start}) async {
    final quiet = _service.quietHours.value;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: start ? quiet.startHour : quiet.endHour,
        minute: start ? quiet.startMinute : quiet.endMinute,
      ),
      helpText: start ? 'Quiet hours start' : 'Quiet hours end',
    );
    if (picked == null) return;
    await _service.setQuietHours(
      QuietHours(
        enabled: quiet.enabled,
        startHour: start ? picked.hour : quiet.startHour,
        startMinute: start ? picked.minute : quiet.startMinute,
        endHour: start ? quiet.endHour : picked.hour,
        endMinute: start ? quiet.endMinute : picked.minute,
      ),
    );
    if (mounted) setState(() {});
  }

  IconData _icon(NotificationKind kind) => switch (kind) {
    NotificationKind.message => Icons.chat_bubble_rounded,
    NotificationKind.aiReply => Icons.auto_awesome_rounded,
    NotificationKind.reportShared => Icons.medical_services_rounded,
    NotificationKind.reportStatus => Icons.description_rounded,
    _ => Icons.pets_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Notifications'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Card(
              color: Colors.white,
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(22)),
              ),
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ValueListenableBuilder<QuietHours>(
                  valueListenable: _service.quietHours,
                  builder: (context, quiet, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.bedtime_rounded, color: Color(0xFF282828)),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Quiet hours',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Switch(
                            value: quiet.enabled,
                            onChanged: (value) async {
                              await _service.setQuietHours(
                                QuietHours(
                                  enabled: value,
                                  startHour: quiet.startHour,
                                  startMinute: quiet.startMinute,
                                  endHour: quiet.endHour,
                                  endMinute: quiet.endMinute,
                                ),
                              );
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                      Text(
                        quiet.enabled
                            ? 'Sounds are silenced ${quiet.label} '
                                  '(notifications still arrive here). '
                                  'Per-chat mute is respected too.'
                            : 'Silence notification sounds on a schedule. '
                                  'Per-chat mute always applies.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (quiet.enabled) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _pickHour(start: true),
                                child: Text('From ${quiet.startLabel}'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _pickHour(start: false),
                                child: Text('Until ${quiet.endLabel}'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<AppNotification>>(
                stream: _service.watchNotifications(),
                builder: (context, snapshot) {
                  final notifications = snapshot.data ?? const [];
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (notifications.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'No notifications yet. New messages, AI replies '
                          'and report updates will appear here.\n\n'
                          'Push notifications are not set up yet — events '
                          'arrive while you use the app.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Row(
                          children: [
                            Text(
                              '${notifications.where((n) => !n.read).length} unread',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () async {
                                await _service.markAllRead(notifications);
                                if (context.mounted) {
                                  showAppSnack(
                                    context,
                                    'All notifications marked read.',
                                  );
                                }
                              },
                              child: const Text('Mark all read'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: notifications.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final notification = notifications[i];
                            return Card(
                              color: Colors.white,
                              elevation: 0,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(22),
                                ),
                              ),
                              child: ListTile(
                                // Tap marks this one read and opens the
                                // relevant section (notifications carry
                                // no target id, so no deep link).
                                onTap: () async {
                                  await _service.markRead(notification);
                                  if (!context.mounted) return;
                                  final route = switch (notification.kind) {
                                    NotificationKind.message ||
                                    NotificationKind.doctorReply => '/messages',
                                    NotificationKind.appointment =>
                                      '/appointments',
                                    NotificationKind.order ||
                                    NotificationKind.payment => '/orders',
                                    NotificationKind.aiReply ||
                                    NotificationKind.reportShared ||
                                    NotificationKind.reportStatus ||
                                    NotificationKind.reportSent ||
                                    NotificationKind.reportReceived =>
                                      '/health',
                                    NotificationKind.security ||
                                    NotificationKind.system => '/profile',
                                  };
                                  await Navigator.of(context).pushNamed(route);
                                },
                                leading: CircleAvatar(
                                  backgroundColor: notification.read
                                      ? const Color(0xFFEDE9E3)
                                      : const [
                                          Color(0xFFDCD1ED),
                                          Color(0xFFC8DFDC),
                                          Color(0xFFF8E5A5),
                                          Color(0xFFB9C6E3),
                                        ][notification.kind.index % 4],
                                  child: Icon(
                                    _icon(notification.kind),
                                    color: notification.read
                                        ? Color(0xFF76716C)
                                        : Color(0xFF282828),
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  notification.title,
                                  style: TextStyle(
                                    fontWeight: notification.read
                                        ? FontWeight.w600
                                        : FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  '${notification.kind.label} · '
                                  '${notification.body}',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: notification.read
                                    ? null
                                    : Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Color(0xFF171717),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
