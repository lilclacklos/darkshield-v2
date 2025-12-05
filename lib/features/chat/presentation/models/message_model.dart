class MessageModel {
  final String id;
  final String conversationId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final bool isSent;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    required this.isSent,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'],
      conversationId: json['conversationId'],
      senderName: json['senderName'],
      content: json['content'],
      timestamp: DateTime.parse(json['timestamp']),
      isSent: json['isSent'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversationId': conversationId,
      'senderName': senderName,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'isSent': isSent,
    };
  }
}
