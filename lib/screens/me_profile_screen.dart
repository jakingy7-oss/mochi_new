import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'level_screen.dart';
import 'vip_screen.dart';
import 'svip_screen.dart';
import 'family_screens.dart';
import 'invite_friends_screen.dart';
import 'settings_screen.dart';
import 'host_center_screen.dart';
import 'message_screen.dart';
import 'wallet_screen.dart';
import 'store_screen.dart';
import 'mochi_profile_bag_store.dart';
import 'voice_room_screen.dart' show openClickedUserProfilePage;

class ProfileUserSummary {
  final String userId;
  final String userName;
  final String? avatarPath;

  ProfileUserSummary({
    required this.userId,
    required this.userName,
    this.avatarPath,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarPath': avatarPath,
      };

  factory ProfileUserSummary.fromJson(Map<String, dynamic> json) =>
      ProfileUserSummary(
        userId: json['userId'] ?? '',
        userName: json['userName'] ?? 'User',
        avatarPath: json['avatarPath'],
      );
}

class UserProfileScreen extends StatelessWidget {
  final String userId;

  const UserProfileScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return MeProfileScreen(viewingUserId: userId);
  }
}

class MeProfileScreen extends StatefulWidget {
  final String? viewingUserId;

  const MeProfileScreen({super.key, this.viewingUserId});

  static Future<void> recordProfileVisit({
    required String targetOwnerId,
    required ProfileUserSummary visitor,
  }) async {
    if (targetOwnerId == visitor.userId) return;

    final prefs = await SharedPreferences.getInstance();
    final key = 'mochi_visitors_$targetOwnerId';
    final raw = prefs.getString(key);
    final List<ProfileUserSummary> list = raw != null && raw.isNotEmpty
        ? (jsonDecode(raw) as List)
            .map((e) => ProfileUserSummary.fromJson(e))
            .toList()
        : [];

    list.removeWhere((v) => v.userId == visitor.userId);
    list.insert(0, visitor);

    await prefs.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  @override
  State<MeProfileScreen> createState() => _MeProfileScreenState();
}

class _MeProfileScreenState extends State<MeProfileScreen> {
  String _loggedInUserId = "";
  String _loggedInUserName = "MIMI USER";
  String? _loggedInUserDp;

  String _profileOwnerId = "";
  String _profileOwnerName = "MIMI USER";
  String? _profileOwnerDp;
  String _gender = "Male";

  int _activeVipTier = 0;
  int _activeSvipTier = 0;

  List<ProfileUserSummary> _followingList = [];
  List<ProfileUserSummary> _visitorsList = [];
  List<ProfileUserSummary> _followersList = [];
  List<MochiProfileBagItem> _bagItems = [];

  bool get _isOwner =>
      widget.viewingUserId == null || widget.viewingUserId == _loggedInUserId;

