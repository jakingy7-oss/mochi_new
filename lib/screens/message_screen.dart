import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';

class RegisteredUserModel {
  final String userId;
  final String userName;
  final String? avatarPath;

  RegisteredUserModel({
    required this.userId,
    required this.userName,
    this.avatarPath,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarPath': avatarPath,
      };

  factory RegisteredUserModel.fromJson(Map<String, dynamic> json) =>
      RegisteredUserModel(
        userId: json['userId'] ?? '',
        userName: json['userName'] ?? 'User',
        avatarPath: json['avatarPath'],
      );
}

class ChatMessageItem {
  final String senderId;
  final String text;
  final String time;

  ChatMessageItem({
    required this.senderId,
    required this.text,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
        'senderId': senderId,
        'text': text,
        'time': time,
      };

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) =>
      ChatMessageItem(
        senderId: json['senderId'] ?? '',
        text: json['text'] ?? '',
        time: json['time'] ?? '',
      );
}

class SocialUserModel {
  final String userId;
  final String userName;
  final String? avatarPath;
  String relationStatus;
  final List<ChatMessageItem> messages;

  SocialUserModel({
    required this.userId,
    required this.userName,
    this.avatarPath,
    required this.relationStatus,
    List<ChatMessageItem>? messages,
  }) : messages = messages ?? [];

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarPath': avatarPath,
        'relationStatus': relationStatus,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory SocialUserModel.fromJson(Map<String, dynamic> json) =>
      SocialUserModel(
        userId: json['userId'] ?? '',
        userName: json['userName'] ?? 'User',
        avatarPath: json['avatarPath'],
        relationStatus: json['relationStatus'] ?? 'sent_pending',
        messages: (json['messages'] as List<dynamic>? ?? [])
            .map((m) => ChatMessageItem.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  static Future<void> registerUserInDatabase({
    required String userId,
    required String userName,
    String? avatarPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final rawDb = prefs.getString('mochi_registered_users_db');
    final List<RegisteredUserModel> users = rawDb != null && rawDb.isNotEmpty
        ? (jsonDecode(rawDb) as List)
            .map((e) => RegisteredUserModel.fromJson(e))
            .toList()
        : [];

    final idx = users.indexWhere((u) => u.userId == userId);
    final updated = RegisteredUserModel(
      userId: userId,
      userName: userName,
      avatarPath: avatarPath,
    );
    if (idx != -1) {
      users[idx] = updated;
    } else {
      users.add(updated);
    }

    await prefs.setString(
      'mochi_registered_users_db',
      jsonEncode(users.map((u) => u.toJson()).toList()),
    );
  }

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  int _selectedTopTab = 0;
  String _currentUserId = "";
  List<RegisteredUserModel> _registeredUsersDb = [];
  List<SocialUserModel> _relations = [];
  List<String> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('saved_name') ?? "Mochi User";
    final savedDp = prefs.getString('saved_dp_path');
    String savedId = prefs.getString('saved_user_id') ?? "";

    if (savedId.isEmpty) {
      savedId = "436001";
      await prefs.setString('saved_user_id', savedId);
    }

    await MessageScreen.registerUserInDatabase(
      userId: savedId,
      userName: savedName,
      avatarPath: savedDp,
    );

    final rawDb = prefs.getString('mochi_registered_users_db');
    final relRaw = prefs.getString('mochi_social_relations');
    final notifs = prefs.getStringList('mochi_system_notifications') ?? [];

    if (!mounted) return;
    setState(() {
      _currentUserId = savedId;
      _registeredUsersDb = rawDb != null && rawDb.isNotEmpty
          ? (jsonDecode(rawDb) as List)
              .map((e) => RegisteredUserModel.fromJson(e))
              .toList()
          : [];
      _relations = relRaw != null && relRaw.isNotEmpty
          ? (jsonDecode(relRaw) as List)
              .map((e) => SocialUserModel.fromJson(e))
              .toList()
          : [];
      _notifications = notifs;
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'mochi_social_relations',
      jsonEncode(_relations.map((r) => r.toJson()).toList()),
    );
    await prefs.setStringList('mochi_system_notifications', _notifications);
  }

  String _nowTime() {
    final n = DateTime.now();
    return "${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}";
  }

  Widget _avatarBox(String? path, {double size = 48}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MochiTheme.goldTop, width: 1.5),
        color: const Color(0xFF0A0922),
        image: path != null
            ? DecorationImage(
                image: kIsWeb
                    ? NetworkImage(path)
                    : FileImage(File(path)) as ImageProvider,
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: path == null
          ? const Icon(Icons.person_rounded, color: Colors.white70, size: 26)
          : null,
    );
  }

  void _openSearchPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SearchByIdScreen(
          currentUserId: _currentUserId,
          dbUsers: _registeredUsersDb,
          relations: _relations,
          onSendRequest: (target) async {
            final idx = _relations.indexWhere((r) => r.userId == target.userId);
            setState(() {
              if (idx != -1) {
                _relations[idx].relationStatus = 'sent_pending';
              } else {
                _relations.insert(
                  0,
                  SocialUserModel(
                    userId: target.userId,
                    userName: target.userName,
                    avatarPath: target.avatarPath,
                    relationStatus: 'sent_pending',
                  ),
                );
              }
              _notifications.insert(
                0,
                "Friend request sent to ${target.userName} (ID: ${target.userId}) at ${_nowTime()}",
              );
            });
            await _saveData();
          },
        ),
      ),
    );
  }

