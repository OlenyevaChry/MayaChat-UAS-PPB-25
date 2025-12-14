import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'chat_page.dart';

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});

  static const Color mayanoOrange = Color(0xFFFF9800); // sama kayak HomePage

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const Center(child: Text("Belum login"));

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('members', arrayContains: currentUser.uid)
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final myChats = snapshot.data?.docs ?? [];

        if (myChats.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada chat.\nKlik tab "Users" (atau login akun lain) untuk mulai chat.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return ListView.separated(
          itemCount: myChats.length,
          // ✅ divider hilang tapi layout tetap sama
          separatorBuilder: (_, __) => const SizedBox.shrink(),
          itemBuilder: (context, index) {
            final chatData = myChats[index].data();

            final unreadMap = (chatData['unread'] as Map?) ?? {};
            final unreadCount = (unreadMap[currentUser.uid] ?? 0) as int;

            final members = (chatData['members'] as List?) ?? [];
            final memberIds = members.map((e) => e.toString()).toList();

            final peerUid = memberIds.firstWhere(
              (uid) => uid != currentUser.uid,
              orElse: () => '',
            );

            final lastMessage = (chatData['lastMessage'] ?? '').toString();
            final lastType = (chatData['lastType'] ?? 0) as int;

            String timeText = "";
            try {
              final updatedAt = chatData['updatedAt'];
              if (updatedAt != null) {
                timeText = DateFormat('HH:mm').format(updatedAt.toDate());
              }
            } catch (_) {}

            return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(peerUid)
                  .get(),
              builder: (context, userSnap) {
                final peerData = userSnap.data?.data();
                final peerName = (peerData?['name'] ?? 'Unknown').toString();
                final peerEmail = (peerData?['email'] ?? '').toString();
                final peerPhotoUrl = (peerData?['photoUrl'] ?? '').toString();

                Widget buildSubtitle() {
                  if (lastType == 2) {
                    return const Row(
                      children: [
                        Icon(Icons.emoji_emotions_outlined, size: 16),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "Sticker",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  }

                  if (lastType == 1) {
                    return const Row(
                      children: [
                        Icon(Icons.image_outlined, size: 16),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "Photo",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  }

                  final text = lastMessage.isNotEmpty ? lastMessage : peerEmail;
                  return Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  );
                }

                // ✅ kanan atas jam, kanan bawah badge (warna orange Mayano)
                Widget buildTrailing() {
                  if (timeText.isEmpty && unreadCount <= 0) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (timeText.isNotEmpty)
                        Text(
                          timeText,
                          style: TextStyle(
                            fontSize: 12,
                            color: unreadCount > 0
                                ? mayanoOrange
                                : Colors.black.withOpacity(0.45),
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                      const SizedBox(height: 6),

                      // ✅ kalau ada unread tampil badge, kalau tidak ada → placeholder (biar jam tetap sejajar nama)
                      if (unreadCount > 0)
                        Container(
                          width: 18,
                          height: 18,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: mayanoOrange,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 18, height: 18),
                    ],
                  );
                }

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: peerPhotoUrl.isNotEmpty
                        ? NetworkImage(peerPhotoUrl)
                        : null,
                    child: peerPhotoUrl.isEmpty
                        ? const Icon(Icons.person)
                        : null,
                  ),

                  // ✅ nama selalu sama (tidak berubah walau unread ada/tidak)
                  title: Text(
                    peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),

                  subtitle: buildSubtitle(),
                  trailing: buildTrailing(),

                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatPage(
                          peerUid: peerUid,
                          peerName: peerName,
                          peerPhotoUrl: peerPhotoUrl,
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
