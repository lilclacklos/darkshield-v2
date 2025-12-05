import 'package:flutter/material.dart';
import '../models/conversation_model.dart';

class ConversationList extends StatefulWidget {
  final String? selectedId;
  final Function(String) onConversationSelected;

  const ConversationList({
    super.key,
    this.selectedId,
    required this.onConversationSelected,
  });

  @override
  State<ConversationList> createState() => _ConversationListState();
}

class _ConversationListState extends State<ConversationList> {
  late List<ConversationModel> conversations;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    // TODO: Load conversations from network service
    // For now, use mock data
    setState(() {
      conversations = [
        ConversationModel(
          id: 'conv_1',
          name: 'Alice',
          lastMessage: 'Hey, how are you?',
          lastMessageTime: DateTime.now().subtract(const Duration(hours: 2)),
          participants: ['Alice', 'You'],
        ),
        ConversationModel(
          id: 'conv_2',
          name: 'Bob',
          lastMessage: 'See you tomorrow!',
          lastMessageTime: DateTime.now().subtract(const Duration(days: 1)),
          participants: ['Bob', 'You'],
        ),
        ConversationModel(
          id: 'conv_3',
          name: 'Team Discussion',
          lastMessage: 'Great work on the presentation',
          lastMessageTime: DateTime.now().subtract(const Duration(hours: 5)),
          participants: ['Alice', 'Bob', 'Charlie', 'You'],
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search conversations',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        Expanded(
          child: conversations.isEmpty
              ? const Center(
                  child: Text('No conversations yet'),
                )
              : ListView.builder(
                  itemCount: conversations.length,
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    final isSelected = widget.selectedId == conversation.id;

                    return Container(
                      color: isSelected ? Colors.grey.withAlpha(51) : null,
                      child: ListTile(
                        onTap: () {
                          widget.onConversationSelected(conversation.id);
                        },
                        title: Text(conversation.name),
                        subtitle: Text(
                          conversation.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          _formatTime(conversation.lastMessageTime),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.month}/${dateTime.day}';
    }
  }
}
