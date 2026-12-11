class AppNotificationModel {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? pgId;
  final String? locality;
  final DateTime? createdAt;

  const AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.pgId,
    this.locality,
    this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return AppNotificationModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      type: json['type'] as String? ?? 'SYSTEM',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      pgId: (data['pgId'] as String?)?.isNotEmpty == true
          ? data['pgId'] as String
          : null,
      locality: data['locality'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
