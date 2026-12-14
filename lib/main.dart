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