  bool get _isFollowingThisOwner =>
      _followersList.any((f) => f.userId == _loggedInUserId);

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  String _generateNumericId() {
    final rng = Random();
    final numId = 100000 + rng.nextInt(900000);
    return numId.toString();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();

    String myId = prefs.getString('saved_user_id') ?? "";
    if (myId.isEmpty || int.tryParse(myId) == null || myId.length < 6) {
      myId = _generateNumericId();
      await prefs.setString('saved_user_id', myId);
    }

    final myName = prefs.getString('saved_name') ?? "MIMI USER";
    final myDp = prefs.getString('saved_dp_path');
    final myGender = prefs.getString('saved_gender') ?? "Male";
    final vipTier = prefs.getInt('mochi_active_vip_tier') ?? 0;
    final svipTier = prefs.getInt('mochi_active_svip_tier') ?? 0;

    await MessageScreen.registerUserInDatabase(
      userId: myId,
      userName: myName,
      avatarPath: myDp,
    );

    final targetId = widget.viewingUserId ?? myId;

    if (targetId != myId) {
      await MeProfileScreen.recordProfileVisit(
        targetOwnerId: targetId,
        visitor: ProfileUserSummary(
          userId: myId,
          userName: myName,
          avatarPath: myDp,
        ),
      );
    }

    String targetName = myName;
    String? targetDp = myDp;
    if (targetId != myId) {
      final rawDb = prefs.getString('mochi_registered_users_db');
      if (rawDb != null && rawDb.isNotEmpty) {
        final users = (jsonDecode(rawDb) as List)
            .map((e) => RegisteredUserModel.fromJson(e))
            .toList();
        final found = users.where((u) => u.userId == targetId).toList();
        if (found.isNotEmpty) {
          targetName = found.first.userName;
          targetDp = found.first.avatarPath;
        }
      }
    }

    final followingRaw = prefs.getString('mochi_following_$targetId');
    final visitorsRaw = prefs.getString('mochi_visitors_$targetId');
    final followersRaw = prefs.getString('mochi_followers_$targetId');
    final bagItems =
        await MochiProfileBagStore.instance.getItemsForUserId(targetId);

    if (!mounted) return;
    setState(() {
      _loggedInUserId = myId;
      _loggedInUserName = myName;
      _loggedInUserDp = myDp;

      _profileOwnerId = targetId;
      _profileOwnerName = targetName;
      _profileOwnerDp = targetDp;
      _gender = myGender;
      _activeVipTier = vipTier;
      _activeSvipTier = svipTier;

      _followingList = followingRaw != null && followingRaw.isNotEmpty
          ? (jsonDecode(followingRaw) as List)
              .map((e) => ProfileUserSummary.fromJson(e))
              .toList()
          : [];
      _visitorsList = visitorsRaw != null && visitorsRaw.isNotEmpty
          ? (jsonDecode(visitorsRaw) as List)
              .map((e) => ProfileUserSummary.fromJson(e))
              .toList()
          : [];
      _followersList = followersRaw != null && followersRaw.isNotEmpty
          ? (jsonDecode(followersRaw) as List)
              .map((e) => ProfileUserSummary.fromJson(e))
              .toList()
          : [];
      _bagItems = bagItems;
    });
  }

  Future<void> _toggleFollowProfileOwner() async {
    if (_isOwner) return;

    final prefs = await SharedPreferences.getInstance();
    final ownerFollowersKey = 'mochi_followers_$_profileOwnerId';
    final myFollowingKey = 'mochi_following_$_loggedInUserId';

    final myFollowingRaw = prefs.getString(myFollowingKey);
    final List<ProfileUserSummary> myFollowing =
        myFollowingRaw != null && myFollowingRaw.isNotEmpty
            ? (jsonDecode(myFollowingRaw) as List)
                .map((e) => ProfileUserSummary.fromJson(e))
                .toList()
            : [];

    setState(() {
      if (_isFollowingThisOwner) {
        _followersList.removeWhere((f) => f.userId == _loggedInUserId);
        myFollowing.removeWhere((f) => f.userId == _profileOwnerId);
      } else {
        _followersList.insert(
          0,
          ProfileUserSummary(
            userId: _loggedInUserId,
            userName: _loggedInUserName,
            avatarPath: _loggedInUserDp,
          ),
        );
        myFollowing.insert(
          0,
          ProfileUserSummary(
            userId: _profileOwnerId,
            userName: _profileOwnerName,
            avatarPath: _profileOwnerDp,
          ),
        );
      }
    });

    await prefs.setString(
      ownerFollowersKey,
      jsonEncode(_followersList.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      myFollowingKey,
      jsonEncode(myFollowing.map((e) => e.toJson()).toList()),
    );
  }

  Widget _buildSafeAvatarImage(String? path, {double iconSize = 42}) {
    if (path == null || path.isEmpty) {
      return Icon(Icons.person_rounded, color: Colors.white70, size: iconSize);
    }
    if (kIsWeb) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.person_rounded,
          color: Colors.white70,
          size: iconSize,
        ),
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Icon(
        Icons.person_rounded,
        color: Colors.white70,
        size: iconSize,
      ),
    );
  }

