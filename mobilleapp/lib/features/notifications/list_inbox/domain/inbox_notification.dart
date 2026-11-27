class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.transferId,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String? transferId;
  final DateTime createdAt;
  final bool read;

  InboxNotification copyWith({bool? read}) {
    return InboxNotification(
      id: id,
      title: title,
      body: body,
      type: type,
      transferId: transferId,
      createdAt: createdAt,
      read: read ?? this.read,
    );
  }
}
