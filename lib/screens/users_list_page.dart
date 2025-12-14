import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_page.dart';

class UsersListPage extends StatelessWidget {
  const UsersListPage({super.key});

  static const String kDefaultAbout = "Hi, I’m a new MayaChat user.";

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return currentUser == null
        ? const Center(child: Text("Belum login"))
        : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .orderBy('name') // ✅ ascending (A–Z)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              final otherUsers = docs.where((d) {
                final uid = d.data()['uid']?.toString();
                return uid != null && uid != currentUser.uid;
              }).toList();

              if (otherUsers.isEmpty) {
                return const Center(
                  child: Text(
                    "Belum ada user lain. Coba login pakai akun Google lain juga.",
                    textAlign: TextAlign.center,
                  ),
                );
              }

              // ✅ tanpa divider: pakai ListView.builder (bukan separated)
              return ListView.builder(
                itemCount: otherUsers.length,
                itemBuilder: (context, index) {
                  final data = otherUsers[index].data();

                  final name = (data['name'] ?? 'No Name').toString();

                  final aboutRaw = (data['about'] ?? '').toString().trim();
                  final about = aboutRaw.isEmpty ? kDefaultAbout : aboutRaw;

                  final photoUrl = (data['photoUrl'] ?? '').toString();
                  final uid = (data['uid'] ?? '').toString();

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                      child: photoUrl.isEmpty ? const Icon(Icons.person) : null,
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600, // ✅ BOLD dikit
                      ),
                    ),
                    subtitle: Text(
                      about,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            peerUid: uid,
                            peerName: name,
                            peerPhotoUrl: photoUrl,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
  }
}
