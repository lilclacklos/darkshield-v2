import 'package:flutter/material.dart';
import '../widgets/conversation_list.dart';
import '../widgets/message_thread.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  String? _selectedConversationId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DarkShield Chat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: Row(
        children: [
          // Conversation list
          SizedBox(
            width: 300,
            child: ConversationList(
              selectedId: _selectedConversationId,
              onConversationSelected: (conversationId) {
                setState(() {
                  _selectedConversationId = conversationId;
                });
              },
            ),
          ),
          const VerticalDivider(width: 1),
          // Message thread
          Expanded(
            child: _selectedConversationId != null
                ? MessageThread(
                    conversationId: _selectedConversationId!,
                  )
                : const Center(
                    child: Text('Select a conversation to start messaging'),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewConversation,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _createNewConversation() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Create conversation - Not yet implemented')),
    );
  }

  void _showSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings - Not yet implemented')),
    );
  }
}
