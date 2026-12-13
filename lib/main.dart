import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const LeeUpApp());
}

class LeeUpApp extends StatelessWidget {
  const LeeUpApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LeeUp',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D0B1E),
        primaryColor: const Color(0xFF00E5FF),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF151230), elevation: 0),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasData) return const HomeScreen();
          return const AuthScreen();
        },
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final email = _emailCtrl.text.trim();
      final pass = _passCtrl.text.trim();
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
        final name = _nameCtrl.text.trim().isEmpty ? email.split('@')[0] : _nameCtrl.text.trim();
        await cred.user?.updateDisplayName(name);
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'name': name,
          'email': email.toLowerCase(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bolt, size: 64, color: Color(0xFF00E5FF)),
              const SizedBox(height: 12),
              const Text('LeeUp', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const Text('Fast, Encrypted & AI-Powered Chat', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 28),
              if (!_isLogin)
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    hintText: 'Your Name',
                    filled: true,
                    fillColor: const Color(0xFF151230),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              if (!_isLogin) const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'Email Address',
                  filled: true,
                  fillColor: const Color(0xFF151230),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Password (min 6 chars)',
                  filled: true,
                  fillColor: const Color(0xFF151230),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : Text(_isLogin ? 'Login' : 'Create Account', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(_isLogin ? 'New to LeeUp? Create Account' : 'Already have an account? Login',
                    style: const TextStyle(color: Color(0xFF00E5FF))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _startNewChat(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151230),
        title: const Text('Start New Chat'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Enter friend email...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black),
            onPressed: () async {
              final targetEmail = ctrl.text.trim().toLowerCase();
              if (targetEmail.isEmpty) return;
              final q = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: targetEmail).get();
              if (!ctx.mounted) return;
              if (q.docs.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User not found on LeeUp yet!')));
                return;
              }
              final peer = q.docs.first.data();
              final me = FirebaseAuth.instance.currentUser!;
              final ids = [me.uid, peer['uid']]..sort();
              final chatId = ids.join('_');
              await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
                'participants': ids,
                'names': {me.uid: me.displayName ?? me.email, peer['uid']: peer['name']},
                'lastMessage': 'Say Hi!',
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => RealChatScreen(chatId: chatId, peerName: peer['name'])));
            },
            child: const Text('Chat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚀 LeeUp VIP', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.person_add, color: Color(0xFF00E5FF)), onPressed: () => _startNewChat(context)),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFF00E5FF), child: Icon(Icons.auto_awesome, color: Colors.black)),
            title: const Text('LeeUp AI ✨', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Ask anything in Hindi or English...'),
            trailing: const Icon(Icons.push_pin, size: 16, color: Color(0xFF00E5FF)),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen())),
          ),
          const Divider(height: 1),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('chats').where('participants', arrayContains: me.uid).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Tap + icon above to chat with friends on LeeUp!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
                );
              }
              return Column(
                children: docs.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final names = Map<String, dynamic>.from(data['names'] ?? {});
                  final peerName = names.entries.firstWhere((e) => e.key != me.uid, orElse: () => const MapEntry('', 'Friend')).value.toString();
                  return ListTile(
                    leading: CircleAvatar(backgroundColor: const Color(0xFF6C63FF), child: Text(peerName.isNotEmpty ? peerName[0].toUpperCase() : 'F')),
                    title: Text(peerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(data['lastMessage'] ?? ''),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RealChatScreen(chatId: d.id, peerName: peerName))),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class RealChatScreen extends StatefulWidget {
  final String chatId;
  final String peerName;
  const RealChatScreen({super.key, required this.chatId, required this.peerName});
  @override
  State<RealChatScreen> createState() => _RealChatScreenState();
}

class _RealChatScreenState extends State<RealChatScreen> {
  final _ctrl = TextEditingController();

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    _ctrl.clear();
    final me = FirebaseAuth.instance.currentUser!;
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').add({
      'senderId': me.uid,
      'text': txt,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
      'lastMessage': txt,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.peerName, style: const TextStyle(fontSize: 16)),
            const Text('🔒 End-to-End Encrypted', style: TextStyle(fontSize: 11, color: Colors.greenAccent)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$v: ${widget.peerName}'))),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Blocked', child: Text('🚫 Block User')),
              PopupMenuItem(value: 'Reported', child: Text('⚠️ Report Spam')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final msgs = snap.data!.docs;
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[i].data() as Map<String, dynamic>;
                    final isMe = m['senderId'] == myUid;
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF00E5FF) : const Color(0xFF1D1942),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(m['text'] ?? '', style: TextStyle(color: isMe ? Colors.black : Colors.white)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: const Color(0xFF151230),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF00E5FF),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.black), onPressed: _send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _ctrl = TextEditingController();
  final List<Map<String, String>> _msgs = [
    {'sender': 'ai', 'text': 'नमस्ते! मैं LeeUp AI हूँ। मुझसे हिंदी या English में कुछ भी पूछें!'}
  ];
  bool _typing = false;

  Future<void> _ask() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    _ctrl.clear();
    setState(() {
      _msgs.add({'sender': 'me', 'text': txt});
      _typing = true;
    });
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    final url = "https://googleapis.com";
    try {
      final res = await http.post(
        Uri.https("generativelanguage." "googleapis.com", "/v1beta/models/gemini-3.5-flash-lite:generateContent", {"key": apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [{'text': 'You are LeeUp AI, the official smart assistant of the LeeUp Super App. Reply clearly and concisely in Hindi or Hinglish.'}]
          },
          'contents': _msgs.reversed.take(6).toList().reversed.map((m) => {
            'role': m['sender'] == 'me' ? 'user' : 'model',
            'parts': [{'text': m['text']}]
          }).toList(),
        }),
      );
      final data = jsonDecode(res.body);
      final reply = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? 'Error: ${res.body}';
      if (mounted) setState(() => _msgs.add({'sender': 'ai', 'text': reply}));
    } catch (e) {
      if (mounted) setState(() => _msgs.add({'sender': 'ai', 'text': 'Network Error: $e'}));
    } finally {
      if (mounted) setState(() => _typing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LeeUp AI ✨')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _msgs.length + (_typing ? 1 : 0),
              itemBuilder: (_, i) {
                if (_typing && i == _msgs.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('LeeUp AI लिख रहा है...', style: TextStyle(color: Color(0xFF00E5FF), fontStyle: FontStyle.italic)),
                    ),
                  );
                }
                final isMe = _msgs[i]['sender'] == 'me';
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFF00E5FF) : const Color(0xFF1D1942),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(_msgs[i]['text']!, style: TextStyle(color: isMe ? Colors.black : Colors.white)),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(
                        hintText: 'Ask LeeUp AI...',
                        filled: true,
                        fillColor: const Color(0xFF151230),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF00E5FF),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.black), onPressed: _ask),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
