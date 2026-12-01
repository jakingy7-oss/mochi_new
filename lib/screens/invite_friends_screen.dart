import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import 'message_screen.dart';

typedef InvitedFriendMap = Map<String, dynamic>;

class InviteCommissionService {
  static Future<void> rewardInviterOnRecharge({
    required String buyerUserId,
    required int purchasedCoins,
  }) async {
    if (purchasedCoins <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final inviterId = prefs.getString('mochi_inviter_of_$buyerUserId');
    if (inviterId == null || inviterId.isEmpty) return;

    final bonus = (purchasedCoins * 0.10).round();
    if (bonus <= 0) return;

    final inviterCoinsKey = inviterId == (prefs.getString('saved_user_id') ?? '')
        ? 'saved_user_coins'
        : 'user_coins_$inviterId';
    final current = prefs.getInt(inviterCoinsKey) ?? 0;
    await prefs.setInt(inviterCoinsKey, current + bonus);

    final totalRechKey = 'mochi_invite_recharge_earned_$inviterId';
    await prefs.setInt(totalRechKey, (prefs.getInt(totalRechKey) ?? 0) + bonus);
  }

  static Future<void> rewardInviterOnGamePlay({
    required String playerUserId,
    required int gameCoinsPlayed,
  }) async {
    if (gameCoinsPlayed <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final inviterId = prefs.getString('mochi_inviter_of_$playerUserId');
    if (inviterId == null || inviterId.isEmpty) return;

    final bonus = (gameCoinsPlayed * 0.05).round();
    if (bonus <= 0) return;

    final inviterCoinsKey = inviterId == (prefs.getString('saved_user_id') ?? '')
        ? 'saved_user_coins'
        : 'user_coins_$inviterId';
    final current = prefs.getInt(inviterCoinsKey) ?? 0;
    await prefs.setInt(inviterCoinsKey, current + bonus);

    final todayGameKey = 'mochi_invite_today_game_$inviterId';
    await prefs.setInt(todayGameKey, (prefs.getInt(todayGameKey) ?? 0) + bonus);
  }
}

class InviteFriendsScreen extends StatefulWidget {
  const InviteFriendsScreen({super.key});

  @override
  State<InviteFriendsScreen> createState() => _InviteFriendsScreenState();
}

class _InviteFriendsScreenState extends State<InviteFriendsScreen> {
  final TextEditingController _codeCtrl = TextEditingController();

  String _myUserId = "";
  String _myUserName = "MIMI USER";
  String? _myDp;

  String? _boundInviterId;
  String? _boundInviterName;
  String? _boundInviterDp;

  int _incomeTab = 0;
  int _todayGameBonus = 0;
  int _totalRechargeBonus = 0;
  List<InvitedFriendMap> _invitedFriendsList = [];

  @override
  void initState() {
    super.initState();
    _loadInviteData();
  }

  Future<void> _loadInviteData() async {
    final prefs = await SharedPreferences.getInstance();
    final myId = prefs.getString('saved_user_id') ?? "";
    final myName = prefs.getString('saved_name') ?? "MIMI USER";
    final myDp = prefs.getString('saved_dp_path');

    final inviterId = prefs.getString('mochi_inviter_of_$myId');
    String? invName;
    String? invDp;

    if (inviterId != null && inviterId.isNotEmpty) {
      final rawDb = prefs.getString('mochi_registered_users_db');
      if (rawDb != null && rawDb.isNotEmpty) {
        final users = (jsonDecode(rawDb) as List)
            .map((e) => RegisteredUserModel.fromJson(e))
            .toList();
        final match = users.where((u) => u.userId == inviterId).toList();
        if (match.isNotEmpty) {
          invName = match.first.userName;
          invDp = match.first.avatarPath;
        }
      }
      invName ??= "User $inviterId";
    }

    final invitedRaw = prefs.getString('mochi_invited_friends_of_$myId');
    final List<InvitedFriendMap> invitedList =
        invitedRaw != null && invitedRaw.isNotEmpty
            ? List<InvitedFriendMap>.from(jsonDecode(invitedRaw))
            : <InvitedFriendMap>[];

    if (!mounted) return;
    setState(() {
      _myUserId = myId;
      _myUserName = myName;
      _myDp = myDp;
      _boundInviterId = inviterId;
      _boundInviterName = invName;
      _boundInviterDp = invDp;
      _todayGameBonus = prefs.getInt('mochi_invite_today_game_$myId') ?? 0;
      _totalRechargeBonus =
          prefs.getInt('mochi_invite_recharge_earned_$myId') ?? 0;
      _invitedFriendsList = invitedList;
    });
  }

  Future<void> _confirmInvitationCode() async {
    final enteredId = _codeCtrl.text.trim();
    if (enteredId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your friend's Invitation ID"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (enteredId == _myUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You cannot enter your own ID!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final rawDb = prefs.getString('mochi_registered_users_db');
    RegisteredUserModel? foundInviter;

    if (rawDb != null && rawDb.isNotEmpty) {
      final users = (jsonDecode(rawDb) as List)
          .map((e) => RegisteredUserModel.fromJson(e))
          .toList();
      final match = users.where((u) => u.userId == enteredId).toList();
      if (match.isNotEmpty) {
        foundInviter = match.first;
      }
    }

    if (foundInviter == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No user found with this Invitation ID"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await prefs.setString('mochi_inviter_of_$_myUserId', foundInviter.userId);

    final inviterListKey = 'mochi_invited_friends_of_${foundInviter.userId}';
    final existingRaw = prefs.getString(inviterListKey);
    final List<InvitedFriendMap> list =
        existingRaw != null && existingRaw.isNotEmpty
            ? List<InvitedFriendMap>.from(jsonDecode(existingRaw))
            : <InvitedFriendMap>[];
    list.removeWhere((e) => e['userId'] == _myUserId);
    list.insert(0, {
      'userId': _myUserId,
      'userName': _myUserName,
      'avatarPath': _myDp,
      'todayGame': 0,
      'yesterdayGame': 0,
      'invitedTime': DateTime.now().toString().substring(0, 16),
    });
    await prefs.setString(inviterListKey, jsonEncode(list));

    if (!mounted) return;
    setState(() {
      _boundInviterId = foundInviter!.userId;
      _boundInviterName = foundInviter.userName;
      _boundInviterDp = foundInviter.avatarPath;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Bound to ${foundInviter.userName} (ID: ${foundInviter.userId})!",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: MochiTheme.goldTop,
      ),
    );
  }

  Widget _buildAvatar(String? path, double size) {
    if (path == null || path.isEmpty) {
      return Icon(Icons.person_rounded, color: Colors.white70, size: size * 0.6);
    }
    if (kIsWeb) {
      return Image.network(path, width: size, height: size, fit: BoxFit.cover);
    }
    return Image.file(File(path), width: size, height: size, fit: BoxFit.cover);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        "Invitation to register",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF3A2916), Color(0xFF1E1710)],
                  ),
                  border: Border.all(
                    color: const Color(0xFFF3C64F).withOpacity(0.5),
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFFFFD56B),
                      size: 46,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Invite Friends to",
                      style: TextStyle(
                        color: Color(0xFFFFE7A3),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      "Earn Rewards",
                      style: TextStyle(
                        color: Color(0xFFFFD56B),
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF211A14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFD4A34A),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      "✦ MY INVITATION CODE ✦",
                      style: TextStyle(
                        color: Color(0xFFEBD1A0),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: _myUserId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Invitation ID copied!"),
                            backgroundColor: Color(0xFFF3C64F),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF14100C),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFD4A34A).withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _myUserId,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.copy_rounded,
                              color: Color(0xFFFFD56B),
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: _myUserId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "Share your ID $_myUserId with friends to earn 10% purchase & 5% daily game rewards!",
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: const Color(0xFFF3C64F),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFE59E), Color(0xFFD4A34A)],
                          ),
                        ),
                        child: const Text(
                          "INVITE FRIENDS",
                          style: TextStyle(
                            color: Color(0xFF3A2306),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_boundInviterId == null) ...[
                      const Text(
                        "WHO INVITED ME",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _codeCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                hintText: "ENTER INVITATION CODE",
                                hintStyle: TextStyle(
                                  color: Colors.black.withOpacity(0.45),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF5EFE6),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE5C48B),
                              foregroundColor: const Color(0xFF3A2306),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            onPressed: _confirmInvitationCode,
                            child: const Text(
                              "CONFIRM",
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      const Text(
                        "MY INVITER",
                        style: TextStyle(
                          color: Color(0xFFF3C64F),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16110D),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFF3C64F).withOpacity(0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipOval(
                              child: Container(
                                width: 48,
                                height: 48,
                                color: const Color(0xFF2D231B),
                                child: _buildAvatar(_boundInviterDp, 48),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _boundInviterName ?? "Inviter",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    "ID: $_boundInviterId",
                                    style: const TextStyle(
                                      color: Color(0xFFF3C64F),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF211A14),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFD4A34A)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _incomeTab = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _incomeTab == 0
                                ? const Color(0xFFE5C48B)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "GAME INCOME",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _incomeTab == 0
                                  ? const Color(0xFF3A2306)
                                  : Colors.white70,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _incomeTab = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _incomeTab == 1
                                ? const Color(0xFFE5C48B)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "RECHARGE INCOME",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _incomeTab == 1
                                  ? const Color(0xFF3A2306)
                                  : Colors.white70,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF211A14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD4A34A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _incomeTab == 0
                          ? "INVITED FRIENDS DAILY GAME COMMISSION (5%): $_todayGameBonus Coins"
                          : "INVITED FRIENDS PURCHASE COMMISSION (10%): $_totalRechargeBonus Coins",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _incomeTab == 0
                          ? "• Earn 5% Gold Coins automatically from your invited friends' daily game play."
                          : "• Earn 10% Gold Coins automatically whenever your invited friends purchase coins.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF211A14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD4A34A)),
                ),
                child: Column(
                  children: [
                    const Text(
                      "✦ INVITED FRIENDS ✦",
                      style: TextStyle(
                        color: Color(0xFFEBD1A0),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_invitedFriendsList.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          "NO MORE DATA~",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 13.5,
                          ),
                        ),
                      )
                    else
                      ..._invitedFriendsList.map((f) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: ClipOval(
                            child: Container(
                              width: 42,
                              height: 42,
                              color: const Color(0xFF2D231B),
                              child: _buildAvatar(f['avatarPath'], 42),
                            ),
                          ),
                          title: Text(
                            f['userName'] ?? 'Friend',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            "ID: ${f['userId']} • ${f['invitedTime'] ?? ''}",
                            style: const TextStyle(
                              color: Color(0xFFF3C64F),
                              fontSize: 12,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}