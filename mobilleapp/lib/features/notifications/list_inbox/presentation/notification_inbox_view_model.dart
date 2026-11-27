import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/inbox_notification.dart';

class NotificationInboxState {
  const NotificationInboxState({this.items = const []});

  final List<InboxNotification> items;

  int get unreadCount => items.where((n) => !n.read).length;

  NotificationInboxState copyWith({List<InboxNotification>? items}) {
    return NotificationInboxState(items: items ?? this.items);
  }
}

class NotificationInboxViewModel extends Notifier<NotificationInboxState> {
  @override
  NotificationInboxState build() => const NotificationInboxState();

  void add({
    required String title,
    required String body,
    required String type,
    String? transferId,
  }) {
    final id =
        '${DateTime.now().microsecondsSinceEpoch}-${title.hashCode}-$type';
    final next = [
      InboxNotification(
        id: id,
        title: title,
        body: body,
        type: type,
        transferId: transferId,
        createdAt: DateTime.now(),
      ),
      ...state.items,
    ];
    state = state.copyWith(items: next.take(100).toList());
  }

  void markRead(String id) {
    state = state.copyWith(
      items: [
        for (final n in state.items)
          if (n.id == id) n.copyWith(read: true) else n,
      ],
    );
  }

  void markAllRead() {
    state = state.copyWith(
      items: [for (final n in state.items) n.copyWith(read: true)],
    );
  }
}

final notificationInboxProvider =
    NotifierProvider<NotificationInboxViewModel, NotificationInboxState>(
      NotificationInboxViewModel.new,
    );
