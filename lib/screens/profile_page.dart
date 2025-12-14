import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // ✅ HARUS SAMA PERSIS dengan HomePage
  static const Color mayanoOrange = Color(0xFFFF9800);

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _picker = ImagePicker();

  User? get _user => _auth.currentUser;

  Future<DocumentSnapshot<Map<String, dynamic>>> _userDoc() async {
    final u = _user;
    if (u == null) throw Exception("Belum login");
    return _db.collection('users').doc(u.uid).get();
  }

  Future<void> _editField({
    required String title,
    required String fieldKey, // "name" / "about"
    required String currentValue,
    int maxLines = 1,
    int? maxLength,
  }) async {
    final ctrl = TextEditingController(text: currentValue);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Edit $title"),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: maxLines,
          maxLength: maxLength,
          cursorColor: mayanoOrange,
          decoration: InputDecoration(
            hintText: "Masukkan $title",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: mayanoOrange),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: mayanoOrange.withOpacity(0.75)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: mayanoOrange, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              foregroundColor: mayanoOrange, // ✅ Cancel orange
            ),
            child: const Text(
              "Cancel",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: mayanoOrange, // ✅ Save orange
              foregroundColor: Colors.white,
            ),
            child: const Text(
              "Save",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (saved != true) return;

    final newValue = ctrl.text.trim();
    if (newValue.isEmpty) return;

    final u = _user;
    if (u == null) return;

    await _db.collection('users').doc(u.uid).set({
      fieldKey: newValue,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (fieldKey == 'name') {
      await u.updateDisplayName(newValue);
    }

    if (mounted) setState(() {});
  }

  Future<void> _pickProfileImage() async {
    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (!mounted) return;

    if (xfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Batal memilih gambar")),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Gambar dipilih: ${xfile.name}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) {
      return const Scaffold(body: Center(child: Text("Belum login")));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: mayanoOrange,
        foregroundColor: Colors.white, // ✅ back icon & title jadi putih otomatis
        elevation: 0,
        title: const Text(
          "𝐏𝐫𝐨𝐟𝐢𝐥𝐞",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _userDoc(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text("Error: ${snap.error}"));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snap.data!.data() ?? {};
          final name = (data['name'] ?? u.displayName ?? "-").toString();
          final email = (data['email'] ?? u.email ?? "-").toString();
          final aboutRaw = (data['about'] ?? '').toString().trim();
          final about =
              aboutRaw.isEmpty ? "Hi, I’m a new MayaChat user." : aboutRaw;

          final photoUrl = (data['photoUrl'] ?? u.photoURL ?? '').toString();

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 70,
                  backgroundImage:
                      photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty
                      ? const Icon(Icons.person, size: 70)
                      : null,
                ),
                const SizedBox(height: 12),

                // ✅ Change picture orange Mayano
                TextButton(
                  onPressed: _pickProfileImage,
                  child: const Text(
                    "Change picture",
                    style: TextStyle(
                      color: mayanoOrange,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text(
                    "Name",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(name, style: const TextStyle(fontSize: 16)),
                  trailing: const Icon(Icons.edit, size: 18, color: mayanoOrange),
                  onTap: () => _editField(
                    title: "Name",
                    fieldKey: "name",
                    currentValue: name == "-" ? "" : name,
                  ),
                ),

                const SizedBox(height: 10),

                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text(
                    "About",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(about, style: const TextStyle(fontSize: 16)),
                  trailing: const Icon(Icons.edit, size: 18, color: mayanoOrange),
                  onTap: () => _editField(
                    title: "About",
                    fieldKey: "about",
                    currentValue: about == "-" ? "" : about,
                    maxLines: 2,
                    maxLength: 50,
                  ),
                ),

                const SizedBox(height: 10),

                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text(
                    "Email",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(email, style: const TextStyle(fontSize: 16)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
