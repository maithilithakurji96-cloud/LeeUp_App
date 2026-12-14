import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
            scaffoldBackgroundColor: Colors.white,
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
              if (snapshot.hasData) return MainShell();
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
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 650, imageQuality: 55);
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
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Photo Status Posted!')));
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
              title: const Text('My Status', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Tap to write text or tap camera for photo'),
              onTap: () => _postTextStatus(context),
              trailing: IconButton(icon: const Icon(Icons.photo_camera, color: Color(0xFF6C63FF)), onPressed: () => _postPhotoStatus(context)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Recent Updates', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('stories').limit(25).snapshots(),
            builder: (context, snap) {
              if (snap.hasError) return const Text('Please publish stories rule in Firebase Console.');
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snap.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('No status updates yet. Tap My Status above to post!'));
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
                          content: isImg ? Image.memory(Uint8List.fromList(base64Decode(s['imageBase64']))) : Text(s['text'] ?? '', style: const TextStyle(fontSize: 18)),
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
        title: const Text('Edit Name'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Your name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white),
            onPressed: () async {
              final n = ctrl.text.trim();
              if (n.isEmpty) return;
              await me.updateDisplayName(n);
              await FirebaseFirestore.instance.collection('users').doc(me.uid).set({'name': n}, SetOptions(merge: true));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _changeDp() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 300, imageQuality: 55);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    final me = FirebaseAuth.instance.currentUser!;
    await FirebaseFirestore.instance.collection('users').doc(me.uid).set({'photoBase64': base64Encode(bytes)}, SetOptions(merge: true));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profile Photo Updated!')));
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
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(me.uid).snapshots(),
            builder: (context, snap) {
              final data = snap.data?.data() as Map<String, dynamic>?;
              final photoB64 = data?['photoBase64'] as String?;
              return Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _changeDp,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: const Color(0xFF6C63FF),
                            backgroundImage: photoB64 != null ? MemoryImage(Uint8List.fromList(base64Decode(photoB64))) : null,
                            child: photoB64 == null ? Text(initial, style: const TextStyle(fontSize: 32, color: Colors.white)) : null,
                          ),
                          const CircleAvatar(radius: 14, backgroundColor: Color(0xFF10A37F), child: Icon(Icons.camera_alt, size: 15, color: Colors.white)),
                        ],
                      ),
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
              );
            },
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
            leading: const Icon(Icons.share, color: Color(0xFF6C63FF)),
            title: const Text('Share LeeUp App'),
            subtitle: const Text('Copy invite message for friends'),
            onTap: () {
              Clipboard.setData(const ClipboardData(text: 'Join me on LeeUp Messenger! Chat, Photo Sharing & ChatGPT Style AI in one app ✨'));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Invite link copied! Paste & share on WhatsApp.')));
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
      const AiChatScreen(mode: 'LeeUp AI'),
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
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: 'ChatGPT AI'),
          BottomNavigationBarItem(icon: Icon(Icons.donut_large), label: 'Updates'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  void _openUserDirectory(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Start New Chat (Tap Any User)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').limit(50).snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final users = snap.data!.docs.where((d) => d.id != me.uid).toList();
                  if (users.isEmpty) return const Center(child: Text('No other users yet. Share LeeUp with friends!'));
                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (_, i) {
                      final u = users[i].data() as Map<String, dynamic>;
                      final uname = (u['name'] ?? 'User').toString();
                      final letter = uname.isNotEmpty ? uname[0].toUpperCase() : 'U';
                      return ListTile(
                        leading: CircleAvatar(backgroundColor: const Color(0xFF6C63FF), child: Text(letter, style: const TextStyle(color: Colors.white))),
                        title: Text(uname, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(u['email'] ?? ''),
                        trailing: const Icon(Icons.chat, color: Color(0xFF6C63FF)),
                        onTap: () async {
                          final ids = [me.uid, u['uid']]..sort();
                          final chatId = ids.join('_');
                          await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
                            'participants': ids,
                            'names': {me.uid: me.displayName ?? me.email, u['uid']: uname},
                            'lastMessage': 'Say Hi!',
                            'updatedAt': FieldValue.serverTimestamp(),
                          }, SetOptions(merge: true));
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => RealChatScreen(chatId: chatId, peerName: uname)));
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/app_logo.png', width: 34, height: 34, fit: BoxFit.cover)),
            const SizedBox(width: 10),
            const Text('LeeUp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.person_add_alt_1, color: Color(0xFF6C63FF)), onPressed: () => _openUserDirectory(context))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF5B4BDB), Color(0xFF9C36B5)]), borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ask LeeUp AI ✨', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('ChatGPT Interface • Photo & Multi-Language', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF5B4BDB)),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen(mode: 'LeeUp AI'))),
                  child: const Text('Ask AI →', style: TextStyle(fontWeight: FontWeight.bold)),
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
                return const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Tap + icon at top right to select any friend and chat!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))));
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
  final List<String> _langs = ['Hindi (हिंदी)', 'Gujarati (ગુજરાતી)', 'English', 'Marathi (मराठी)', 'Bengali (বাংলা)', 'Tamil (தமிழ்)'];

  void _pickLanguage(String msgId, String text) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🌐 Select Language', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ..._langs.map((lang) => ListTile(
            title: Text(lang),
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
        body: jsonEncode({'contents': [{'parts': [{'text': 'Translate naturally into $targetLang only without asterisks: $text'}]}]}),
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
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 650, imageQuality: 55);
    if (img == null) return;
    setState(() => _sendingPhoto = true);
    try {
      final bytes = await img.readAsBytes();
      final me = FirebaseAuth.instance.currentUser!;
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').add({
        'senderId': me.uid,
        'type': 'image',
        'imageBase64': base64Encode(bytes),
        'text': '📷 Photo',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({'lastMessage': '📷 Photo', 'updatedAt': FieldValue.serverTimestamp()});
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
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({'lastMessage': txt, 'updatedAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: Text(widget.peerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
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
                    if (!isMe && m['read'] != true) doc.reference.update({'read': true});
                    final isImage = m['type'] == 'image' && m['imageBase64'] != null;
                    final text = m['text'] ?? '';
                    return GestureDetector(
                      onLongPress: isMe ? () => doc.reference.delete() : null,
                      child: Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(10),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          decoration: BoxDecoration(color: isMe ? const Color(0xFF6C63FF) : const Color(0xFFF1F2F6), borderRadius: BorderRadius.circular(16)),
                          child: isImage
                              ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(Uint8List.fromList(base64Decode(m['imageBase64']))))
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(text, style: TextStyle(color: isMe ? Colors.white : Colors.black87)),
                                    if (_translations.containsKey(doc.id)) ...[
                                      const Divider(height: 10),
                                      Text(_translations[doc.id]!, style: TextStyle(fontSize: 12, color: isMe ? Colors.white70 : const Color(0xFF6C63FF))),
                                    ],
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(onTap: () => _pickLanguage(doc.id, text), child: Text('🌐 Translate', style: TextStyle(fontSize: 10, color: isMe ? Colors.white70 : Colors.grey))),
                                        if (isMe) ...[const SizedBox(width: 8), Icon(Icons.done_all, size: 14, color: m['read'] == true ? Colors.lightBlueAccent : Colors.white60)],
                                      ],
                                    ),
                                  ],
                                ),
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
                  IconButton(icon: const Icon(Icons.photo_library, color: Color(0xFF6C63FF)), onPressed: _sendingPhoto ? null : _sendPhoto),
                  Expanded(child: TextField(controller: _ctrl, decoration: InputDecoration(hintText: 'Message...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24))))),
                  const SizedBox(width: 8),
                  CircleAvatar(backgroundColor: const Color(0xFF6C63FF), child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _send)),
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
  final String mode;
  const AiChatScreen({super.key, required this.mode});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _ctrl = TextEditingController();
  final List<Map<String, String>> _msgs = [];
  bool _typing = false;
  String _selectedPersona = 'ChatGPT Mode';

  Future<void> _ask([String? preset]) async {
    final txt = (preset ?? _ctrl.text).trim();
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
          'systemInstruction': {'parts': [{'text': 'You are LeeUp AI ($_selectedPersona) inside LeeUp Messenger (an AI chat & photo messaging app, NOT a payment app). Behave like ChatGPT: reply in the user language, give direct, accurate answers, and never use markdown asterisks (**).'}]},
          'contents': _msgs.reversed.take(6).toList().reversed.map((m) => {'role': m['sender'] == 'me' ? 'user' : 'model', 'parts': [{'text': m['text']}]}).toList(),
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

  Future<void> _askWithPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 650, imageQuality: 55);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    final prompt = _ctrl.text.trim().isEmpty ? 'इस फोटो में क्या है, विस्तार से बताएं?' : _ctrl.text.trim();
    _ctrl.clear();
    setState(() {
      _msgs.add({'sender': 'me', 'text': '📷 $prompt'});
      _typing = true;
    });
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    try {
      final res = await http.post(
        Uri.https('generativelanguage.' 'googleapis.com', '/v1beta/models/gemini-3.5-flash-lite:generateContent', {'key': apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{'parts': [{'text': '$prompt (Reply cleanly without markdown asterisks)'}, {'inlineData': {'mimeType': 'image/jpeg', 'data': base64Encode(bytes)}}]}]
        }),
      );
      final data = jsonDecode(res.body);
      final cands = data['candidates'] as List?;
      final parts = cands?.firstOrNull?['content']?['parts'] as List?;
      var reply = parts?.firstOrNull?['text']?.toString() ?? 'फोटो समझ नहीं आई';
      reply = reply.replaceAll('**', '');
      if (mounted) setState(() => _msgs.add({'sender': 'ai', 'text': reply}));
    } catch (e) {
      if (mounted) setState(() => _msgs.add({'sender': 'ai', 'text': 'Error: $e'}));
    } finally {
      if (mounted) setState(() => _typing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: () => setState(() => _selectedPersona = _selectedPersona == 'ChatGPT Mode' ? 'Deep Thinker 🧠' : 'ChatGPT Mode'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: isDark ? Colors.white10 : const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF6C63FF)),
                const SizedBox(width: 6),
                Text(_selectedPersona, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF6C63FF))),
              ],
            ),
          ),
        ),
        centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => _msgs.clear()))],
      ),
      body: Column(
        children: [
          Expanded(
            child: _msgs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.school_outlined), title: const Text('Learn something'), onTap: () => _ask('मुझे आज कुछ नया और रोचक सिखाओ')),
                        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.image_outlined), title: const Text('Ask about a photo'), onTap: _askWithPhoto),
                        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.edit_outlined), title: const Text('Write or edit'), onTap: () => _ask('मेरे लिए एक शानदार व्हाट्सएप स्टेटस या ईमेल लिखो')),
                        const SizedBox(height: 16),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _msgs.length + (_typing ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (_typing && i == _msgs.length) return const Padding(padding: EdgeInsets.all(8), child: Text('● सोच रहा हूँ...', style: TextStyle(color: Colors.grey)));
                      final isMe = _msgs[i]['sender'] == 'me';
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(14),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                          decoration: BoxDecoration(color: isMe ? (isDark ? const Color(0xFF2B294E) : const Color(0xFFF1F2F6)) : Colors.transparent, borderRadius: BorderRadius.circular(18)),
                          child: SelectableText(_msgs[i]['text']!, style: const TextStyle(fontSize: 15, height: 1.4)),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1C38) : const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(30)),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.add), onPressed: _askWithPhoto),
                    Expanded(child: TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'Ask LeeUp AI', border: InputBorder.none), onSubmitted: (_) => _ask())),
                    IconButton(icon: const Icon(Icons.mic_none), onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कीबोर्ड के माइक आइकन से बोलकर लिखें 🎤')))),
                    CircleAvatar(radius: 18, backgroundColor: const Color(0xFF10A37F), child: IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 20), onPressed: () => _ask())),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
