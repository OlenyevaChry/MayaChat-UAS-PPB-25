import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'chats_page.dart';
import 'users_list_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final authService = AuthService();
  int _index = 0;

  final _pages = const [ChatsPage(), UsersListPage()];

  static const Color mayanoOrange = Color(0xFFFF9800);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: mayanoOrange, // ✅ ORANGE MAYANO
        foregroundColor: Colors.white, // ✅ teks & icon jadi putih
        elevation: 0,

        title: Text(
          _index == 0 ? '𝐌𝐚𝐲𝐚𝐂𝐡𝐚𝐭' : '𝐔𝐬𝐞𝐫𝐬',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white), // ✅ putih
            tooltip: "Menu",
            position: PopupMenuPosition.under,
            offset: const Offset(0, 10),

            color: Theme.of(context).scaffoldBackgroundColor,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),

            onSelected: (value) async {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfilePage()),
                );
              } else if (value == 'logout') {
                await authService.signOut();
              }
            },

            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'profile',
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 22,
                      color: Colors.black.withOpacity(0.75), // ✅ paksa warna
                    ),
                    const SizedBox(width: 14),
                    Text(
                      "Profile",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black.withOpacity(0.80), // ✅ paksa warna
                      ),
                    ),
                  ],
                ),
              ),

              PopupMenuItem<String>(
                value: 'logout',
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: const [
                    Icon(Icons.logout, size: 22, color: Colors.red),
                    SizedBox(width: 14),
                    Text(
                      "Log out",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      body: IndexedStack(index: _index, children: _pages),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),

        selectedItemColor: mayanoOrange, // ✅ TAB AKTIF ORANGE
        unselectedItemColor: Colors.black.withOpacity(0.45),

        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400),

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: "Chats",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: "Users",
          ),
        ],
      ),
    );
  }
}
