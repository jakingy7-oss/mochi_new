import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _BagRow = Map<String, dynamic>;

class UserBagService {
  UserBagService._();
  static final UserBagService instance = UserBagService._();

  static const String _bagPrefix = 'mochi_bag_items_';
  static const String _profilePrefix = 'mochi_profile_info_';

  /// Kisi user ID ke bag mein item assign karein (koi remove option nahi)
  /// Supported types: 'level', 'badge', 'cp', 'family', 'cover'
  Future<void> addToBag({
    required String userId,
    required String type,
    required String label,
    String value = '0',
    String imagePath = '',
    String partnerName = '',
    String partnerAvatar = '',
    int memberCount = 0,
    int maxMembers = 180,
    int colorValue = 0xFF1D4ED8,
  }) async {
    final id = userId.trim();
    if (id.isEmpty) return;

    final normalized =
        '${label.trim().toLowerCase()} ${value.trim().toLowerCase()}';
    if (normalized.contains('super admin') ||
        normalized.contains('bd leader') ||
        normalized.contains('agency') ||
        RegExp(r'\bbd\b').hasMatch(normalized) ||
        RegExp(r'\badmin\b').hasMatch(normalized)) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final items = await getBag(id);
    items.add(<String, dynamic>{
      'type': type,
      'label': label,
      'value': type == 'level'
          ? (value.trim().isEmpty ? '0' : value.trim())
          : value,
      'imagePath': imagePath,
      'partnerName': partnerName,
      'partnerAvatar': partnerAvatar,
      'memberCount': memberCount,
      'maxMembers': maxMembers,
      'colorValue': 0xFF1D4ED8,
    });
    await prefs.setString('$_bagPrefix$id', jsonEncode(items));
  }

  Future<void> saveProfileInfo({
    required String userId,
    String? name,
    String? avatarPath,
    String? gender,
    String? coverPath,
    int? level,
  }) async {
    final id = userId.trim();
    if (id.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final current = await getProfileInfo(id);

    if (name != null) current['name'] = name;
    if (avatarPath != null) current['avatarPath'] = avatarPath;
    if (gender != null) current['gender'] = gender;
    if (coverPath != null) current['coverPath'] = coverPath;
    if (level != null) current['level'] = level;

    await prefs.setString('$_profilePrefix$id', jsonEncode(current));
  }

  Future<_BagRow> getProfileInfo(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return <_BagRow>{};

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_profilePrefix$id');
    if (raw == null || raw.isEmpty) return <_BagRow>{};
    try {
      return _BagRow.from(jsonDecode(raw) as Map);
    } catch (_) {
      return <_BagRow>{};
    }
  }

  Future<List<_BagRow>> getBag(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return <_BagRow>[];

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_bagPrefix$id');
    if (raw == null || raw.isEmpty) return <_BagRow>[];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => _BagRow.from(e as Map))
          .toList();
    } catch (_) {
      return <_BagRow>[];
    }
  }
}

