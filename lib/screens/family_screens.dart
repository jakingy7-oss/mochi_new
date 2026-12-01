import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import 'message_screen.dart';

typedef RankingEntry = Map<String, dynamic>;

class FamilyMemberModel {
  final String userId;
  final String userName;
  final String? avatarPath;
  final int dailyGifting;
  final int weeklyGifting;

  FamilyMemberModel({
    required this.userId,
    required this.userName,
    this.avatarPath,
    this.dailyGifting = 0,
    this.weeklyGifting = 0,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarPath': avatarPath,
        'dailyGifting': dailyGifting,
        'weeklyGifting': weeklyGifting,
      };

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) =>
      FamilyMemberModel(
        userId: json['userId'] ?? '',
        userName: json['userName'] ?? 'User',
        avatarPath: json['avatarPath'],
        dailyGifting: json['dailyGifting'] ?? 0,
        weeklyGifting: json['weeklyGifting'] ?? 0,
      );
}

class FamilyModel {
  final String familyId;
  String name;
  String? imagePath;
  String description;
  final String ownerId;
  final String ownerName;
  int level;
  int totalGifting;
  List<FamilyMemberModel> members;
  List<FamilyMemberModel> joinRequests;

  FamilyModel({
    required this.familyId,
    required this.name,
    this.imagePath,
    this.description = "",
    required this.ownerId,
    required this.ownerName,
    this.level = 1,
    this.totalGifting = 0,
    required this.members,
    this.joinRequests = const [],
  });

  Map<String, dynamic> toJson() => {
        'familyId': familyId,
        'name': name,
        'imagePath': imagePath,
        'description': description,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'level': level,
        'totalGifting': totalGifting,
        'members': members.map((e) => e.toJson()).toList(),
        'joinRequests': joinRequests.map((e) => e.toJson()).toList(),
      };

  factory FamilyModel.fromJson(Map<String, dynamic> json) => FamilyModel(
        familyId: json['familyId'] ?? '',
        name: json['name'] ?? 'Family',
        imagePath: json['imagePath'],
        description: json['description'] ?? '',
        ownerId: json['ownerId'] ?? '',
        ownerName: json['ownerName'] ?? 'Owner',
        level: json['level'] ?? 1,
        totalGifting: json['totalGifting'] ?? 0,
        members: json['members'] != null
            ? (json['members'] as List)
                .map((e) => FamilyMemberModel.fromJson(e))
                .toList()
            : [],
        joinRequests: json['joinRequests'] != null
            ? (json['joinRequests'] as List)
                .map((e) => FamilyMemberModel.fromJson(e))
                .toList()
            : [],
      );
}

class FamilyService {
  static const String _familiesDbKey = 'mochi_families_db';
  static const int createFamilyCost = 2000000;

  static Future<List<FamilyModel>> getAllFamilies() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_familiesDbKey);
    if (raw == null || raw.isEmpty) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => FamilyModel.fromJson(e))
        .toList();
    list.sort((a, b) => b.totalGifting.compareTo(a.totalGifting));
    return list;
  }

  static Future<void> saveAllFamilies(List<FamilyModel> families) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _familiesDbKey,
      jsonEncode(families.map((e) => e.toJson()).toList()),
    );
  }

  static Future<FamilyModel?> getUserFamily(String userId) async {
    final all = await getAllFamilies();
    for (final f in all) {
      if (f.ownerId == userId || f.members.any((m) => m.userId == userId)) {
        return f;
      }
    }
    return null;
  }
}

