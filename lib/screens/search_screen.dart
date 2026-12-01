import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'me_profile_screen.dart';
import 'message_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  int _tabIndex = 0; // 0 = Room, 1 = User

  List> _roomResults = [];
  List<RegisteredUserModel> _userResults = [];

  Future<void> _performSearch(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _roomResults = [];
        _userResults = [];
      });
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    // 1. Search Real Rooms
    final rawRooms = prefs.getString('mochi_rooms_ranking_db');
    final List> rooms =
        rawRooms != null && rawRooms.isNotEmpty
            ? List>.from(jsonDecode(rawRooms))
            : [];
    final matchedRooms = rooms.where((r) {
      final id = (r['roomId'] ?? '').toString().toLowerCase();
      final name = (r['roomName'] ?? '').toString().toLowerCase();
      return id.contains(q) || name.contains(q);
    }).toList();

    // 2. Search Real Registered Users
    final rawUsers = prefs.getString('mochi_registered_users_db');
    final List<RegisteredUserModel> users =
        rawUsers != null && rawUsers.isNotEmpty
            ? (jsonDecode(rawUsers) as List)
                .map((e) => RegisteredUserModel.fromJson(e))
                .toList()
            : [];
    final matchedUsers = users.where((u) {
      return u.userId.toLowerCase().contains(q) ||
          u.userName.toLowerCase().contains(q);
    }).toList();

    if (!mounted) return;
    setState(() {
      _roomResults = matchedRooms;
      _userResults = matchedUsers;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool hasResults =
        _tabIndex == 0 ? _roomResults.isNotEmpty : _userResults.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2B2112),
              Color(0xFF14100C),
              Color(0xFF0E0C08),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Search Bar (<   [Enter Room ID/ User ID        🔍])
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: _performSearch,
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  hintText: "Enter Room ID/ User ID",
                                  hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.45),
                                    fontSize: 14.5,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _performSearch(_searchCtrl.text),
                              child: const Icon(
                                Icons.search_rounded,
                                color: Colors.white70,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Room | User Tabs
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildTab("Room", 0),
                    const SizedBox(width: 34),
                    _buildTab("User", 1),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Results or Golden Treasure Empty State
              Expanded(
                child: !hasResults
                    ? Center(
                        child: Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFFFFD56B).withOpacity(0.25),
                                const Color(0xFF282016),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFD56B).withOpacity(0.6),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.inventory_2_rounded,
                            color: Color(0xFFFFD56B),
                            size: 46,
                          ),
                        ),
                      )
                    : _tabIndex == 0
                        ? ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _roomResults.length,
                            itemBuilder: (_, idx) {
                              final r = _roomResults[idx];
                              return ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFF2C2217),
                                  child: Icon(
                                    Icons.mic_rounded,
                                    color: Color(0xFFFFD56B),
                                  ),
                                ),
                                title: Text(
                                  r['roomName'] ?? 'Room',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                subtitle: Text(
                                  "Room ID: ${r['roomId']}",
                                  style: const TextStyle(
                                    color: Color(0xFFFFD56B),
                                  ),
                                ),
                              );
                            },
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _userResults.length,
                            itemBuilder: (_, idx) {
                              final u = _userResults[idx];
                              return ListTile(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MeProfileScreen(
                                        viewingUserId: u.userId,
                                      ),
                                    ),
                                  );
                                },
                                leading: ClipOval(
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    color: const Color(0xFF2C2217),
                                    child: u.avatarPath == null
                                        ? const Icon(
                                            Icons.person_rounded,
                                            color: Colors.white70,
                                          )
                                        : (kIsWeb
                                            ? Image.network(
                                                u.avatarPath!,
                                                fit: BoxFit.cover,
                                              )
                                            : Image.file(
                                                File(u.avatarPath!),
                                                fit: BoxFit.cover,
                                              )),
                                  ),
                                ),
                                title: Text(
                                  u.userName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  "ID: ${u.userId}",
                                  style: const TextStyle(
                                    color: Color(0xFFFFD56B),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isSel = _tabIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _tabIndex = index),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: isSel
                  ? const Color(0xFFFFB300)
                  : Colors.white.withOpacity(0.55),
              fontSize: 16,
              fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            height: 2.5,
            width: isSel ? 34 : 0,
            decoration: BoxDecoration(
              color: const Color(0xFFFFB300),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}