  void _openEditProfileDialog() {
    if (!_isOwner) return;
    final TextEditingController nameCtrl =
        TextEditingController(text: _profileOwnerName);
    String? tempDp = _profileOwnerDp;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF18181D),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFFFD56B), width: 1.5),
              ),
              title: const Text(
                "Edit Profile",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFFFD56B),
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final file = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (file != null) {
                        setDialogState(() => tempDp = file.path);
                      }
                    },
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFFD56B),
                          width: 2,
                        ),
                        color: const Color(0xFF232329),
                      ),
                      child: ClipOval(
                        child: tempDp == null
                            ? const Icon(
                                Icons.camera_alt_rounded,
                                color: Color(0xFFFFD56B),
                                size: 28,
                              )
                            : _buildSafeAvatarImage(tempDp, iconSize: 34),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Enter your name",
                      hintStyle:
                          TextStyle(color: Colors.white.withValues(alpha: 0.45)),
                      filled: true,
                      fillColor: const Color(0xFF232329),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD56B),
                  ),
                  onPressed: () async {
                    final newName = nameCtrl.text.trim();
                    if (newName.isEmpty) return;

                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('saved_name', newName);
                    if (tempDp != null) {
                      await prefs.setString('saved_dp_path', tempDp!);
                    }

                    await MessageScreen.registerUserInDatabase(
                      userId: _profileOwnerId,
                      userName: newName,
                      avatarPath: tempDp,
                    );

                    setState(() {
                      _profileOwnerName = newName;
                      _profileOwnerDp = tempDp;
                      _loggedInUserName = newName;
                      _loggedInUserDp = tempDp;
                    });
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text(
                    "Save",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openOwnerOnlySocialList({
    required String title,
    required List<ProfileUserSummary> users,
  }) {
    if (!_isOwner) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _OwnerSocialListPage(
          title: title,
          users: users,
        ),
      ),
    );
  }

  Future<void> _openFamilyFromProfile() async {
    final userFam = await FamilyService.getUserFamily(_profileOwnerId);
    if (!mounted) return;
    if (userFam != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MyFamilyDashboardScreen(familyId: userFam.familyId),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const FamilyLobbyScreen(showCreateButton: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E0E11),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 186,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      height: 152,
                      width: double.infinity,
                      child: Image.asset(
                        'assets/images/profile_banner.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF2B3A55),
                                Color(0xFF1F2438),
                                Color(0xFF0E0E11),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 90,
                      left: 0,
                      right: 0,
                      height: 64,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF0E0E11).withValues(alpha: 0.95),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!_isOwner)
                      Positioned(
                        top: 32,
                        left: 8,
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    Positioned(
                      bottom: 4,
                      left: 16,
                      child: GestureDetector(
                        onTap: () => openClickedUserProfilePage(
                          context,
                          userId: _profileOwnerId,
                          name: _profileOwnerName,
                          avatarPath: _profileOwnerDp ?? '',
                        ),
                        child: Container(
                          width: 78,
                          height: 78,
                          padding: const EdgeInsets.all(3.2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFF88DC),
                                Color(0xFFFFD56B),
                                Color(0xFFFF69B4),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF69B4)
                                    .withValues(alpha: 0.55),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Container(
                              color: const Color(0xFF1C1C22),
                              child: _buildSafeAvatarImage(
                                _profileOwnerDp,
                                iconSize: 42,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 112,
                      right: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCounter(
                            label: "Following",
                            count: _followingList.length,
                            onTap: () => _openOwnerOnlySocialList(
                              title: "Following",
                              users: _followingList,
                            ),
                          ),
                          _buildStatCounter(
                            label: "Visitors",
                            count: _visitorsList.length,
                            onTap: () => _openOwnerOnlySocialList(
                              title: "Visitors",
                              users: _visitorsList,
                            ),
                          ),
                          _buildStatCounter(
                            label: "Followers",
                            count: _followersList.length,
                            onTap: () => _openOwnerOnlySocialList(
                              title: "Followers",
                              users: _followersList,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: () => openClickedUserProfilePage(
                          context,
                          userId: _profileOwnerId,
                          name: _profileOwnerName,
                          avatarPath: _profileOwnerDp ?? '',
                        ),
                        child: Text(
                          _profileOwnerName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _gender == "Female"
                            ? const Color(0xFFFF5CA8)
                            : const Color(0xFF00B4FF),
                      ),
                      child: Icon(
                        _gender == "Female"
                            ? Icons.female_rounded
                            : Icons.male_rounded,
                        color: Colors.black,
                        size: 14,
                      ),
                    ),
                    if (_isOwner) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _openEditProfileDialog,
                        child: const Icon(
                          Icons.edit_square,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                    ] else ...[
                      const Spacer(),
                      GestureDetector(
                        onTap: _toggleFollowProfileOwner,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: _isFollowingThisOwner
                                ? Colors.white.withValues(alpha: 0.14)
                                : const Color(0xFFFFD56B),
                          ),
                          child: Text(
                            _isFollowingThisOwner ? "Following" : "Follow",
                            style: TextStyle(
                              color: _isFollowingThisOwner
                                  ? Colors.white
                                  : Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7A6A4E),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        "ID",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _profileOwnerId,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (_bagItems.isNotEmpty) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _bagItems.map((item) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF24232A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                const Color(0xFFFFD56B).withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${item.label}: ',
                              style: const TextStyle(
                                color: Color(0xFFFFD56B),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              item.value,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  height: 152,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 11,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LevelScreen(),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF0A437A),
                                  Color(0xFF071B3D),
                                ],
                              ),
                              border: Border.all(
                                color: const Color(0xFF2898FF)
                                    .withValues(alpha: 0.75),
                                width: 1.3,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    'assets/images/level_card_bg.png',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Center(
                                      child: Icon(
                                        Icons.diamond_rounded,
                                        size: 56,
                                        color: const Color(0xFF38B6FF)
                                            .withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              "Level",
                                              style: TextStyle(
                                                color: Color(0xFF56C8FF),
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              color: Colors.white70,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.55),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: const Color(0xFF38B6FF)
                                                  .withValues(alpha: 0.65),
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              SizedBox(width: 8),
                                              Text(
                                                "Level",
                                                style: TextStyle(
                                                  color: Color(0xFF7AD4FF),
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                color: Color(0xFF7AD4FF),
                                                size: 15,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 16,
                        child: Column(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const VipScreen(),
                                    ),
                                  );
                                  _loadProfileData();
                                },
                                child: _buildTierBannerCard(
                                  title: _activeVipTier > 0
                                      ? "VIP $_activeVipTier"
                                      : "VIP",
                                  subtitle: _activeVipTier > 0
                                      ? "Active (VIP $_activeVipTier) >"
                                      : "VIP Center >",
                                  imagePath: 'assets/images/vip_card_bg.png',
                                  gradientColors: const [
                                    Color(0xFF382708),
                                    Color(0xFF69480C),
                                  ],
                                  borderColor: const Color(0xFFFFD56B),
                                  titleColor: const Color(0xFFFFD56B),
                                  pillBgColor: const Color(0xFF4A3308),
                                  fallbackIcon: Icons.workspace_premium_rounded,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SvipScreen(),
                                    ),
                                  );
                                  _loadProfileData();
                                },
                                child: _buildTierBannerCard(
                                  title: _activeSvipTier > 0
                                      ? "SVIP $_activeSvipTier"
                                      : "SVIP",
                                  subtitle: _activeSvipTier > 0
                                      ? "Active (SVIP $_activeSvipTier) >"
                                      : "SVIP Center >",
                                  imagePath: 'assets/images/svip_card_bg.png',
                                  gradientColors: const [
                                    Color(0xFF280D4F),
                                    Color(0xFF531A9E),
                                  ],
                                  borderColor: const Color(0xFFB366FF),
                                  titleColor: const Color(0xFFD69EFF),
                                  pillBgColor: const Color(0xFF3B1373),
                                  fallbackIcon: Icons.military_tech_rounded,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18181D),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildCreamGoldEconomyItem(
                        icon: Icons.account_balance_wallet_rounded,
                        label: "Wallet",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WalletScreen(),
                            ),
                          );
                        },
                      ),
                      _buildCreamGoldEconomyItem(
                        icon: Icons.storefront_rounded,
                        label: "Store",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoreScreen(),
                            ),
                          );
                        },
                      ),
                      _buildCreamGoldEconomyItem(
                        icon: Icons.shopping_bag_rounded,
                        label: "Bag",
                      ),
                      _buildCreamGoldEconomyItem(
                        icon: Icons.workspace_premium_rounded,
                        label: "Reward",
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18181D),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 12),
                        child: Text(
                          "My Tool",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.home_outlined,
                              label: "Family",
                              onTap: _openFamilyFromProfile,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.favorite_border_rounded,
                              label: "CP",
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.people_alt_rounded,
                              label: "Brother and\nSister",
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.card_giftcard_rounded,
                              label: "Invite\nFriends",
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const InviteFriendsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.mic_rounded,
                              label: "Host",
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const HostCenterScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.headset_mic_rounded,
                              label: "Support",
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildGoldDarkToolTile(
                              icon: Icons.settings_rounded,
                              label: "Settings",
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SettingsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(child: SizedBox()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCounter({
    required String label,
    required int count,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            "$count",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTierBannerCard({
    required String title,
    required String subtitle,
    required String imagePath,
    required List<Color> gradientColors,
    required Color borderColor,
    required Color titleColor,
    required Color pillBgColor,
    required IconData fallbackIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: gradientColors,
        ),
        border: Border.all(
            color: borderColor.withValues(alpha: 0.8), width: 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    fallbackIcon,
                    size: 42,
                    color: titleColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: pillBgColor.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: titleColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreamGoldEconomyItem({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFF8E7),
                  Color(0xFFE7CFA0),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: const Color(0xFF7D5A24),
              size: 25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoldDarkToolTile({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () {},
      child: Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF222228),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFE7A3),
                  Color(0xFFC89B4B),
                ],
              ).createShader(bounds),
              child: Icon(
                icon,
                color: Colors.white,
                size: 27,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerSocialListPage extends StatelessWidget {
  final String title;
  final List<ProfileUserSummary> users;

  const _OwnerSocialListPage({
    required this.title,
    required this.users,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E0E11),
      appBar: AppBar(
        backgroundColor: const Color(0xFF18181D),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "$title (${users.length})",
          style: const TextStyle(
            color: Color(0xFFFFD56B),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: users.isEmpty
          ? Center(
              child: Text(
                "No $title yet",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 15,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final item = users[idx];
                return GestureDetector(
                  onTap: () => openClickedUserProfilePage(
                    context,
                    userId: item.userId,
                    name: item.userName,
                    avatarPath: item.avatarPath ?? '',
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181D),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFFFD56B),
                              width: 1.4,
                            ),
                            color: const Color(0xFF232329),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: item.avatarPath == null
                                ? const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white70,
                                  )
                                : (kIsWeb
                                    ? Image.network(
                                        item.avatarPath!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.person_rounded,
                                          color: Colors.white70,
                                        ),
                                      )
                                    : Image.file(
                                        File(item.avatarPath!),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.person_rounded,
                                          color: Colors.white70,
                                        ),
                                      )),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                ),
                              ),
                              Text(
                                "ID: ${item.userId}",
                                style: const TextStyle(
                                  color: Color(0xFFFFD56B),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}