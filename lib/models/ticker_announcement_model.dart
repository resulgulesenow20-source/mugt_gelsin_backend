import 'package:cloud_firestore/cloud_firestore.dart';

class TickerAnnouncement {
  final String id;
  final String text;
  final String icon;
  final int order;
  final bool isActive;
  final String target;

  TickerAnnouncement({
    required this.id,
    required this.text,
    required this.icon,
    this.order = 1,
    this.isActive = true,
    this.target = 'general',
  });

  factory TickerAnnouncement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return TickerAnnouncement(
      id: doc.id,
      text: data['text'] ?? data['title'] ?? '',
      icon: data['icon'] ?? '⚡',
      order: (data['order'] is int)
          ? data['order']
          : int.tryParse(data['order']?.toString() ?? '1') ?? 1,
      isActive: data['is_active'] ?? data['isActive'] ?? true,
      target: data['target'] ?? data['target_type'] ?? 'general',
    );
  }

  factory TickerAnnouncement.fromMap(String id, Map<String, dynamic> data) {
    return TickerAnnouncement(
      id: id,
      text: data['text'] ?? data['title'] ?? '',
      icon: data['icon'] ?? '⚡',
      order: (data['order'] is int)
          ? data['order']
          : int.tryParse(data['order']?.toString() ?? '1') ?? 1,
      isActive: data['is_active'] ?? data['isActive'] ?? true,
      target: data['target'] ?? data['target_type'] ?? 'general',
    );
  }
}