Widget _renderMedia(String path, {BoxFit fit = BoxFit.cover}) {
  if (path.startsWith('assets/')) {
    return Image.asset(
      path,
      fit: fit,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
  if (path.startsWith('http') || kIsWeb) {
    return Image.network(
      path,
      fit: fit,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
  return Image.file(
    File(path),
    fit: fit,
    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
  );
}

/// Half profile ke andar image par click karne par full page open karein
Future<void> openFullUserDetailPage(
  BuildContext context, {
  required String userId,
  required String userName,
  required String userAvatar,
  required List<String> levelValues,
  required List<_BagRow> allItems,
  String? tappedBadgeTitle,
  String? tappedBadgeValue,
  String? tappedBadgeImage,
}) async {
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => FullUserDetailPage(
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        levelValues: levelValues,
        allItems: allItems,
        tappedBadgeTitle: tappedBadgeTitle,
        tappedBadgeValue: tappedBadgeValue,
        tappedBadgeImage: tappedBadgeImage,
      ),
    ),
  );
}

class FullUserDetailPage extends StatelessWidget {
  final String userId;
  final String userName;
  final String userAvatar;
  final List<String> levelValues;
  final List<_BagRow> allItems;
  final String? tappedBadgeTitle;
  final String? tappedBadgeValue;
  final String? tappedBadgeImage;

  const FullUserDetailPage({
    super.key,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.levelValues,
    required this.allItems,
    this.tappedBadgeTitle,
    this.tappedBadgeValue,
    this.tappedBadgeImage,
  });

  Widget _buildLevelPill(String lv) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.white, size: 11),
          const SizedBox(width: 3),
          Text(
            lv,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildCpCard(_BagRow cp) {
    final badgeTitle =
        (cp['label'] ?? 'CP').toString().trim().isEmpty
            ? 'CP'
            : (cp['label'] ?? 'CP').toString().trim();
    final badgeImg = (cp['imagePath'] ?? '').toString().trim();
    final partnerName = (cp['partnerName'] ?? '').toString().trim();
    final partnerAvatar = (cp['partnerAvatar'] ?? '').toString().trim();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1E40AF), Color(0xFF172554)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF93C5FD), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0A1A38),
                  border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
                ),
                child: ClipOval(
                  child: userAvatar.isNotEmpty
                      ? _renderMedia(userAvatar, fit: BoxFit.cover)
                      : const Icon(
                          Icons.person_rounded,
                          color: Color(0xFFBFDBFE),
                          size: 28,
                        ),
                ),
              ),
              if (userName.isNotEmpty) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: 82,
                  child: Text(
                    userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2752),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBFDBFE), width: 1.8),
                ),
                child: badgeImg.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: _renderMedia(badgeImg, fit: BoxFit.cover),
                      )
                    : const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFF93C5FD),
                        size: 32,
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                badgeTitle,
                style: const TextStyle(
                  color: Color(0xFFDBEAFE),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0A1A38),
                  border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
                ),
                child: ClipOval(
                  child: partnerAvatar.isNotEmpty
                      ? _renderMedia(partnerAvatar, fit: BoxFit.cover)
                      : const Icon(
                          Icons.person_rounded,
                          color: Color(0xFFBFDBFE),
                          size: 28,
                        ),
                ),
              ),
              if (partnerName.isNotEmpty) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: 82,
                  child: Text(
                    partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyCard(_BagRow fam) {
    final famName =
        (fam['label'] ?? 'Family').toString().trim().isEmpty
            ? 'Family'
            : (fam['label'] ?? 'Family').toString().trim();
    final famImg = (fam['imagePath'] ?? '').toString().trim();
    final count = (fam['memberCount'] as int?) ?? 0;
    final maxCount = (fam['maxMembers'] as int?) ?? 180;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.6),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0A1A38),
              border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
            ),
            child: ClipOval(
              child: famImg.isNotEmpty
                  ? _renderMedia(famImg, fit: BoxFit.cover)
                  : const Icon(
                      Icons.groups_rounded,
                      color: Color(0xFFBFDBFE),
                      size: 32,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  famName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count/$maxCount',
                  style: const TextStyle(
                    color: Color(0xFFDBEAFE),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badges = allItems
        .where((e) => (e['type'] ?? '').toString() == 'badge')
        .toList();
    final cpList =
        allItems.where((e) => (e['type'] ?? '').toString() == 'cp').toList();
    final familyList = allItems
        .where((e) => (e['type'] ?? '').toString() == 'family')
        .toList();

    final selectedTitle = (tappedBadgeTitle ?? '').trim().isNotEmpty
        ? tappedBadgeTitle!.trim()
        : 'Profile Details';

    return Scaffold(
      backgroundColor: const Color(0xFF0A1A38),
      appBar: AppBar(
        backgroundColor: const Color(0xFF122E61),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          selectedTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1D4ED8),
              Color(0xFF122E61),
              Color(0xFF081429),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E254D).withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF93C5FD).withValues(alpha: 0.75),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF091730),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: userAvatar.isNotEmpty
                              ? _renderMedia(userAvatar, fit: BoxFit.cover)
                              : const Icon(
                                  Icons.person_rounded,
                                  color: Color(0xFFBFDBFE),
                                  size: 32,
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (userName.isNotEmpty)
                              Text(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            if (userId.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                'ID : $userId',
                                style: const TextStyle(
                                  color: Color(0xFFDBEAFE),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: levelValues
                                  .map((lv) => _buildLevelPill(lv))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if ((tappedBadgeImage ?? '').trim().isNotEmpty ||
                    (tappedBadgeValue ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildSectionTitle('Selected Badge'),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E254D).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF93C5FD).withValues(alpha: 0.75),
                      ),
                    ),
                    child: Column(
                      children: [
                        if ((tappedBadgeImage ?? '').trim().isNotEmpty)
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: const Color(0xFF091730),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                                width: 1.6,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: _renderMedia(
                                tappedBadgeImage!.trim(),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        if ((tappedBadgeValue ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            tappedBadgeValue!.trim(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (cpList.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildSectionTitle('CP'),
                  ...cpList.map(_buildCpCard),
                ],
                if (familyList.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildSectionTitle('Family'),
                  ...familyList.map(_buildFamilyCard),
                ],
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildSectionTitle('Badge'),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E254D).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF93C5FD).withValues(alpha: 0.75),
                      ),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: badges.map((b) {
                        final img = (b['imagePath'] ?? '').toString().trim();
                        final lbl = (b['label'] ?? '').toString().trim();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: const Color(0xFF091730),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF93C5FD)
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                              child: img.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: _renderMedia(img, fit: BoxFit.cover),
                                    )
                                  : const Icon(
                                      Icons.workspace_premium_rounded,
                                      color: Color(0xFFBFDBFE),
                                      size: 30,
                                    ),
                            ),
                            if (lbl.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                lbl,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Room mein kisi user ke naam ya DP par click karne par half profile open karein
Future<void> openUserProfile(
  BuildContext context, {
  required String userId,
  String name = '',
  String avatarPath = '',
  String gender = 'Male',
  int level = 0,
  List<String>? inlineLevels,
  int? seatNumber,
  bool isSeatLocked = false,
  VoidCallback? onSendGift,
  VoidCallback? onSendMessage,
  VoidCallback? onAddAdmin,
  VoidCallback? onAddMember,
  VoidCallback? onKickOut,
  VoidCallback? onRemoveFromSeat,
  VoidCallback? onToggleLockSeat,
  VoidCallback? onInviteForSeat,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final currentLoggedInId = (prefs.getString('saved_user_id') ?? '').trim();
  final cleanTargetId = userId.trim();
  final isOtherUser =
      cleanTargetId.isNotEmpty && cleanTargetId != currentLoggedInId;

  final info = await UserBagService.instance.getProfileInfo(cleanTargetId);
  final bagItems = await UserBagService.instance.getBag(cleanTargetId);

  final resolvedName = name.trim().isNotEmpty
      ? name.trim()
      : (info['name'] ?? '').toString().trim();
  final resolvedAvatar = avatarPath.trim().isNotEmpty
      ? avatarPath.trim()
      : (info['avatarPath'] ?? '').toString().trim();
  final resolvedGender = gender.trim().isNotEmpty
      ? gender.trim()
      : (info['gender'] ?? 'Male').toString().trim();

  final List<String> levelValues = <String>[];
  if (inlineLevels != null && inlineLevels.isNotEmpty) {
    for (final v in inlineLevels) {
      levelValues.add(v.trim().isEmpty ? '0' : v.trim());
    }
  } else {
    for (final item in bagItems) {
      if ((item['type'] ?? '').toString() == 'level') {
        final v = (item['value'] ?? '0').toString().trim();
        levelValues.add(v.isEmpty ? '0' : v.trim());
      }
    }
  }
  if (levelValues.isEmpty) {
    final fallbackLv =
        level > 0 ? '$level' : ((info['level'] as int?) ?? 0).toString();
    levelValues.addAll(<String>[fallbackLv, '0', '0']);
  }

  final badges = bagItems
      .where((item) => (item['type'] ?? '').toString() == 'badge')
      .toList();

  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return _UserHalfProfileSheet(
        userId: cleanTargetId,
        name: resolvedName,
        avatarPath: resolvedAvatar,
        gender: resolvedGender,
        levelValues: levelValues,
        badges: badges,
        allItems: bagItems,
        isOtherUser: isOtherUser,
        seatNumber: seatNumber,
        isSeatLocked: isSeatLocked,
        onSendGift: onSendGift,
        onSendMessage: onSendMessage,
        onAddAdmin: onAddAdmin,
        onAddMember: onAddMember,
        onKickOut: onKickOut,
        onRemoveFromSeat: onRemoveFromSeat,
        onToggleLockSeat: onToggleLockSeat,
        onInviteForSeat: onInviteForSeat,
      );
    },
  );
}

class _UserHalfProfileSheet extends StatefulWidget {
  final String userId;
  final String name;
  final String avatarPath;
  final String gender;
  final List<String> levelValues;
  final List<_BagRow> badges;
  final List<_BagRow> allItems;
  final bool isOtherUser;
  final int? seatNumber;
  final bool isSeatLocked;
  final VoidCallback? onSendGift;
  final VoidCallback? onSendMessage;
  final VoidCallback? onAddAdmin;
  final VoidCallback? onAddMember;
  final VoidCallback? onKickOut;
  final VoidCallback? onRemoveFromSeat;
  final VoidCallback? onToggleLockSeat;
  final VoidCallback? onInviteForSeat;

  const _UserHalfProfileSheet({
    required this.userId,
    required this.name,
    required this.avatarPath,
    required this.gender,
    required this.levelValues,
    required this.badges,
    required this.allItems,
    required this.isOtherUser,
    this.seatNumber,
    this.isSeatLocked = false,
    this.onSendGift,
    this.onSendMessage,
    this.onAddAdmin,
    this.onAddMember,
    this.onKickOut,
    this.onRemoveFromSeat,
    this.onToggleLockSeat,
    this.onInviteForSeat,
  });

  @override
  State<_UserHalfProfileSheet> createState() => _UserHalfProfileSheetState();
}

class _UserHalfProfileSheetState extends State<_UserHalfProfileSheet> {
  void _openSixOptionsSheet() {
    final seatLabel =
        widget.seatNumber != null ? 'Seat #${widget.seatNumber}' : 'Seat';

    final options = <_ActionOption>[
      _ActionOption(
        title: 'Add Admin',
        icon: Icons.admin_panel_settings_rounded,
        onTap: () {
          widget.onAddAdmin?.call();
          _showNotice('Add Admin');
        },
      ),
      _ActionOption(
        title: 'Add Member',
        icon: Icons.person_add_alt_1_rounded,
        onTap: () {
          widget.onAddMember?.call();
          _showNotice('Add Member');
        },
      ),
      _ActionOption(
        title: 'Kick Out',
        icon: Icons.exit_to_app_rounded,
        onTap: () {
          widget.onKickOut?.call();
          _showNotice('Kick Out');
        },
      ),
      _ActionOption(
        title: 'Remove',
        icon: Icons.person_remove_rounded,
        onTap: () {
          widget.onRemoveFromSeat?.call();
          _showNotice('Remove from $seatLabel');
        },
      ),
      _ActionOption(
        title: 'Lock Seat',
        icon: widget.isSeatLocked
            ? Icons.lock_open_rounded
            : Icons.lock_rounded,
        onTap: () {
          widget.onToggleLockSeat?.call();
          _showNotice('Lock Seat ($seatLabel)');
        },
      ),
      _ActionOption(
        title: 'Invite for Seat',
        icon: Icons.event_seat_rounded,
        onTap: () {
          widget.onInviteForSeat?.call();
          _showNotice('Invite for Seat ($seatLabel)');
        },
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (optCtx) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1D4ED8), Color(0xFF0B1E42)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0xFF93C5FD), width: 1.8),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(options.length, (i) {
                final opt = options[i];
                return Container(
                  margin:
                      EdgeInsets.only(bottom: i == options.length - 1 ? 0 : 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12326B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF60A5FA).withValues(alpha: 0.55),
                    ),
                  ),
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    leading: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Icon(
                        opt.icon,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      opt.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFBFDBFE),
                    ),
                    onTap: () {
                      Navigator.pop(optCtx);
                      opt.onTap();
                    },
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  void _showNotice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: const Color(0xFF1D4ED8),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildInlineLevelPill(String lv) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.35),
            blurRadius: 5,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            color: Colors.white,
            size: 11,
          ),
          const SizedBox(width: 3),
          Text(
            lv,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF173B78), Color(0xFF0E254D)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF93C5FD).withValues(alpha: 0.7),
          width: 1.4,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Badge',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          if (widget.badges.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: widget.badges.map((b) {
                final img = (b['imagePath'] ?? '').toString().trim();
                final lbl = (b['label'] ?? '').toString().trim();
                final val = (b['value'] ?? '').toString().trim();
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: img.isEmpty
                          ? null
                          : () async {
                              await openFullUserDetailPage(
                                context,
                                userId: widget.userId,
                                userName: widget.name,
                                userAvatar: widget.avatarPath,
                                levelValues: widget.levelValues,
                                allItems: widget.allItems,
                                tappedBadgeTitle: lbl,
                                tappedBadgeValue: val,
                                tappedBadgeImage: img,
                              );
                            },
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1B38),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                const Color(0xFF93C5FD).withValues(alpha: 0.7),
                          ),
                        ),
                        child: img.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: _renderMedia(img, fit: BoxFit.cover),
                              )
                            : const Icon(
                                Icons.workspace_premium_rounded,
                                color: Color(0xFFBFDBFE),
                                size: 30,
                              ),
                      ),
                    ),
                    if (lbl.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        lbl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    if (!widget.isOtherUser) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF153670),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF93C5FD).withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.pop(context);
                widget.onSendGift?.call();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1E40AF)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF93C5FD)),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.redeem_rounded,
                      color: Color(0xFFFFD56B),
                      size: 24,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Gift',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              widget.onSendMessage?.call();
            },
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFF1E40AF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF93C5FD)),
              ),
              child: const Icon(
                Icons.chat_bubble_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _openSixOptionsSheet,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFF1E40AF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF93C5FD)),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final isFemale = widget.gender.toLowerCase() == 'female';
    const double avatarSize = 86;
    const double overlapTop = 43;

    return SizedBox(
      height: screenH * 0.56,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            top: overlapTop,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1D4ED8),
                    Color(0xFF122E61),
                    Color(0xFF0A1A38),
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(color: Color(0xFF93C5FD), width: 2),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 52, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              widget.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 19,
                            height: 19,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isFemale
                                  ? const Color(0xFFF472B6)
                                  : const Color(0xFF38BDF8),
                            ),
                            child: Icon(
                              isFemale
                                  ? Icons.female_rounded
                                  : Icons.male_rounded,
                              size: 12,
                              color: const Color(0xFF0A1A38),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.userId.isNotEmpty)
                            GestureDetector(
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: widget.userId),
                                );
                                _showNotice('ID copied');
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ID : ${widget.userId}',
                                    style: const TextStyle(
                                      color: Color(0xFFDBEAFE),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: Color(0xFFBFDBFE),
                                  ),
                                ],
                              ),
                            ),
                          ...widget.levelValues
                              .map((lv) => _buildInlineLevelPill(lv)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildBadgeBox(),
                      if (widget.isOtherUser) ...[
                        const SizedBox(height: 12),
                        _buildBottomActionBar(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0E254D),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ClipOval(
                child: widget.avatarPath.isNotEmpty
                    ? _renderMedia(widget.avatarPath, fit: BoxFit.cover)
                    : const Icon(
                        Icons.person_rounded,
                        color: Color(0xFFBFDBFE),
                        size: 40,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionOption {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionOption({
    required this.title,
    required this.icon,
    required this.onTap,
  });
}