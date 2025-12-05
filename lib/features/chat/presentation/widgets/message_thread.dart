import 'package:flutter/material.dart';
import '../models/message_model.dart';

class MessageThread extends StatefulWidget {
  final String conversationId;

  const MessageThread({
    super.key,
    required this.conversationId,
  });

  @override
  State<MessageThread> createState() => _MessageThreadState();
}

class _MessageThreadState extends State<MessageThread> {
  late List<MessageModel> messages;
  late TextEditingController _messageController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _loadMessages();
  }

  @override
  void didUpdateWidget(MessageThread oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId) {
      _loadMessages();
    }
  }

  Future<void> _loadMessages() async {
    // TODO: Load messages from network service
    // For now, use mock data
    setState(() {
      messages = [
        MessageModel(
          id: 'msg_1',
          conversationId: widget.conversationId,
          senderName: 'Alice',
          content: 'Hey, how are you?',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          isSent: false,
        ),
        MessageModel(
          id: 'msg_2',
          conversationId: widget.conversationId,
          senderName: 'You',
          content: 'I am doing great! How about you?',
          timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 55)),
          isSent: true,
        ),
        MessageModel(
          id: 'msg_3',
          conversationId: widget.conversationId,
          senderName: 'Alice',
          content: 'All good! Let\'s catch up next week?',
          timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 50)),
          isSent: false,
        ),
      ];
    });

    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    // TODO: Send message through network service with Double Ratchet encryption
    // For now, add to local list
    final newMessage = MessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: widget.conversationId,
      senderName: 'You',
      content: content,
      timestamp: DateTime.now(),
      isSent: true,
    );

    setState(() {
      messages.add(newMessage);
    });

    _messageController.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? const Center(child: Text('No messages yet'))
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildMessageBubble(message);
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.grey.withAlpha(51)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Type your message...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  maxLines: null,
                  minLines: 1,
                ),
              ),
              const SizedBox(width: 12),
              FloatingActionButton.small(
                onPressed: _sendMessage,
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(MessageModel message) {
    final isOwnMessage = message.isSent;
    final alignment = isOwnMessage ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = isOwnMessage
        ? Theme.of(context).primaryColor
        : Colors.grey.withAlpha(51);
    final textColor = isOwnMessage ? Colors.white : Colors.black;

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.6,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: isOwnMessage
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (!isOwnMessage)
              Text(
                message.senderName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              message.content,
              style: TextStyle(color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: textColor.withAlpha(179),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
