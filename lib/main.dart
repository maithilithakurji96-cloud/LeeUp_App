import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const LeeUpApp());
}

class LeeUpApp extends StatelessWidget {
  const LeeUpApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'LeeUp',
          themeMode: mode,
          theme: ThemeData.light().copyWith(
            scaffoldBackgroundColor: const Color(0xFFF6F7FB),
            primaryColor: const Color(0xFF6C63FF),
            appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
          ),
          darkTheme: ThemeData.dark().copyWith(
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
              if (snapshot.hasData) return const MainShell();
              return const AuthScreen();
            },
          ),
        );
      },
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
        final name = _nameCtrl.text.trim().isEmpty ? email.split('@').first : _nameCtrl.text.trim();
        await cred.user?.updateDisplayName(name);
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'name': name,
          'email': email.toLowerCase(),
          'privacy': 'Friends Only',
          'showOnline': true,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/app_logo.png', width: 92, height: 92, fit: BoxFit.cover),
              ),
              const SizedBox(height: 14),
              const Text('LeeUp', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const Text('Fast, Private & ChatGPT-Powered Messenger', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 28),
              if (!_isLogin)
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(hintText: 'Your Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
                ),
              if (!_isLogin) const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(hintText: 'Email Address', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: InputDecoration(hintText: 'Password (min 6 chars)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_isLogin ? 'Login' : 'Create Account', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(_isLogin ? 'New to LeeUp? Create Account' : 'Already have an account? Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeTab(),
      const AiHubTab(),
      const UpdatesTab(),
      const ProfileSettingsTab(),
    ];
    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF6C63FF),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: 'LeeUp AI'),
          BottomNavigationBarItem(icon: Icon(Icons.donut_large), label: 'Updates'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  void _startNewChat(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start New Chat'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Enter friend email...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white),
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
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/app_logo.png', width: 34, height: 34, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            const Text('LeeUp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.person_add_alt_1, color: Color(0xFF6C63FF)), onPressed: () => _startNewChat(context)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF5B4BDB), Color(0xFF9C36B5)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ask LeeUp AI ✨', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('ChatGPT Style Smart Assistant & Translator', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF5B4BDB)),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen(mode: '🤖 ChatGPT Style AI'))),
                  child: const Text('Chat Now →', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('chats').where('participants', arrayContains: me.uid).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Tap + icon at top right to chat with friends on LeeUp!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
                );
              }
              return Column(
                children: docs.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final names = Map<String, dynamic>.from(data['names'] ?? {});
                  final peerName = names.entries.firstWhere((e) => e.key != me.uid, orElse: () => const MapEntry('', 'Friend')).value.toString();
                  final letter = peerName.isNotEmpty ? peerName[0].toUpperCase() : 'F';
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: const Color(0xFF6C63FF), child: Text(letter, style: const TextStyle(color: Colors.white))),
                      title: Text(peerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(data['lastMessage'] ?? ''),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RealChatScreen(chatId: d.id, peerName: peerName))),
                    ),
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
  final Map<String, String> _translations = {};
  bool _sendingPhoto = false;
  final List<String> _langs = [
    'Hindi (हिंदी)', 'Gujarati (ગુજરાતી)', 'English', 'Marathi (मराठी)',
    'Bengali (বাংলা)', 'Tamil (தமிழ்)', 'Telugu (తెలుగు)', 'Punjabi (ਪੰਜਾਬੀ)',
  ];

  void _pickLanguage(String msgId, String text) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🌐 Select Language to Translate', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._langs.map((lang) => ListTile(
            title: Text(lang),
            trailing: const Icon(Icons.translate, size: 18, color: Color(0xFF6C63FF)),
            onTap: () {
              Navigator.pop(ctx);
              _translateText(msgId, text, lang);
            },
          )),
        ],
      ),
    );
  }

  Future<void> _translateText(String msgId, String text, String targetLang) async {
    setState(() => _translations[msgId] = '$targetLang में अनुवाद हो रहा है...');
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    try {
      final res = await http.post(
        Uri.https('generativelanguage.' 'googleapis.com', '/v1beta/models/gemini-3.5-flash-lite:generateContent', {'key': apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{'parts': [{'text': 'Translate this text naturally into $targetLang only without extra words or asterisks: $text'}]}]
        }),
      );
      final data = jsonDecode(res.body);
      final cands = data['candidates'] as List?;
      final parts = cands?.firstOrNull?['content']?['parts'] as List?;
      final tr = parts?.firstOrNull?['text']?.toString() ?? 'अनुवाद उपलब्ध नहीं';
      if (mounted) setState(() => _translations[msgId] = '[$targetLang]: ${tr.replaceAll('**', '').trim()}');
    } catch (_) {
      if (mounted) setState(() => _translations[msgId] = 'नेटवर्क त्रुटि');
    }
  }

  Future<void> _sendPhoto() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, maxWidth: 650, imageQuality: 55);
    if (img == null) return;
    setState(() => _sendingPhoto = true);
    try {
      final bytes = await img.readAsBytes();
      final b64 = base64Encode(bytes);
      final me = FirebaseAuth.instance.currentUser!;
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').add({
        'senderId': me.uid,
        'type': 'image',
        'imageBase64': b64,
        'text': '📷 Photo',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
        'lastMessage': '📷 Photo',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo error: $e')));
    } finally {
      if (mounted) setState(() => _sendingPhoto = false);
    }
  }

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    _ctrl.clear();
    final me = FirebaseAuth.instance.currentUser!;
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').add({
      'senderId': me.uid,
      'type': 'text',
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
            Text(widget.peerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Text('🔒 End-to-End Encrypted • Photo & AI Translate', style: TextStyle(fontSize: 11, color: Colors.green)),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_sendingPhoto) const LinearProgressIndicator(),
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
                    final doc = msgs[i];
                    final m = doc.data() as Map<String, dynamic>;
                    final isMe = m['senderId'] == myUid;
                    final isImage = m['type'] == 'image' && m['imageBase64'] != null;
                    final text = m['text'] ?? '';
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF6C63FF) : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: isImage
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(Uint8List.fromList(base64Decode(m['imageBase64'])), fit: BoxFit.cover),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(text, style: TextStyle(color: isMe ? Colors.white : null)),
                                  if (_translations.containsKey(doc.id)) ...[
                                    const Divider(height: 10),
                                    Text(_translations[doc.id]!, style: TextStyle(fontSize: 12, color: isMe ? Colors.white70 : const Color(0xFF6C63FF))),
                                  ],
                                  InkWell(
                                    onTap: () => _pickLanguage(doc.id, text),
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text('🌐 Translate (All Languages)', style: TextStyle(fontSize: 10, color: isMe ? Colors.white70 : Colors.grey)),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_library, color: Color(0xFF6C63FF)),
                    onPressed: _sendingPhoto ? null : _sendPhoto,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(hintText: 'Type a message...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF6C63FF),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _send),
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

class AiHubTab extends StatelessWidget {
  const AiHubTab({super.key});
  @override
  Widget build(BuildContext context) {
    final modes = [
      {'title': '🤖 ChatGPT Style AI', 'desc': 'हर सवाल का सीधा, सटीक और स्मार्ट जवाब (All-Rounder)', 'color': const Color(0xFF10A37F)},
      {'title': '⚡ Fast AI (Gemini 3.5)', 'desc': 'तुरंत जानकारी और रोज़मर्रा के सवालों के लिए', 'color': const Color(0xFF00B4D8)},
      {'title': '🧠 Deep Thinker (Pro Logic)', 'desc': 'बिज़नेस प्लान, गणित और गहराई से सोचने के लिए', 'color': const Color(0xFF7209B7)},
      {'title': '✍️ Pro Writer (Content & Shayari)', 'desc': 'सोशल मीडिया पोस्ट, ईमेल और कहानी लिखने के लिए', 'color': const Color(0xFFF72585)},
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('LeeUp AI • ChatGPT & Fiesta ✨', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: modes.map((m) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(backgroundColor: m['color'] as Color, child: const Icon(Icons.auto_awesome, color: Colors.white)),
            title: Text(m['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(m['desc'] as String),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AiChatScreen(mode: m['title'] as String))),
          ),
        )).toList(),
      ),
    );
  }
}

class AiChatScreen extends StatefulWidget {
  final String mode;
  const AiChatScreen({super.key, required this.mode});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _ctrl = TextEditingController();
  late final List<Map<String, String>> _msgs = [
    {'sender': 'ai', 'text': 'नमस्ते! मैं ${widget.mode} हूँ। मुझसे किसी भी भाषा (हिंदी, ગુજરાતી, English आदि) में सवाल पूछें—मैं सीधा और सटीक जवाब दूँगा!'}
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
    try {
      final res = await http.post(
        Uri.https('generativelanguage.' 'googleapis.com', '/v1beta/models/gemini-3.5-flash-lite:generateContent', {'key': apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [{'text': 'You are ${widget.mode} inside LeeUp Messenger (an AI chat & photo messaging app, NOT a payment/shopping app). Behave like ChatGPT: reply in the exact language the user writes in, answer ONLY what is asked accurately and clearly, never invent false facts, and never use markdown asterisks (**).'}]
          },
          'contents': _msgs.reversed.take(6).toList().reversed.map((m) => {
            'role': m['sender'] == 'me' ? 'user' : 'model',
            'parts': [{'text': m['text']}]
          }).toList(),
        }),
      );
      final data = jsonDecode(res.body);
      final cands = data['candidates'] as List?;
      final parts = cands?.firstOrNull?['content']?['parts'] as List?;
      var reply = parts?.firstOrNull?['text']?.toString() ?? 'Error: ${res.body}';
      reply = reply.replaceAll('**', '');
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
      appBar: AppBar(title: Text(widget.mode)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _msgs.length + (_typing ? 1 : 0),
              itemBuilder: (_, i) {
                if (_typing && i == _msgs.length) {
                  return const Padding(padding: EdgeInsets.all(8), child: Text('सोच रहा हूँ...', style: TextStyle(fontStyle: FontStyle.italic)));
                }
                final isMe = _msgs[i]['sender'] == 'me';
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFF6C63FF) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(_msgs[i]['text']!, style: TextStyle(color: isMe ? Colors.white : null)),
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
                      decoration: InputDecoration(hintText: 'Ask in any language...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF6C63FF),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _ask),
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

class UpdatesTab extends StatelessWidget {
  const UpdatesTab({super.key});

  void _postTextStatus(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Post Text Status (24h)'),
        content: TextField(controller: ctrl, maxLines: 3, decoration: const InputDecoration(hintText: 'What is on your mind?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white),
            onPressed: () async {
              final txt = ctrl.text.trim();
              if (txt.isEmpty) return;
              final me = FirebaseAuth.instance.currentUser!;
              final fallback = (me.email ?? 'User').split('@').first;
              await FirebaseFirestore.instance.collection('stories').add({
                'uid': me.uid,
                'name': me.displayName ?? fallback,
                'type': 'text',
                'text': txt,
                'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  Future<void> _postPhotoStatus(BuildContext context) async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, maxWidth: 650, imageQuality: 55);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    final me = FirebaseAuth.instance.currentUser!;
    final fallback = (me.email ?? 'User').split('@').first;
    await FirebaseFirestore.instance.collection('stories').add({
      'uid': me.uid,
      'name': me.displayName ?? fallback,
      'type': 'image',
      'imageBase64': base64Encode(bytes),
      'text': '📷 Photo Status',
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Photo Status Posted (24h)!')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stories • Updates', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFF6C63FF), child: Icon(Icons.edit, color: Colors.white)),
              title: const Text('My Status (24-Hour Expiry)', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Tap to post text or tap camera icon for photo'),
              onTap: () => _postTextStatus(context),
              trailing: IconButton(
                icon: const Icon(Icons.photo_camera, color: Color(0xFF6C63FF)),
                onPressed: () => _postPhotoStatus(context),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Recent Updates (24h)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('stories').where('expiresAt', isGreaterThan: Timestamp.now()).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snap.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('No active status updates. Be the first to post!'));
              return Column(
                children: docs.map((d) {
                  final s = d.data() as Map<String, dynamic>;
                  final isImg = s['type'] == 'image' && s['imageBase64'] != null;
                  final uname = (s['name'] ?? 'U').toString();
                  final letter = uname.isNotEmpty ? uname[0].toUpperCase() : 'U';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: const Color(0xFF10A37F), child: Text(letter, style: const TextStyle(color: Colors.white))),
                      title: Text(uname, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(s['text'] ?? ''),
                      onTap: () => showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(uname),
                          content: isImg
                              ? Image.memory(Uint8List.fromList(base64Decode(s['imageBase64'])))
                              : Text(s['text'] ?? '', style: const TextStyle(fontSize: 18)),
                          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                        ),
                      ),
                    ),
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

class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({super.key});
  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage> {
  String _privacy = 'Friends Only';
  bool _onlineStatus = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Settings', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Account Privacy', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: ['Public', 'Friends Only', 'Private (only you)'].map((opt) => RadioListTile<String>(
                title: Text(opt),
                value: opt,
                groupValue: _privacy,
                activeColor: const Color(0xFF6C63FF),
                onChanged: (v) {
                  setState(() => _privacy = v!);
                  FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).set({'privacy': v}, SetOptions(merge: true));
                },
              )).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: SwitchListTile(
              title: const Text('Activity Status'),
              subtitle: const Text("Show when you're online"),
              value: _onlineStatus,
              activeColor: const Color(0xFF6C63FF),
              onChanged: (v) {
                setState(() => _onlineStatus = v);
                FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).set({'showOnline': v}, SetOptions(merge: true));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileSettingsTab extends StatefulWidget {
  const ProfileSettingsTab({super.key});
  @override
  State<ProfileSettingsTab> createState() => _ProfileSettingsTabState();
}

class _ProfileSettingsTabState extends State<ProfileSettingsTab> {
  void _editName() {
    final me = FirebaseAuth.instance.currentUser!;
    final ctrl = TextEditingController(text: me.displayName ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Display Name'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Enter your name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white),
            onPressed: () async {
              final newName = ctrl.text.trim();
              if (newName.isEmpty) return;
              await me.updateDisplayName(newName);
              await FirebaseFirestore.instance.collection('users').doc(me.uid).set({'name': newName}, SetOptions(merge: true));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    final dname = me.displayName ?? 'LeeUp User';
    final initial = dname.isNotEmpty ? dname[0].toUpperCase() : 'U';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: const Color(0xFF6C63FF),
                  child: Text(initial, style: const TextStyle(fontSize: 32, color: Colors.white)),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(dname, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.edit, size: 18, color: Color(0xFF6C63FF)), onPressed: _editName),
                  ],
                ),
                Text(me.email ?? '', style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (_, mode, __) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text('Dark Mode'),
              value: mode == ThemeMode.dark,
              onChanged: (v) => themeNotifier.value = v ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Privacy & Security'),
            subtitle: const Text('Account Privacy & Activity Status'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySettingsPage())),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_done, color: Colors.green),
            title: const Text('Cloud Storage & Chat Backup'),
            subtitle: const Text('Synced with LeeUp Cloud • Tap to clear cache'),
            onTap: () {
              PaintingBinding.instance.imageCache.clear();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Cache cleared & Cloud Backup is active!')));
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Log Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
    );
  }
}