Widget buildPodiumRankingSection({
  required List<RankingEntry> entries,
  required String emptyMessage,
  Widget? bottomBar,
  void Function(RankingEntry item)? onTapItem,
}) {
  if (entries.isEmpty) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  color: const Color(0xFFF3C64F).withOpacity(0.45),
                  size: 58,
                ),
                const SizedBox(height: 10),
                Text(
                  emptyMessage,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (bottomBar != null) bottomBar,
      ],
    );
  }

  final top1 = entries.isNotEmpty ? entries[0] : null;
  final top2 = entries.length > 1 ? entries[1] : null;
  final top3 = entries.length > 2 ? entries[2] : null;
  final List<RankingEntry> rest =
      entries.length > 3 ? entries.sublist(3) : <RankingEntry>[];

  Widget avatarWidget(String? path, double size) {
    if (path == null || path.isEmpty) {
      return Icon(Icons.person_rounded, color: Colors.white70, size: size * 0.55);
    }
    if (kIsWeb) {
      return Image.network(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.person_rounded, color: Colors.white70, size: size * 0.55),
      );
    }
    return Image.file(
      File(path),
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.person_rounded, color: Colors.white70, size: size * 0.55),
    );
  }

  String formatScore(int val) {
    if (val >= 1000000) return "${(val / 1000000).toStringAsFixed(2)}M";
    if (val >= 1000) return "${(val / 1000).toStringAsFixed(1)}K";
    return "$val";
  }

  Widget pedestalCard(
    RankingEntry item, {
    required String rankLabel,
    required Color frameColor,
    required double cardWidth,
    required double avatarSize,
    required bool isCenter,
  }) {
    return GestureDetector(
      onTap: onTapItem != null ? () => onTapItem(item) : null,
      child: Container(
        width: cardWidth,
        margin: EdgeInsets.only(top: isCenter ? 0 : 24),
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              frameColor.withOpacity(0.32),
              const Color(0xFF1D1712),
            ],
          ),
          border: Border.all(color: frameColor, width: isCenter ? 2 : 1.4),
          boxShadow: [
            BoxShadow(
              color: frameColor.withOpacity(0.28),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: frameColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                rankLabel,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: avatarSize,
              height: avatarSize,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: frameColor, width: 2),
                color: const Color(0xFF28211B),
              ),
              child: ClipOval(
                child: avatarWidget(item['avatarPath'], avatarSize),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item['name'] ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: frameColor,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatScore(item['score'] ?? 0),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  return Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (top2 != null)
                    pedestalCard(
                      top2,
                      rankLabel: "TOP2",
                      frameColor: const Color(0xFF8CC8FF),
                      cardWidth: 102,
                      avatarSize: 54,
                      isCenter: false,
                    )
                  else
                    const SizedBox(width: 102),
                  if (top1 != null)
                    pedestalCard(
                      top1,
                      rankLabel: "TOP1",
                      frameColor: const Color(0xFFFFD56B),
                      cardWidth: 116,
                      avatarSize: 66,
                      isCenter: true,
                    ),
                  if (top3 != null)
                    pedestalCard(
                      top3,
                      rankLabel: "TOP3",
                      frameColor: const Color(0xFFFF9B7A),
                      cardWidth: 102,
                      avatarSize: 54,
                      isCenter: false,
                    )
                  else
                    const SizedBox(width: 102),
                ],
              ),
              const SizedBox(height: 16),
              ...List.generate(rest.length, (i) {
                final item = rest[i];
                final rank = i + 4;
                return GestureDetector(
                  onTap: onTapItem != null ? () => onTapItem(item) : null,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF241D17),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFA68657).withOpacity(0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3A2E23),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            "$rank",
                            style: const TextStyle(
                              color: Color(0xFFF3C64F),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ClipOval(
                          child: Container(
                            width: 42,
                            height: 42,
                            color: const Color(0xFF332920),
                            child: avatarWidget(item['avatarPath'], 42),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item['name'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatScore(item['score'] ?? 0),
                          style: const TextStyle(
                            color: Color(0xFFF3C64F),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      if (bottomBar != null) bottomBar,
    ],
  );
}

class FamilyLobbyScreen extends StatefulWidget {
  final bool showCreateButton;

  const FamilyLobbyScreen({super.key, this.showCreateButton = true});

  @override
  State<FamilyLobbyScreen> createState() => _FamilyLobbyScreenState();
}

class _FamilyLobbyScreenState extends State<FamilyLobbyScreen> {
  List<FamilyModel> _families = [];
  String _myUserId = "";
  String _myUserName = "MIMI USER";
  String? _myDp;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final fams = await FamilyService.getAllFamilies();
    if (!mounted) return;
    setState(() {
      _families = fams;
      _myUserId = prefs.getString('saved_user_id') ?? "";
      _myUserName = prefs.getString('saved_name') ?? "MIMI USER";
      _myDp = prefs.getString('saved_dp_path');
    });
  }

  Future<void> _handleCreateFamilyTap() async {
    final existing = await FamilyService.getUserFamily(_myUserId);
    if (existing != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You already belong to a family! One user can only create 1 family."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!mounted) return;
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateFamilyScreen()),
    );
    if (created == true) {
      _loadData();
    }
  }

  Future<void> _sendJoinRequest(FamilyModel family) async {
    final alreadyMember =
        family.members.any((m) => m.userId == _myUserId) ||
            family.ownerId == _myUserId;
    if (alreadyMember) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MyFamilyDashboardScreen(familyId: family.familyId),
        ),
      );
      return;
    }

    final existingFam = await FamilyService.getUserFamily(_myUserId);
    if (existingFam != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You are already in a family!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final all = await FamilyService.getAllFamilies();
    final idx = all.indexWhere((f) => f.familyId == family.familyId);
    if (idx != -1) {
      final alreadyReq =
          all[idx].joinRequests.any((r) => r.userId == _myUserId);
      if (!alreadyReq) {
        all[idx].joinRequests = [
          ...all[idx].joinRequests,
          FamilyMemberModel(
            userId: _myUserId,
            userName: _myUserName,
            avatarPath: _myDp,
          ),
        ];
        await FamilyService.saveAllFamilies(all);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Join request sent to ${family.name}!",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: MochiTheme.goldTop,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<RankingEntry> entries = _families
        .map((f) => <String, dynamic>{
              'family': f,
              'name': f.name,
              'avatarPath': f.imagePath,
              'score': f.totalGifting,
            })
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 6),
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
                      "Family",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: buildPodiumRankingSection(
                entries: entries,
                emptyMessage: "No families created yet",
                onTapItem: (item) => _sendJoinRequest(item['family']),
                bottomBar: widget.showCreateButton
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEBD1A0),
                              foregroundColor: const Color(0xFF3E2608),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            onPressed: _handleCreateFamilyTap,
                            child: const Text(
                              "Create family",
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateFamilyScreen extends StatefulWidget {
  const CreateFamilyScreen({super.key});

  @override
  State<CreateFamilyScreen> createState() => _CreateFamilyScreenState();
}

class _CreateFamilyScreenState extends State<CreateFamilyScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  String? _squareImagePath;
  bool _isCreating = false;

  Future<void> _pickSquareImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _squareImagePath = picked.path);
    }
  }

  Future<void> _submitCreateFamily() async {
    final famName = _nameCtrl.text.trim();
    if (famName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a Family Name"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('saved_user_id') ?? "";
    final userName = prefs.getString('saved_name') ?? "MIMI USER";
    final userDp = prefs.getString('saved_dp_path');
    final currentCoins = prefs.getInt('saved_user_coins') ?? 0;

    final existing = await FamilyService.getUserFamily(userId);
    if (existing != null) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("One user can only create 1 family!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (currentCoins < FamilyService.createFamilyCost) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Insufficient Gold Coins (2,000,000 required, you have $currentCoins)",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await prefs.setInt(
      'saved_user_coins',
      currentCoins - FamilyService.createFamilyCost,
    );

    final history = prefs.getStringList('mochi_coin_history') ?? [];
    history.insert(
      0,
      "Created Family '$famName' for 2,000,000 Gold Coins",
    );
    await prefs.setStringList('mochi_coin_history', history);

    final rng = Random();
    final newFamily = FamilyModel(
      familyId: (100000 + rng.nextInt(900000)).toString(),
      name: famName,
      imagePath: _squareImagePath,
      description: _descCtrl.text.trim(),
      ownerId: userId,
      ownerName: userName,
      level: 1,
      totalGifting: 0,
      members: [
        FamilyMemberModel(
          userId: userId,
          userName: userName,
          avatarPath: userDp,
        ),
      ],
      joinRequests: [],
    );

    final all = await FamilyService.getAllFamilies();
    all.add(newFamily);
    await FamilyService.saveAllFamilies(all);

    if (!mounted) return;
    setState(() => _isCreating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Family '$famName' created successfully!",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: MochiTheme.goldTop,
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Create Family",
          style: TextStyle(
            color: Color(0xFFF3C64F),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickSquareImage,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: const Color(0xFF241D17),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFF3C64F),
                    width: 1.8,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _squareImagePath == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_rounded,
                              color: Color(0xFFF3C64F),
                              size: 38,
                            ),
                            SizedBox(height: 6),
                            Text(
                              "Family Logo",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        )
                      : (kIsWeb
                          ? Image.network(_squareImagePath!, fit: BoxFit.cover)
                          : Image.file(
                              File(_squareImagePath!),
                              fit: BoxFit.cover,
                            )),
                ),
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "Family Name *",
                labelStyle: const TextStyle(color: Color(0xFFF3C64F)),
                hintText: "Enter your family name",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                filled: true,
                fillColor: const Color(0xFF241D17),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "Description (Optional)",
                labelStyle: const TextStyle(color: Color(0xFFF3C64F)),
                hintText: "Write family announcement or leave empty...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                filled: true,
                fillColor: const Color(0xFF241D17),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF28211B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF3C64F).withOpacity(0.4),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.monetization_on_rounded, color: Color(0xFFF3C64F)),
                  SizedBox(width: 8),
                  Text(
                    "Creation Fee: 2,000,000 Gold Coins",
                    style: TextStyle(
                      color: Color(0xFFF3C64F),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD60A),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                onPressed: _isCreating ? null : _submitCreateFamily,
                child: _isCreating
                    ? const CircularProgressIndicator(color: Colors.black)
                    : const Text(
                        "Create",
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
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

class MyFamilyDashboardScreen extends StatefulWidget {
  final String familyId;

  const MyFamilyDashboardScreen({super.key, required this.familyId});

  @override
  State<MyFamilyDashboardScreen> createState() =>
      _MyFamilyDashboardScreenState();
}

class _MyFamilyDashboardScreenState extends State<MyFamilyDashboardScreen> {
  FamilyModel? _family;
  String _myUserId = "";

  @override
  void initState() {
    super.initState();
    _loadFamily();
  }

  Future<void> _loadFamily() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('saved_user_id') ?? "";
    final all = await FamilyService.getAllFamilies();
    final found = all.where((f) => f.familyId == widget.familyId).toList();

    if (!mounted) return;
    setState(() {
      _myUserId = uid;
      _family = found.isNotEmpty ? found.first : null;
    });
  }

  bool get _isOwner => _family != null && _family!.ownerId == _myUserId;

  void _openFamilySettingsDialog() {
    if (_family == null || !_isOwner) return;
    final nameCtrl = TextEditingController(text: _family!.name);
    final descCtrl = TextEditingController(text: _family!.description);
    String? tempImg = _family!.imagePath;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF1F1812),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFF3C64F), width: 1.4),
          ),
          title: const Text(
            "Family Settings",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFF3C64F),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final f =
                        await picker.pickImage(source: ImageSource.gallery);
                    if (f != null) {
                      setDlgState(() => tempImg = f.path);
                    }
                  },
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFF3C64F),
                        width: 1.5,
                      ),
                      color: const Color(0xFF2B221A),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: tempImg == null
                          ? const Icon(
                              Icons.camera_alt_rounded,
                              color: Color(0xFFF3C64F),
                            )
                          : (kIsWeb
                              ? Image.network(tempImg!, fit: BoxFit.cover)
                              : Image.file(File(tempImg!), fit: BoxFit.cover)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Family Name",
                    labelStyle: TextStyle(color: Color(0xFFF3C64F)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Announcement / Description",
                    labelStyle: TextStyle(color: Color(0xFFF3C64F)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                "Cancel",
                style: TextStyle(color: Colors.white60),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF3C64F),
              ),
              onPressed: () async {
                final newName = nameCtrl.text.trim();
                if (newName.isEmpty) return;

                final all = await FamilyService.getAllFamilies();
                final idx =
                    all.indexWhere((f) => f.familyId == _family!.familyId);
                if (idx != -1) {
                  all[idx].name = newName;
                  all[idx].description = descCtrl.text.trim();
                  all[idx].imagePath = tempImg;
                  await FamilyService.saveAllFamilies(all);
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _loadFamily();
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
        ),
      ),
    );
  }

  void _openJoinRequestsDialog() {
    if (_family == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1F1812),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF3C64F), width: 1.4),
        ),
        title: Text(
          "Join Requests (${_family!.joinRequests.length})",
          style: const TextStyle(
            color: Color(0xFFF3C64F),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: _family!.joinRequests.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    "No pending join requests",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _family!.joinRequests.length,
                  itemBuilder: (_, i) {
                    final req = _family!.joinRequests[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        req.userName,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        "ID: ${req.userId}",
                        style: const TextStyle(color: Color(0xFFF3C64F)),
                      ),
                      trailing: _isOwner
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.check_circle,
                                    color: Colors.greenAccent,
                                  ),
                                  onPressed: () async {
                                    final all =
                                        await FamilyService.getAllFamilies();
                                    final idx = all.indexWhere(
                                      (f) => f.familyId == _family!.familyId,
                                    );
                                    if (idx != -1) {
                                      all[idx].joinRequests.removeWhere(
                                            (r) => r.userId == req.userId,
                                          );
                                      if (!all[idx]
                                          .members
                                          .any((m) => m.userId == req.userId)) {
                                        all[idx].members.add(req);
                                      }
                                      await FamilyService.saveAllFamilies(all);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    _loadFamily();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.cancel,
                                    color: Colors.redAccent,
                                  ),
                                  onPressed: () async {
                                    final all =
                                        await FamilyService.getAllFamilies();
                                    final idx = all.indexWhere(
                                      (f) => f.familyId == _family!.familyId,
                                    );
                                    if (idx != -1) {
                                      all[idx].joinRequests.removeWhere(
                                            (r) => r.userId == req.userId,
                                          );
                                      await FamilyService.saveAllFamilies(all);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    _loadFamily();
                                  },
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Close",
              style: TextStyle(color: Color(0xFFF3C64F)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_family == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF1B130C),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFF3C64F)),
        ),
      );
    }

    final fam = _family!;
    final lvProgress = ((fam.totalGifting % 1000000) / 1000000).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF23170D),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 14, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (_isOwner)
                    _buildGoldCircleIcon(
                      icon: Icons.settings_rounded,
                      onTap: _openFamilySettingsDialog,
                    ),
                  const SizedBox(width: 10),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildGoldCircleIcon(
                        icon: Icons.chat_bubble_rounded,
                        onTap: _openJoinRequestsDialog,
                      ),
                      if (fam.joinRequests.isNotEmpty)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "${fam.joinRequests.length}",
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
                  const SizedBox(width: 10),
                  _buildGoldCircleIcon(
                    icon: Icons.emoji_events_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FamilyGiftingTrophyScreen(
                            family: fam,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  children: [
                    Container(
                      width: 122,
                      height: 122,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFE082), Color(0xFFB8860B)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF3C64F).withOpacity(0.35),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          color: const Color(0xFF18120C),
                          child: fam.imagePath == null
                              ? const Icon(
                                  Icons.shield_rounded,
                                  color: Color(0xFFF3C64F),
                                  size: 62,
                                )
                              : (kIsWeb
                                  ? Image.network(
                                      fam.imagePath!,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(fam.imagePath!),
                                      fit: BoxFit.cover,
                                    )),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      fam.name,
                      style: const TextStyle(
                        color: Color(0xFFFFE082),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      "ID: ${fam.familyId}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 12.5,
                      ),
                    ),

                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Text(
                          "LV${fam.level}",
                          style: const TextStyle(
                            color: Color(0xFFFFE082),
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E1612),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFD4A34A),
                                width: 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: LinearProgressIndicator(
                                value: lvProgress,
                                backgroundColor: Colors.transparent,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFFFEE58),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "LV${fam.level + 1}",
                          style: const TextStyle(
                            color: Color(0xFFFFE082),
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D1E12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD4A34A),
                          width: 1.6,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            "Announcement Tips",
                            style: TextStyle(
                              color: Color(0xFFFFE082),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            fam.description.isEmpty
                                ? "WELCOME ALL FRIENDS"
                                : fam.description,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D1E12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD4A34A),
                          width: 1.6,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Family Member Number",
                                style: TextStyle(
                                  color: Color(0xFFFFE082),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                "${fam.members.length}/180",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 46,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: fam.members.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final m = fam.members[idx];
                                return Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFFFD56B),
                                      width: 1.4,
                                    ),
                                    color: const Color(0xFF3B291B),
                                  ),
                                  child: ClipOval(
                                    child: m.avatarPath == null
                                        ? const Icon(
                                            Icons.person_rounded,
                                            color: Colors.white70,
                                          )
                                        : (kIsWeb
                                            ? Image.network(
                                                m.avatarPath!,
                                                fit: BoxFit.cover,
                                              )
                                            : Image.file(
                                                File(m.avatarPath!),
                                                fit: BoxFit.cover,
                                              )),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Opening ${fam.name} Family Rooms..."),
                      backgroundColor: const Color(0xFFD4A34A),
                    ),
                  );
                },
                child: Container(
                  height: 52,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF332113),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFFFD56B),
                      width: 1.8,
                    ),
                  ),
                  child: const Text(
                    "Family Rooms",
                    style: TextStyle(
                      color: Color(0xFFFFE6A3),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoldCircleIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF3A2818),
          border: Border.all(color: const Color(0xFFFFD56B), width: 1.4),
        ),
        child: Icon(icon, color: const Color(0xFFFFE082), size: 20),
      ),
    );
  }
}

