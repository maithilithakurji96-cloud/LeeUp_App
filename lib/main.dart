import 'package:flutter/material.dart';

void main() {
  runApp(const LeeUpApp());
}

class LeeUpApp extends StatelessWidget {
  const LeeUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LeeUp Super App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D0B26),
        primaryColor: const Color(0xFF6C63FF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF15123B),
          elevation: 0,
        ),
      ),
      home: const LeeUpHomeScreen(),
    );
  }
}

class LeeUpHomeScreen extends StatefulWidget {
  const LeeUpHomeScreen({super.key});

  @override
  State<LeeUpHomeScreen> createState() => _LeeUpHomeScreenState();
}

class _LeeUpHomeScreenState extends State<LeeUpHomeScreen> {
  int _selectedIndex = 0;

  final List<Map<String, String>> _chats = [
    {
      "name": "LeeUp AI ✨",
      "message": "नमस्ते! मैं LeeUp AI हूँ। आज मैं आपकी क्या मदद कर सकता हूँ?",
      "time": "8:00 AM",
      "isAI": "true"
    },
    {
      "name": "Family Group ❤️",
      "message": "Good Morning! Have a great day ahead.",
      "time": "7:45 AM",
      "isAI": "false"
    },
    {
      "name": "Business Hub 💼",
      "message": "New business offer available for your store!",
      "time": "Yesterday",
      "isAI": "false"
    },
    {
      "name": "Best Friends",
      "message": "Let's meet today at 4 PM?",
      "time": "Yesterday",
      "isAI": "false"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.rocket_launch, color: Color(0xFF00E5FF)),
            const SizedBox(width: 8),
            const Text(
              "LeeUp",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                "VIP",
                style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 90,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _buildStoryItem("Your Story", Icons.add, true),
                _buildStoryItem("LeeUp AI", Icons.smart_toy, false),
                _buildStoryItem("Friends", Icons.group, false),
                _buildStoryItem("Business", Icons.store, false),
                _buildStoryItem("Explore", Icons.explore, false),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: _chats.length,
              itemBuilder: (context, index) {
                final chat = _chats[index];
                final isAI = chat["isAI"] == "true";
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isAI ? const Color(0xFF00E5FF) : const Color(0xFF6C63FF),
                    child: Icon(
                      isAI ? Icons.auto_awesome : Icons.person,
                      color: isAI ? Colors.black : Colors.white,
                    ),
                  ),
                  title: Text(
                    chat["name"]!,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    chat["message"]!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: Text(
                    chat["time"]!,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatDetailScreen(
                          userName: chat["name"]!,
                          initialMessage: chat["message"]!,
                          isAI: isAI,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF15123B),
        selectedItemColor: const Color(0xFF00E5FF),
        unselectedItemColor: Colors.white54,
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: "Chats"),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: "LeeUp AI"),
          BottomNavigationBarItem(icon: Icon(Icons.store), label: "Business"),
        ],
      ),
    );
  }

  Widget _buildStoryItem(String title, IconData icon, bool isAdd) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: isAdd ? const Color(0xFF00E5FF) : const Color(0xFF252059),
            child: Icon(icon, color: isAdd ? Colors.black : Colors.white),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ],
      ),
    );
  }
}

class ChatDetailScreen extends StatefulWidget {
  final String userName;
  final String initialMessage;
  final bool isAI;

  const ChatDetailScreen({
    super.key,
    required this.userName,
    required this.initialMessage,
    required this.isAI,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];

  @override
  void initState() {
    super.initState();
    _messages.add({"sender": "other", "text": widget.initialMessage, "translated": ""});
  }

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    final userText = _controller.text.trim();
    setState(() {
      _messages.add({"sender": "me", "text": userText, "translated": ""});
      if (widget.isAI) {
        _messages.add({
          "sender": "other",
          "text": "LeeUp AI: आपके सवाल '$userText' पर काम हो रहा है! (Gemini API से जुड़ने के बाद यहाँ लाइव जवाब आएगा)",
          "translated": ""
        });
      }
    });
    _controller.clear();
  }

  void _translateToHindi(int index) {
    setState(() {
      _messages[index]["translated"] = "हिंदी अनुवाद: नमस्ते! क्या हम आज शाम 4 बजे मिल सकते हैं?";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.userName)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isMe = msg["sender"] == "me";
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFF6C63FF) : const Color(0xFF1F1B4D),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(msg["text"]!, style: const TextStyle(fontSize: 15)),
                        if (msg["translated"]!.isNotEmpty) ...[
                          const Divider(color: Colors.white24),
                          Text(
                            msg["translated"]!,
                            style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 13),
                          ),
                        ],
                        if (!isMe && msg["translated"]!.isEmpty)
                          TextButton.icon(
                            onPressed: () => _translateToHindi(index),
                            icon: const Icon(Icons.translate, size: 16, color: Color(0xFF00E5FF)),
                            label: const Text("Translate to Hindi", style: TextStyle(color: Color(0xFF00E5FF), fontSize: 12)),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: const Color(0xFF15123B),
            child: Row(
              children: [
                Expanded(