  void _openRequestsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FriendRequestsScreen(
          relations: _relations,
          onAccept: (u) async {
            setState(() {
              u.relationStatus = 'accepted';
              _notifications.insert(
                0,
                "You accepted ${u.userName}'s friend request at ${_nowTime()}",
              );
            });
            await _saveData();
          },
          onReject: (u) async {
            setState(() {
              u.relationStatus = 'rejected';
              _notifications.insert(
                0,
                "You rejected ${u.userName}'s friend request at ${_nowTime()}",
              );
            });
            await _saveData();
          },
        ),
      ),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _NotificationsScreen(
          notifications: _notifications,
          onClear: () async {
            setState(() => _notifications.clear());
            await _saveData();
          },
        ),
      ),
    );
  }

  void _openChat(SocialUserModel friend) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DirectChatScreen(
          myId: _currentUserId,
          friend: friend,
          onSend: (txt) async {
            setState(() {
              friend.messages.add(
                ChatMessageItem(
                  senderId: _currentUserId,
                  text: txt,
                  time: _nowTime(),
                ),
              );
            });
            await _saveData();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _relations
        .where((u) => u.relationStatus == 'received_pending')
        .length;

    return SizedBox.expand(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 16, 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _selectedTopTab = 0),
                  child: Text(
                    "Message",
                    style: TextStyle(
                      color: _selectedTopTab == 0
                          ? MochiTheme.goldTop
                          : Colors.white.withOpacity(0.85),
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Container(
                    width: 1.5,
                    height: 18,
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _selectedTopTab = 1),
                  child: Text(
                    "Friends",
                    style: TextStyle(
                      color: _selectedTopTab == 1
                          ? MochiTheme.goldTop
                          : Colors.white.withOpacity(0.85),
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _openRequestsPage,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: MochiTheme.goldTop,
                        size: 28,
                      ),
                      if (pendingCount > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: MochiTheme.neonPink,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "$pendingCount",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _selectedTopTab == 0 ? _buildMessageTab() : _buildFriendsTab(),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageTab() {
    final chats = _relations
        .where((u) => u.relationStatus == 'accepted' && u.messages.isNotEmpty)
        .toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      children: [
        GestureDetector(
          onTap: _openNotifications,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [MochiTheme.goldTop, MochiTheme.goldBottom],
                    ),
                  ),
                  child: const Icon(
                    Icons.notifications_rounded,
                    color: Color(0xFF150D38),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    "Notification",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_notifications.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: MochiTheme.neonPurple,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "${_notifications.length}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (chats.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 110),
            child: Column(
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 54,
                  color: Colors.white.withOpacity(0.22),
                ),
                const SizedBox(height: 10),
                Text(
                  "No messages yet",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          ...chats.map((u) {
            final last = u.messages.last;
            return GestureDetector(
              onTap: () => _openChat(u),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF150D38).withOpacity(0.82),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: MochiTheme.neonPurple.withOpacity(0.45),
                  ),
                ),
                child: Row(
                  children: [
                    _avatarBox(u.avatarPath),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                u.userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                ),
                              ),
                              Text(
                                last.time,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            last.text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFriendsTab() {
    final sentList = _relations
        .where((u) =>
            u.relationStatus == 'sent_pending' ||
            u.relationStatus == 'accepted')
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: GestureDetector(
            onTap: _openSearchPage,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF150D38).withOpacity(0.85),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MochiTheme.goldTop.withOpacity(0.7)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search_rounded, color: MochiTheme.goldTop, size: 22),
                  SizedBox(width: 10),
                  Text(
                    "Search by User ID to add friend...",
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Spacer(),
                  Icon(Icons.person_add_rounded,
                      color: MochiTheme.goldTop, size: 20),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: sentList.isEmpty
              ? Center(
                  child: Text(
                    "No friends added yet",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 15,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sentList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final u = sentList[idx];
                    final accepted = u.relationStatus == 'accepted';
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF150D38).withOpacity(0.82),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: MochiTheme.neonPurple.withOpacity(0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          _avatarBox(u.avatarPath),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  u.userName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15.5,
                                  ),
                                ),
                                Text(
                                  "ID: ${u.userId}",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (accepted)
                            GestureDetector(
                              onTap: () => _openChat(u),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: const LinearGradient(
                                    colors: [
                                      MochiTheme.neonPurple,
                                      MochiTheme.neonBlue,
                                    ],
                                  ),
                                ),
                                child: const Text(
                                  "Message",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: Colors.white.withOpacity(0.12),
                              ),
                              child: const Text(
                                "Pending",
                                style: TextStyle(
                                  color: MochiTheme.goldTop,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SearchByIdScreen extends StatefulWidget {
  final String currentUserId;
  final List<RegisteredUserModel> dbUsers;
  final List<SocialUserModel> relations;
  final Future<void> Function(RegisteredUserModel) onSendRequest;

  const _SearchByIdScreen({
    required this.currentUserId,
    required this.dbUsers,
    required this.relations,
    required this.onSendRequest,
  });

  @override
  State<_SearchByIdScreen> createState() => _SearchByIdScreenState();
}

class _SearchByIdScreenState extends State<_SearchByIdScreen> {
  final TextEditingController _ctrl = TextEditingController();
  String _q = "";

  @override
  Widget build(BuildContext context) {
    final matches = _q.isEmpty
        ? <RegisteredUserModel>[]
        : widget.dbUsers
            .where((u) =>
                u.userId != widget.currentUserId &&
                u.userId.toLowerCase().startsWith(_q.toLowerCase()))
            .toList();

    return Scaffold(
      body: WavyBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF150D38),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: MochiTheme.goldTop, width: 1.5),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                        onChanged: (v) => setState(() => _q = v.trim()),
                        decoration: InputDecoration(
                          hintText: "Enter User ID (e.g. 436)...",
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.45),
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _q.isEmpty
                  ? Center(
                      child: Text(
                        "Type starting digits of a registered User ID",
                        style: TextStyle(color: Colors.white.withOpacity(0.5)),
                      ),
                    )
                  : matches.isEmpty
                      ? const Center(
                          child: Text(
                            "User not found",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: matches.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, idx) {
                            final u = matches[idx];
                            final rel = widget.relations
                                .where((r) => r.userId == u.userId)
                                .toList();
                            final st =
                                rel.isNotEmpty ? rel.first.relationStatus : null;

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF150D38).withOpacity(0.85),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: MochiTheme.neonPurple.withOpacity(0.5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: MochiTheme.goldTop,
                                        width: 1.5,
                                      ),
                                      color: const Color(0xFF0A0922),
                                      image: u.avatarPath != null
                                          ? DecorationImage(
                                              image: kIsWeb
                                                  ? NetworkImage(u.avatarPath!)
                                                  : FileImage(
                                                          File(u.avatarPath!))
                                                      as ImageProvider,
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: u.avatarPath == null
                                        ? const Icon(Icons.person_rounded,
                                            color: Colors.white70)
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          u.userName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                        Text(
                                          "ID: ${u.userId}",
                                          style: const TextStyle(
                                            color: MochiTheme.goldTop,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (st == 'accepted')
                                    const Text("Friend",
                                        style: TextStyle(color: Colors.white70))
                                  else if (st == 'sent_pending')
                                    const Text("Requested",
                                        style:
                                            TextStyle(color: MochiTheme.goldTop))
                                  else
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: MochiTheme.goldTop,
                                      ),
                                      onPressed: () async {
                                        await widget.onSendRequest(u);
                                        setState(() {});
                                      },
                                      child: const Text(
                                        "Add Friend",
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendRequestsScreen extends StatefulWidget {
  final List<SocialUserModel> relations;
  final Future<void> Function(SocialUserModel) onAccept;
  final Future<void> Function(SocialUserModel) onReject;

  const _FriendRequestsScreen({
    required this.relations,
    required this.onAccept,
    required this.onReject,
  });

  @override
  State<_FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends State<_FriendRequestsScreen> {
  @override
  Widget build(BuildContext context) {
    final incoming = widget.relations
        .where((u) => u.relationStatus == 'received_pending')
        .toList();

    return Scaffold(
      body: WavyBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    "Friend Requests",
                    style: TextStyle(
                      color: MochiTheme.goldTop,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: incoming.isEmpty
                  ? Center(
                      child: Text(
                        "No friend requests",
                        style: TextStyle(color: Colors.white.withOpacity(0.6)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: incoming.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final req = incoming[idx];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF150D38).withOpacity(0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: MochiTheme.neonPurple.withOpacity(0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: MochiTheme.goldTop,
                                    width: 1.5,
                                  ),
                                  color: const Color(0xFF0A0922),
                                  image: req.avatarPath != null
                                      ? DecorationImage(
                                          image: kIsWeb
                                              ? NetworkImage(req.avatarPath!)
                                              : FileImage(File(req.avatarPath!))
                                                  as ImageProvider,
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: req.avatarPath == null
                                    ? const Icon(Icons.person_rounded,
                                        color: Colors.white70)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      req.userName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    Text(
                                      "ID: ${req.userId}",
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await widget.onReject(req);
                                  setState(() {});
                                },
                                child: const Text(
                                  "Reject",
                                  style: TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: MochiTheme.goldTop,
                                ),
                                onPressed: () async {
                                  await widget.onAccept(req);
                                  setState(() {});
                                },
                                child: const Text(
                                  "Accept",
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsScreen extends StatefulWidget {
  final List<String> notifications;
  final Future<void> Function() onClear;

  const _NotificationsScreen({
    required this.notifications,
    required this.onClear,
  });

  @override
  State<_NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<_NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    "Notifications",
                    style: TextStyle(
                      color: MochiTheme.goldTop,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (widget.notifications.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        await widget.onClear();
                        setState(() {});
                      },
                      child: const Text("Clear All",
                          style: TextStyle(color: MochiTheme.neonPink)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: widget.notifications.isEmpty
                  ? Center(
                      child: Text(
                        "No notifications yet",
                        style: TextStyle(color: Colors.white.withOpacity(0.55)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: widget.notifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) => Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF150D38).withOpacity(0.85),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: MochiTheme.neonPurple.withOpacity(0.45),
                          ),
                        ),
                        child: Text(
                          widget.notifications[idx],
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectChatScreen extends StatefulWidget {
  final String myId;
  final SocialUserModel friend;
  final Future<void> Function(String) onSend;

  const _DirectChatScreen({
    required this.myId,
    required this.friend,
    required this.onSend,
  });

  @override
  State<_DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<_DirectChatScreen> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    widget.friend.userName,
                    style: const TextStyle(
                      color: MochiTheme.goldTop,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: widget.friend.messages.length,
                itemBuilder: (context, idx) {
                  final m = widget.friend.messages[idx];
                  final isMe = m.senderId == widget.myId;
                  return Align(
                    alignment:
                        isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: isMe
                            ? MochiTheme.neonPurple
                            : const Color(0xFF150D38),
                        border: Border.all(
                          color: isMe
                              ? MochiTheme.goldTop
                              : MochiTheme.neonPurple,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(m.text,
                              style: const TextStyle(color: Colors.white)),
                          const SizedBox(height: 3),
                          Text(
                            m.time,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.55),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              color: const Color(0xFF0A0922),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Type a message...",
                        hintStyle:
                            TextStyle(color: Colors.white.withOpacity(0.45)),
                        filled: true,
                        fillColor: const Color(0xFF150D38),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.send_rounded,
                        color: MochiTheme.goldTop, size: 28),
                    onPressed: () async {
                      final txt = _ctrl.text.trim();
                      if (txt.isEmpty) return;
                      _ctrl.clear();
                      await widget.onSend(txt);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}