class FamilyGiftingTrophyScreen extends StatefulWidget {
  final FamilyModel family;

  const FamilyGiftingTrophyScreen({super.key, required this.family});

  @override
  State<FamilyGiftingTrophyScreen> createState() =>
      _FamilyGiftingTrophyScreenState();
}

class _FamilyGiftingTrophyScreenState extends State<FamilyGiftingTrophyScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final sortedMembers = [...widget.family.members];
    sortedMembers.sort((a, b) {
      final scoreA = _tabIndex == 0 ? a.dailyGifting : a.weeklyGifting;
      final scoreB = _tabIndex == 0 ? b.dailyGifting : b.weeklyGifting;
      return scoreB.compareTo(scoreA);
    });

    final List<RankingEntry> entries = sortedMembers
        .where((m) => (_tabIndex == 0 ? m.dailyGifting : m.weeklyGifting) > 0)
        .map((m) => <String, dynamic>{
              'name': m.userName,
              'avatarPath': m.avatarPath,
              'score': _tabIndex == 0 ? m.dailyGifting : m.weeklyGifting,
            })
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 6),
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
                    child: Text(
                      "${widget.family.name} Gifting",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
              margin: const EdgeInsets.symmetric(horizontal: 60, vertical: 6),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF241D17),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFA68657)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tabIndex = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _tabIndex == 0
                              ? const Color(0xFFF3C64F)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          "Daily",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                _tabIndex == 0 ? Colors.black : Colors.white70,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tabIndex = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _tabIndex == 1
                              ? const Color(0xFFF3C64F)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          "Weekly",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                _tabIndex == 1 ? Colors.black : Colors.white70,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: buildPodiumRankingSection(
                entries: entries,
                emptyMessage:
                    "No ${_tabIndex == 0 ? 'daily' : 'weekly'} family gifting yet",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GlobalRankingScreen extends StatefulWidget {
  const GlobalRankingScreen({super.key});

  @override
  State<GlobalRankingScreen> createState() => _GlobalRankingScreenState();
}

class _GlobalRankingScreenState extends State<GlobalRankingScreen> {
  final List<String> _tabs = const ["Wealth", "Charm", "Game", "Room"];
  int _selectedTab = 0;
  List<RankingEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _loadRankingData();
  }

  Future<void> _loadRankingData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawUsers = prefs.getString('mochi_registered_users_db');
    final List<RegisteredUserModel> users =
        rawUsers != null && rawUsers.isNotEmpty
            ? (jsonDecode(rawUsers) as List)
                .map((e) => RegisteredUserModel.fromJson(e))
                .toList()
            : [];

    final myId = prefs.getString('saved_user_id') ?? "";
    final myWealth = prefs.getInt('mochi_wealth_exp') ?? 0;
    final myCharm = prefs.getInt('mochi_charm_exp') ?? 0;
    final myGame = prefs.getInt('mochi_game_exp') ?? 0;

    final List<RankingEntry> list = [];

    if (_selectedTab == 3) {
      final rawRooms = prefs.getString('mochi_rooms_ranking_db');
      if (rawRooms != null && rawRooms.isNotEmpty) {
        final decoded = jsonDecode(rawRooms) as List;
        for (final r in decoded) {
          final score = r['gifting'] ?? 0;
          if (score > 0) {
            list.add({
              'name': r['roomName'] ?? 'Room',
              'avatarPath': r['coverPath'],
              'score': score,
            });
          }
        }
      }
    } else {
      for (final u in users) {
        int score = 0;
        if (u.userId == myId) {
          if (_selectedTab == 0) score = myWealth ~/ 10;
          if (_selectedTab == 1) score = myCharm ~/ 10;
          if (_selectedTab == 2) score = myGame ~/ 10;
        } else {
          final key = _selectedTab == 0
              ? 'user_wealth_coins_${u.userId}'
              : _selectedTab == 1
                  ? 'user_charm_coins_${u.userId}'
                  : 'user_game_coins_${u.userId}';
          score = prefs.getInt(key) ?? 0;
        }

        if (score > 0) {
          list.add({
            'name': u.userName,
            'avatarPath': u.avatarPath,
            'score': score,
          });
        }
      }
    }

    list.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    if (!mounted) return;
    setState(() => _entries = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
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
                      "Ranking",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_tabs.length, (idx) {
                  final isSel = _selectedTab == idx;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() => _selectedTab = idx);
                      _loadRankingData();
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _tabs[idx],
                          style: TextStyle(
                            color: isSel
                                ? const Color(0xFFF3C64F)
                                : Colors.white.withOpacity(0.55),
                            fontSize: 15.5,
                            fontWeight:
                                isSel ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          height: 2.5,
                          width: isSel ? 26 : 0,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3C64F),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: buildPodiumRankingSection(
                entries: _entries,
                emptyMessage: "No ${_tabs[_selectedTab]} ranking data yet",
              ),
            ),
          ],
        ),
      ),
    );
  }
}