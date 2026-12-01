import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mochi_profile_bag_store.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StrMap = Map<String, String>;
typedef IntMap = Map<String, int>;

const String _kGiftBoxImage = 'assets/images/gift_box_icon.png';
const String _kTreasureImage = 'assets/images/golden_treasure_icon.png';
const String _kTreasureBgImage = 'assets/images/treasure_bg.png';
const String _kRocketImage = 'assets/images/golden_rocket_icon.jpg';
const List<String> _kRocketLevelImages = <String>[
  'assets/images/rocket_lv1.png',
  'assets/images/rocket_lv2.png',
  'assets/images/rocket_lv3.png',
  'assets/images/rocket_lv4.png',
  'assets/images/rocket_lv5.png',
];
const String _kGamesImage = 'assets/images/games_button.png';
const String _kSeatSofaImage = 'assets/images/seat_sofa.png';
const String _kRoomRewardsBannerImage = 'assets/images/room_rewards_banner.png';

const String _kToolYouTubeImage = 'assets/images/tool_youtube.png';
const String _kToolRedEnvelopeImage = 'assets/images/tool_red_envelope.png';
const String _kToolPkImage = 'assets/images/tool_pk.png';
const String _kToolMusicImage = 'assets/images/tool_music.png';
const String _kToolSeatsCountImage = 'assets/images/tool_seats_count.png';
const String _kToolSeatDesignImage = 'assets/images/tool_seat_design.png';
const String _kToolClearMessageImage = 'assets/images/tool_clear_message.png';
const String _kToolLockImage = 'assets/images/tool_lock.png';

const List<String> _kRoomBgImages = <String>[
  '',
  'assets/images/room_bg_1.png',
  'assets/images/room_bg_2.png',
  'assets/images/room_bg_3.png',
];

class MinimizedRoomData {
  final String roomId;
  final String roomName;
  final String? roomAvatarPath;
  final String ownerId;
  final String ownerName;
  final String? ownerAvatarPath;
  final String initialAnnouncement;

  const MinimizedRoomData({
    required this.roomId,
    required this.roomName,
    this.roomAvatarPath,
    required this.ownerId,
    required this.ownerName,
    this.ownerAvatarPath,
    required this.initialAnnouncement,
  });
}

class MinimizedRoomController {
  MinimizedRoomController._();
  static final MinimizedRoomController instance = MinimizedRoomController._();

  final ValueNotifier<MinimizedRoomData?> activeRoom =
      ValueNotifier<MinimizedRoomData?>(null);

  void minimize(MinimizedRoomData data) {
    activeRoom.value = data;
  }

  void clear() {
    activeRoom.value = null;
  }
}

class FloatingMinimizedRoomBubble extends StatefulWidget {
  final void Function(MinimizedRoomData data)? onExpand;

  const FloatingMinimizedRoomBubble({super.key, this.onExpand});

  @override
  State<FloatingMinimizedRoomBubble> createState() =>
      _FloatingMinimizedRoomBubbleState();
}

class _FloatingMinimizedRoomBubbleState
    extends State<FloatingMinimizedRoomBubble> {
  double _left = 16;
  double _top = 260;

  Widget _buildBubbleAvatar(String? path) {
    if (path == null || path.isEmpty) {
      return Container(
        color: const Color(0xFF2D1B12),
        alignment: Alignment.center,
        child: const Icon(Icons.mic_rounded, color: Color(0xFFFFD56B), size: 28),
      );
    }
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.mic_rounded,
          color: Color(0xFFFFD56B),
          size: 28,
        ),
      );
    }
    return kIsWeb
        ? Image.network(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.mic_rounded,
              color: Color(0xFFFFD56B),
              size: 28,
            ),
          )
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.mic_rounded,
              color: Color(0xFFFFD56B),
              size: 28,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ValueListenableBuilder<MinimizedRoomData?>(
      valueListenable: MinimizedRoomController.instance.activeRoom,
      builder: (_, data, __) {
        if (data == null) return const SizedBox.shrink();

        final clampedLeft =
            _left.clamp(8.0, max(8.0, size.width - 72.0)).toDouble();
        final clampedTop =
            _top.clamp(40.0, max(40.0, size.height - 110.0)).toDouble();

        return Positioned(
          left: clampedLeft,
          top: clampedTop,
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _left = (_left + details.delta.dx)
                    .clamp(8.0, max(8.0, size.width - 72.0))
                    .toDouble();
                _top = (_top + details.delta.dy)
                    .clamp(40.0, max(40.0, size.height - 110.0))
                    .toDouble();
              });
            },
            onTap: () {
              final current = data;
              MinimizedRoomController.instance.clear();
              if (widget.onExpand != null) {
                widget.onExpand!(current);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VoiceRoomScreen(
                      roomId: current.roomId,
                      roomName: current.roomName,
                      roomAvatarPath: current.roomAvatarPath,
                      ownerId: current.ownerId,
                      ownerName: current.ownerName,
                      ownerAvatarPath: current.ownerAvatarPath,
                      initialAnnouncement: current.initialAnnouncement,
                    ),
                  ),
                );
              }
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFE082), Color(0xFFB45309)],
                    ),
                    border:
                        Border.all(color: const Color(0xFFFFE58F), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: _buildBubbleAvatar(
                        data.roomAvatarPath ?? data.ownerAvatarPath),
                  ),
                ),
                Positioned(
                  top: -4,
                  right: -4,
                  child: GestureDetector(
                    onTap: () => MinimizedRoomController.instance.clear(),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.redAccent,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> openClickedUserProfilePage(
  BuildContext context, {
  required String userId,
  String name = '',
  String avatarPath = '',
  String countryFlag = '',
  String coverPath = '',
}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ClickedUserProfilePage(
        userId: userId,
        name: name,
        avatarPath: avatarPath,
        countryFlag: countryFlag,
        coverPath: coverPath,
      ),
    ),
  );
}

class ClickedUserProfilePage extends StatefulWidget {
  final String userId;
  final String name;
  final String avatarPath;
  final String countryFlag;
  final String coverPath;

  const ClickedUserProfilePage({
    super.key,
    required this.userId,
    this.name = '',
    this.avatarPath = '',
    this.countryFlag = '',
    this.coverPath = '',
  });

  @override
  State<ClickedUserProfilePage> createState() => _ClickedUserProfilePageState();
}

class _ClickedUserProfilePageState extends State<ClickedUserProfilePage> {
  bool _loading = true;
  String _userId = '';
  String _name = '';
  String _avatarPath = '';
  String _countryFlag = '';
  String _coverPath = '';
  String _framePath = '';
  int _visitors = 0;
  int _following = 0;
  int _followers = 0;
  List<MochiProfileBagItem> _bagItems = <MochiProfileBagItem>[];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final targetId = widget.userId.trim().isNotEmpty
        ? widget.userId.trim()
        : (prefs.getString('saved_user_id') ?? '');

    int visitorsCount = 0;
    final rawVisitors = prefs.getString('mochi_visitors_$targetId');
    if (rawVisitors != null && rawVisitors.isNotEmpty) {
      try {
        visitorsCount = (jsonDecode(rawVisitors) as List).length;
      } catch (_) {}
    }

    int followingCount = 0;
    final rawFollowing = prefs.getString('mochi_following_$targetId');
    if (rawFollowing != null && rawFollowing.isNotEmpty) {
      try {
        followingCount = (jsonDecode(rawFollowing) as List).length;
      } catch (_) {}
    }

    int followersCount = 0;
    final rawFollowers = prefs.getString('mochi_followers_$targetId');
    if (rawFollowers != null && rawFollowers.isNotEmpty) {
      try {
        followersCount = (jsonDecode(rawFollowers) as List).length;
      } catch (_) {}
    }

    final bag = await MochiProfileBagStore.instance.getItemsForUserId(targetId);

    String resolvedCover = widget.coverPath.isNotEmpty
        ? widget.coverPath
        : (prefs.getString('saved_cover_path') ?? '');
    String resolvedFrame = '';

    for (final item in bag) {
      final k = item.label.toLowerCase();
      if (k == 'cover' && item.value.isNotEmpty) {
        resolvedCover = item.value;
      } else if (k == 'frame' && item.value.isNotEmpty) {
        resolvedFrame = item.value;
      }
    }

    final resolvedName = widget.name.trim().isNotEmpty
        ? widget.name.trim()
        : (prefs.getString('saved_name') ?? '');
    final resolvedAvatar = widget.avatarPath.trim().isNotEmpty
        ? widget.avatarPath.trim()
        : (prefs.getString('saved_dp_path') ?? '');
    final resolvedFlag = widget.countryFlag.trim().isNotEmpty
        ? widget.countryFlag.trim()
        : (prefs.getString('saved_country_flag') ?? '');

    if (!mounted) return;
    setState(() {
      _userId = targetId;
      _name = resolvedName;
      _avatarPath = resolvedAvatar;
      _countryFlag = resolvedFlag;
      _coverPath = resolvedCover;
      _framePath = resolvedFrame;
      _visitors = visitorsCount;
      _following = followingCount;
      _followers = followersCount;
      _bagItems = bag;
      _loading = false;
    });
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF3E320E),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFD56B)),
        ),
      );
    }

    final levelItems = _bagItems
        .where((e) => e.label.toLowerCase().contains('level'))
        .toList();
    final relationItems = _bagItems
        .where((e) => e.label.toLowerCase().contains('relation'))
        .toList();
    final badgeItems = _bagItems.where((e) {
      final l = e.label.toLowerCase();
      return !l.contains('level') &&
          !l.contains('relation') &&
          l != 'cover' &&
          l != 'frame';
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF473A12),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 275,
            pinned: true,
            backgroundColor: const Color(0xFF2B2209),
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (_coverPath.isNotEmpty)
                    _renderMedia(_coverPath, fit: BoxFit.cover)
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF2D2510), Color(0xFF171308)],
                        ),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Image.asset(
                      'assets/images/profile_gold_trim.png',
                      height: 44,
                      fit: BoxFit.fill,
                      errorBuilder: (_, __, ___) => Container(
                        height: 4,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFB48327),
                              Color(0xFFFFE082),
                              Color(0xFFB48327),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - 250,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF4D3E12),
                    Color(0xFF3E320E),
                    Color(0xFF241D08),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ClipOval(
                                child: _avatarPath.isNotEmpty
                                    ? _renderMedia(_avatarPath, fit: BoxFit.cover)
                                    : Container(
                                        width: 74,
                                        height: 74,
                                        color: const Color(0xFF1F1908),
                                        child: const Icon(
                                          Icons.person_rounded,
                                          color: Color(0xFFFFD56B),
                                          size: 38,
                                        ),
                                      ),
                              ),
                              if (_framePath.isNotEmpty)
                                IgnorePointer(
                                  child: _renderMedia(
                                    _framePath,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (_countryFlag.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      _countryFlag,
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                  ],
                                ],
                              ),
                              if (_userId.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: _userId),
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("ID copied"),
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "ID: $_userId",
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.copy_rounded,
                                        color: Colors.white70,
                                        size: 14,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (levelItems.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: levelItems.map((lvl) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6D28D9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFFE082),
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              lvl.value,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    if (badgeItems.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: badgeItems.map((b) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E3A5F),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFFD56B),
                                width: 1.1,
                              ),
                            ),
                            child: Text(
                              b.value.isNotEmpty ? b.value : b.label,
                              style: const TextStyle(
                                color: Color(0xFFFFE58F),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF4A3114), Color(0xFF281909)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFD4A34A),
                          width: 1.6,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _statCell("$_visitors", "Visitors")),
                          Container(
                            width: 1,
                            height: 36,
                            color: const Color(0xFFD4A34A).withValues(alpha: 0.4),
                          ),
                          Expanded(child: _statCell("$_following", "Following")),
                          Container(
                            width: 1,
                            height: 36,
                            color: const Color(0xFFD4A34A).withValues(alpha: 0.4),
                          ),
                          Expanded(child: _statCell("$_followers", "Followers")),
                        ],
                      ),
                    ),
                    if (relationItems.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: relationItems.map((rel) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: const Color(0xFF1A1508),
                                  border: Border.all(
                                    color: const Color(0xFFD4A34A)
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: Image.asset(
                                    'assets/images/brother_badge.png',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.shield_rounded,
                                      color: Color(0xFFFFD56B),
                                      size: 36,
                                    ),
                                  ),
                                ),
                              ),
                              if (rel.value.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  rel.value,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCell(String count, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class RoomSeatModel {
  final int seatNumber;
  String? userId;
  String? userName;
  String? avatarPath;
  String? sofaImagePath;
  bool isMuted;
  bool isLocked;
  int seatGifting;

  RoomSeatModel({
    required this.seatNumber,
    this.userId,
    this.userName,
    this.avatarPath,
    this.sofaImagePath,
    this.isMuted = false,
    this.isLocked = false,
    this.seatGifting = 0,
  });

  bool get isOccupied => userId != null && userId!.isNotEmpty;
}

class RoomChatMsg {
  final String sender;
  final String text;
  final bool isGift;
  final bool isSystem;

  RoomChatMsg({
    required this.sender,
    required this.text,
    this.isGift = false,
    this.isSystem = false,
  });
}

class MusicTrackItem {
  final String title;
  final String path;

  MusicTrackItem({required this.title, required this.path});

  JsonMap toJson() => {'title': title, 'path': path};

  factory MusicTrackItem.fromJson(JsonMap json) =>
      MusicTrackItem(title: json['title'] ?? 'Track', path: json['path'] ?? '');
}

class InboxThread {
  final String userId;
  String userName;
  String avatarPath;
  final List<JsonMap> messages;
  int unread;

  InboxThread({
    required this.userId,
    required this.userName,
    this.avatarPath = '',
    List<JsonMap>? messages,
    this.unread = 0,
  }) : messages = messages ?? <JsonMap>[];

  String get lastText =>
      messages.isEmpty ? '' : (messages.last['text'] ?? '').toString();

  JsonMap toJson() => {
        'userId': userId,
        'userName': userName,
        'avatarPath': avatarPath,
        'unread': unread,
        'messages': messages,
      };

  factory InboxThread.fromJson(JsonMap j) => InboxThread(
        userId: (j['userId'] ?? '').toString(),
        userName: (j['userName'] ?? 'User').toString(),
        avatarPath: (j['avatarPath'] ?? '').toString(),
        unread: (j['unread'] ?? 0) as int,
        messages: ((j['messages'] ?? []) as List)
            .map((e) => JsonMap.from(e as Map))
            .toList(),
      );
}

class GiftItem {
  final String id;
  final String name;
  final int price;
  final String? imagePath;

  const GiftItem({
    required this.id,
    required this.name,
    required this.price,
    this.imagePath,
  });
}

class GameItem {
  final String id;
  final String name;
  final String? imagePath;
  final IconData icon;
  final VoidCallback? onOpen;

  const GameItem({
    required this.id,
    required this.name,
    this.imagePath,
    this.icon = Icons.sports_esports_rounded,
    this.onOpen,
  });
}

enum _TreasureTaskMetric {
  roomStaySeconds,
  giftedCoins,
  roomChats,
  micSeatSeconds,
}

class _TreasureTaskDef {
  final String id;
  final String title;
  final String subtitle;
  final int target;
  final int rewardCoins;
  final _TreasureTaskMetric metric;
  final IconData icon;
  final Color accentColor;

  const _TreasureTaskDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.target,
    required this.rewardCoins,
    required this.metric,
    required this.icon,
    required this.accentColor,
  });
}

const List<_TreasureTaskDef> _kTreasureTasks = <_TreasureTaskDef>[
  _TreasureTaskDef(
    id: 'stay_30m',
    title: '30 Min Room Stay',
    subtitle: 'Stay inside any voice room for 30 minutes',
    target: 1800,
    rewardCoins: 2500,
    metric: _TreasureTaskMetric.roomStaySeconds,
    icon: Icons.timer_rounded,
    accentColor: Color(0xFF38BDF8),
  ),
  _TreasureTaskDef(
    id: 'stay_60m',
    title: '60 Min Room Stay',
    subtitle: 'Stay inside any voice room for 60 minutes',
    target: 3600,
    rewardCoins: 6000,
    metric: _TreasureTaskMetric.roomStaySeconds,
    icon: Icons.hourglass_bottom_rounded,
    accentColor: Color(0xFFA855F7),
  ),
  _TreasureTaskDef(
    id: 'gift_100k',
    title: 'Gift 100K in Room',
    subtitle: 'Send 100,000 coins worth of gifts',
    target: 100000,
    rewardCoins: 500,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.redeem_rounded,
    accentColor: Color(0xFFFBBF24),
  ),
  _TreasureTaskDef(
    id: 'gift_500k',
    title: 'Gift 500K in Room',
    subtitle: 'Send 500,000 coins worth of gifts',
    target: 500000,
    rewardCoins: 2000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.card_giftcard_rounded,
    accentColor: Color(0xFFF59E0B),
  ),
  _TreasureTaskDef(
    id: 'gift_1m',
    title: 'Gift 1M in Room',
    subtitle: 'Send 1,000,000 coins worth of gifts',
    target: 1000000,
    rewardCoins: 4000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.auto_awesome_rounded,
    accentColor: Color(0xFF34D399),
  ),
  _TreasureTaskDef(
    id: 'gift_3m',
    title: 'Gift 3M in Room',
    subtitle: 'Send 3,000,000 coins worth of gifts',
    target: 3000000,
    rewardCoins: 10000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.diamond_rounded,
    accentColor: Color(0xFF22D3EE),
  ),
  _TreasureTaskDef(
    id: 'gift_5m',
    title: 'Gift 5M in Room',
    subtitle: 'Send 5,000,000 coins worth of gifts',
    target: 5000000,
    rewardCoins: 20000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.workspace_premium_rounded,
    accentColor: Color(0xFFF472B6),
  ),
  _TreasureTaskDef(
    id: 'gift_10m',
    title: 'Gift 10M in Room',
    subtitle: 'Send 10,000,000 coins worth of gifts',
    target: 10000000,
    rewardCoins: 60000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.military_tech_rounded,
    accentColor: Color(0xFFFB7185),
  ),
  _TreasureTaskDef(
    id: 'gift_15m',
    title: 'Gift 15M in Room',
    subtitle: 'Send 15,000,000 coins worth of gifts',
    target: 15000000,
    rewardCoins: 100000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.emoji_events_rounded,
    accentColor: Color(0xFFFFD56B),
  ),
  _TreasureTaskDef(
    id: 'chat_10',
    title: 'Send 10 Room Chats',
    subtitle: 'Send 10 chat messages in voice rooms',
    target: 10,
    rewardCoins: 1000,
    metric: _TreasureTaskMetric.roomChats,
    icon: Icons.forum_rounded,
    accentColor: Color(0xFF60A5FA),
  ),
  _TreasureTaskDef(
    id: 'mic_15m',
    title: 'Take a Mic Seat (15 Min)',
    subtitle: 'Sit on any mic seat for 15 minutes',
    target: 900,
    rewardCoins: 1500,
    metric: _TreasureTaskMetric.micSeatSeconds,
    icon: Icons.mic_rounded,
    accentColor: Color(0xFF4ADE80),
  ),
  _TreasureTaskDef(
    id: 'mega_25m',
    title: 'Send 25M Mega Gifting',
    subtitle: 'Reach 25,000,000 total room gifting',
    target: 25000000,
    rewardCoins: 180000,
    metric: _TreasureTaskMetric.giftedCoins,
    icon: Icons.rocket_launch_rounded,
    accentColor: Color(0xFFFF4D6D),
  ),
];

class VoiceRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final String? roomAvatarPath;
  final String ownerId;
  final String ownerName;
  final String? ownerAvatarPath;
  final String initialAnnouncement;

  const VoiceRoomScreen({
    super.key,
    required this.roomId,
    required this.roomName,
    this.roomAvatarPath,
    required this.ownerId,
    required this.ownerName,
    this.ownerAvatarPath,
    this.initialAnnouncement =
        "Welcome everyone! Let's chat and have fun together.",
  });

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen>
    with SingleTickerProviderStateMixin {
  String _myUserId = "";
  String _myUserName = "MIMI USER";
  String? _myAvatarPath;
  int _myCoins = 0;

  late String _roomName;
  String? _roomAvatar;
  late String _announcement;
  int _totalRoomGifting = 0;
  int _seatCount = 10;
  int _selectedSeatDesignIndex = 0;
  int _selectedBgIndex = 0;
  bool _micOn = true;
  bool _speakerOn = true;
  bool _roomLocked = false;
  int _chatFilterTab = 0;

  List<RoomSeatModel> _seats = [];
  List<StrMap> _admins = [];
  List<StrMap> _followers = [];
  List<JsonMap> _giftersHistory = [];
  final List<RoomChatMsg> _messages = [];
  final TextEditingController _chatCtrl = TextEditingController();

  bool _pkActive = false;
  bool _pkStarted = false;
  int _pkRemainingSeconds = 60;
  Timer? _pkTimer;
  String _pkLeftName = "";
  String? _pkLeftAvatar;
  int _pkLeftScore = 0;
  String? _pkRightUserId;
  String? _pkRightName;
  String? _pkRightAvatar;
  int _pkRightScore = 0;

  JsonMap? _activeRedEnvelope;
  Timer? _envelopeTimer;
  int _envelopeRemainingSec = 0;

  bool _luckyComboVisible = false;
  int _luckyComboCount = 0;
  int _luckyComboRemainingSec = 0;
  Timer? _luckyComboTimer;
  GiftItem? _lastLuckyGift;
  int _lastLuckyQty = 1;
  List<StrMap> _lastLuckyReceivers = <StrMap>[];

  List<MusicTrackItem> _playlist = [];
  int _playingTrackIndex = -1;

  Timer? _roomStayTimer;
  int _roomStaySeconds = 0;
  int _micSeatSeconds = 0;
  int _giftedTotalCoins = 0;
  int _roomChatCount = 0;

  late final AnimationController _pulseCtrl;

  final List<InboxThread> _inbox = [];
  final ValueNotifier<int> _inboxRev = ValueNotifier<int>(0);
  String? _openInboxThreadId;
  int get _inboxUnread => _inbox.fold<int>(0, (sum, t) => sum + t.unread);

  String get _roomDisplayId => widget.ownerId;

  int get _roomLevel => ((_totalRoomGifting ~/ 1000000) + 1).clamp(1, 5);

  String get _currentRocketAsset {
    final idx = (_roomLevel - 1).clamp(0, _kRocketLevelImages.length - 1);
    return _kRocketLevelImages[idx];
  }

  final Map<String, List<GiftItem>> _giftCatalog = const {
    'Popular': <GiftItem>[],
    'Lucky': <GiftItem>[],
    'CP': <GiftItem>[],
  };

  final List<GameItem> _games = const <GameItem>[];

  final List<JsonMap> _seatDesigns = const [
    {
      'name': 'Golden Sofa',
      'styleKey': 'golden',
      'border': Color(0xFFD4A34A),
      'glow': Color(0xFFE09F4B),
      'micColor': Color(0xFFF5B841),
      'bg': Color(0xFF2A1412),
      'sofa': _kSeatSofaImage,
    },
    {
      'name': 'Royal Sofa',
      'styleKey': 'royal',
      'border': Color(0xFFFF4D6D),
      'glow': Color(0xFFC9184A),
      'micColor': Color(0xFFFF8FA3),
      'bg': Color(0xFF330C1D),
      'sofa': 'assets/images/seat_sofa_2.png',
    },
    {
      'name': 'Neon Sofa',
      'styleKey': 'neon',
      'border': Color(0xFF38BDF8),
      'glow': Color(0xFF0284C7),
      'micColor': Color(0xFF7DD3FC),
      'bg': Color(0xFF0A243C),
      'sofa': 'assets/images/seat_sofa_3.png',
    },
    {
      'name': 'Emerald Sofa',
      'styleKey': 'emerald',
      'border': Color(0xFF34D399),
      'glow': Color(0xFF059669),
      'micColor': Color(0xFF6EE7B7),
      'bg': Color(0xFF0B2E22),
      'sofa': 'assets/images/seat_sofa_4.png',
    },
  ];

  final List<JsonMap> _roomBgPresets = const [
    {
      'label': 'Default',
      'colors': [Color(0xFF431C18), Color(0xFF28100E), Color(0xFF170807)],
      'accent': Color(0xFFD4A34A),
    },
    {
      'label': 'BG 2',
      'colors': [Color(0xFF2E1065), Color(0xFF1E1B4B), Color(0xFF0B071C)],
      'accent': Color(0xFFA855F7),
    },
    {
      'label': 'BG 3',
      'colors': [Color(0xFF0C4A6E), Color(0xFF082F49), Color(0xFF041421)],
      'accent': Color(0xFF38BDF8),
    },
    {
      'label': 'BG 4',
      'colors': [Color(0xFF78350F), Color(0xFF451A03), Color(0xFF1C0A00)],
      'accent': Color(0xFFFBBF24),
    },
  ];

  @override
  void initState() {
    super.initState();
    MinimizedRoomController.instance.clear();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _roomName = widget.roomName;
    _roomAvatar = widget.roomAvatarPath ?? widget.ownerAvatarPath;
    _announcement = widget.initialAnnouncement;
    _buildSeats(10);
    _initRoomData();
    _startRoomStayTimer();
  }

  @override
  void dispose() {
    _roomStayTimer?.cancel();
    _pkTimer?.cancel();
    _envelopeTimer?.cancel();
    _luckyComboTimer?.cancel();
    _pulseCtrl.dispose();
    _inboxRev.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  void _startRoomStayTimer() {
    _roomStayTimer?.cancel();
    _roomStayTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final onMicSeat =
          _seats.any((s) => s.isOccupied && s.userId == _myUserId);
      final nextStay = _roomStaySeconds + 1;
      final nextMic = onMicSeat ? _micSeatSeconds + 1 : _micSeatSeconds;

      setState(() {
        _roomStaySeconds = nextStay;
        _micSeatSeconds = nextMic;
      });

      if (nextStay % 5 == 0) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('mochi_room_stay_seconds', nextStay);
        if (onMicSeat) {
          await prefs.setInt('mochi_mic_seat_seconds', nextMic);
        }
      }
    });
  }

  Future<void> _trackChatSent() async {
    final prefs = await SharedPreferences.getInstance();
    final currentStored = prefs.getInt('mochi_room_chat_count') ?? 0;
    final nextChats = max(currentStored, _roomChatCount) + 1;
    await prefs.setInt('mochi_room_chat_count', nextChats);
    if (!mounted) return;
    setState(() => _roomChatCount = nextChats);
  }

  void _buildSeats(int count) {
    final oldMap = {for (final s in _seats) s.seatNumber: s};
    _seatCount = count;
    _seats = List.generate(count, (i) {
      final num = i + 1;
      return oldMap[num] ?? RoomSeatModel(seatNumber: num);
    });
  }

  Future<void> _initRoomData() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('saved_user_id') ?? widget.ownerId;
    final uname = prefs.getString('saved_name') ?? widget.ownerName;
    final udp = prefs.getString('saved_dp_path');
    final coins = prefs.getInt('saved_user_coins') ?? 0;

    final savedGifting =
        prefs.getInt('mochi_room_contrib_${widget.roomId}') ?? 0;
    final savedDesign =
        prefs.getInt('mochi_room_seat_design_${widget.roomId}') ?? 0;
    final savedBg = prefs.getInt('mochi_room_bg_${widget.roomId}') ?? 0;
    final savedSeatCnt =
        prefs.getInt('mochi_room_seat_count_${widget.roomId}') ?? 10;

    final staySec = prefs.getInt('mochi_room_stay_seconds') ?? 0;
    final micSec = prefs.getInt('mochi_mic_seat_seconds') ?? 0;
    final giftedCoins = prefs.getInt('mochi_gifted_total_coins') ?? 0;
    final chatCnt = prefs.getInt('mochi_room_chat_count') ?? 0;

    final rawAdmins = prefs.getString('mochi_room_admins_${widget.roomId}');
    final List<StrMap> adminsList = rawAdmins != null
        ? (jsonDecode(rawAdmins) as List)
            .map((e) => StrMap.from(e as Map))
            .toList()
        : <StrMap>[];

    final rawFollowers =
        prefs.getString('mochi_room_followers_${widget.roomId}');
    final List<StrMap> followersList = rawFollowers != null
        ? (jsonDecode(rawFollowers) as List)
            .map((e) => StrMap.from(e as Map))
            .toList()
        : <StrMap>[];

    final rawGifters = prefs.getString('mochi_room_gifters_${widget.roomId}');
    final List<JsonMap> giftersList = rawGifters != null
        ? (jsonDecode(rawGifters) as List)
            .map((e) => JsonMap.from(e as Map))
            .toList()
        : <JsonMap>[];

    final rawMusic = prefs.getString('mochi_room_music_${widget.roomId}');
    final List<MusicTrackItem> tracks = rawMusic != null
        ? (jsonDecode(rawMusic) as List)
            .map((e) => MusicTrackItem.fromJson(JsonMap.from(e as Map)))
            .toList()
        : <MusicTrackItem>[];

    final rawInbox = prefs.getString('mochi_inbox_threads');
    final List<InboxThread> inboxThreads = [];
    if (rawInbox != null) {
      try {
        for (final e in (jsonDecode(rawInbox) as List)) {
          inboxThreads.add(InboxThread.fromJson(JsonMap.from(e as Map)));
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _inbox
        ..clear()
        ..addAll(inboxThreads);
      _myUserId = uid;
      _myUserName = uname;
      _myAvatarPath = udp;
      _myCoins = coins;
      _totalRoomGifting = savedGifting;
      _roomStaySeconds = staySec;
      _micSeatSeconds = micSec;
      _giftedTotalCoins = giftedCoins;
      _roomChatCount = chatCnt;
      _selectedSeatDesignIndex = savedDesign.clamp(0, _seatDesigns.length - 1);
      _selectedBgIndex = savedBg.clamp(0, _roomBgPresets.length - 1);
      _buildSeats(savedSeatCnt);
      _admins = adminsList;
      _followers = followersList;
      _giftersHistory = giftersList;
      _playlist = tracks;

      _messages.add(
        RoomChatMsg(
          sender: "System",
          text: _announcement,
          isSystem: true,
        ),
      );
      _messages.add(
        RoomChatMsg(
          sender: uname,
          text: "$uname entered the room",
          isSystem: true,
        ),
      );
    });
  }

  bool get _isOwner => _myUserId == widget.ownerId;
  bool get _isAdmin => _admins.any((a) => a['userId'] == _myUserId);
  bool get _canManageRoom => _isOwner || _isAdmin;

  String _formatCompact(int val) {
    if (val <= 0) return "0";
    if (val >= 1000000) return "${(val / 1000000).toStringAsFixed(2)}M";
    if (val >= 1000) return "${(val / 1000).toStringAsFixed(1)}K";
    return "$val";
  }

  Widget _sofaGraphic({
    required JsonMap design,
    required double size,
  }) {
    final styleKey = (design['styleKey'] ?? 'golden') as String;
    final micColor = (design['micColor'] as Color?) ?? const Color(0xFFF5B841);
    final sofaImg = (design['sofa'] as String?) ?? _kSeatSofaImage;

    Widget fallbackSofa() {
      switch (styleKey) {
        case 'royal':
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.workspace_premium_rounded,
                  color: micColor, size: size * 0.24),
              Icon(Icons.weekend_rounded, color: micColor, size: size * 0.42),
            ],
          );
        case 'neon':
          return Icon(Icons.chair_alt_rounded,
              color: micColor, size: size * 0.56);
        case 'emerald':
          return Icon(Icons.chair_rounded,
              color: micColor, size: size * 0.54);
        case 'golden':
        default:
          return Icon(Icons.event_seat_rounded,
              color: micColor, size: size * 0.54);
      }
    }

    return Image.asset(
      sofaImg,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallbackSofa(),
    );
  }

  Widget _buildRoomBackgroundLayer() {
    final safeIdx = _selectedBgIndex.clamp(0, _roomBgPresets.length - 1);
    final bgPreset = _roomBgPresets[safeIdx];
    final colors = (bgPreset['colors'] as List<Color>?) ??
        const [Color(0xFF431C18), Color(0xFF28100E), Color(0xFF170807)];
    final accent = (bgPreset['accent'] as Color?) ?? const Color(0xFFD4A34A);
    final activeBgPath =
        safeIdx < _kRoomBgImages.length ? _kRoomBgImages[safeIdx] : '';

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
          ),
        ),
        if (safeIdx > 0)
          Positioned(
            top: -80,
            left: -40,
            right: -40,
            height: 280,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.24),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (activeBgPath.isNotEmpty)
          Image.asset(
            activeBgPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        if (activeBgPath.isNotEmpty)
          IgnorePointer(
            child: Container(color: Colors.black.withValues(alpha: 0.25)),
          ),
      ],
    );
  }

  Widget _avatarWidget(String? path, double size,
      {IconData fallback = Icons.person}) {
    if (path == null || path.isEmpty) {
      return Container(
        width: size,
        height: size,
        color: const Color(0xFF2D1B12),
        alignment: Alignment.center,
        child: Icon(fallback,
            color: const Color(0xFFFFD56B), size: size * 0.55),
      );
    }
    if (path.startsWith('assets/')) {
      return SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(fallback,
              color: const Color(0xFFFFD56B), size: size * 0.55),
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: kIsWeb
          ? Image.network(
              path,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(fallback,
                  color: const Color(0xFFFFD56B), size: size * 0.55),
            )
          : Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(fallback,
                  color: const Color(0xFFFFD56B), size: size * 0.55),
            ),
    );
  }

  Widget _assetOrNetImage(String? path, double size, IconData fallback,
      {Color color = const Color(0xFFFFD56B), BoxFit fit = BoxFit.contain}) {
    Widget fb() => Icon(fallback, color: color, size: size * 0.65);
    if (path == null || path.isEmpty) return fb();
    if (path.startsWith('http')) {
      return Image.network(
        path,
        width: size,
        height: size,
        fit: fit,
        errorBuilder: (_, __, ___) => fb(),
      );
    }
    return Image.asset(
      path,
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (_, __, ___) => fb(),
    );
  }

  List<StrMap> _availableGiftReceivers({String? preferredReceiverName}) {
    final List<StrMap> list = <StrMap>[];
    final Set<String> seenIds = <String>{};

    for (final s in _seats) {
      if (s.isOccupied && s.userId != null && s.userId!.trim().isNotEmpty) {
        final id = s.userId!.trim();
        if (!seenIds.contains(id)) {
          seenIds.add(id);
          list.add({
            'id': id,
            'name': (s.userName ?? 'User').trim().isEmpty
                ? 'User'
                : s.userName!.trim(),
            'avatar': (s.avatarPath ?? '').trim(),
          });
        }
      }
    }

    if (widget.ownerId.trim().isNotEmpty &&
        !seenIds.contains(widget.ownerId.trim())) {
      seenIds.add(widget.ownerId.trim());
      list.add({
        'id': widget.ownerId.trim(),
        'name': widget.ownerName.trim().isEmpty
            ? 'Room Owner'
            : widget.ownerName.trim(),
        'avatar': (widget.ownerAvatarPath ?? '').trim(),
      });
    }

    if (preferredReceiverName != null &&
        preferredReceiverName.trim().isNotEmpty) {
      final match = list.firstWhere(
        (r) =>
            (r['name'] ?? '').toLowerCase() ==
            preferredReceiverName.trim().toLowerCase(),
        orElse: () => <String, String>{},
      );
      if (match.isEmpty) {
        list.insert(0, {
          'id': 'target_${preferredReceiverName.trim()}',
          'name': preferredReceiverName.trim(),
          'avatar': '',
        });
      }
    }

    return list;
  }

  Future<bool> _sendGiftsToRecipients({
    required GiftItem gift,
    required int quantity,
    required List<StrMap> recipients,
    required bool isLuckyCategory,
    bool incrementCombo = false,
  }) async {
    final safeQty = max(1, quantity);
    final activeRecipients = recipients.isNotEmpty
        ? recipients
        : <StrMap>[
            {
              'id': widget.ownerId,
              'name': widget.ownerName,
              'avatar': widget.ownerAvatarPath ?? '',
            }
          ];
    final totalCost = gift.price * safeQty * activeRecipients.length;

    if (totalCost < 0 || _myCoins < totalCost) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Insufficient Gold Coins!"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    int nextCoins = _myCoins - totalCost;
    int luckyBonus = 0;

    if (isLuckyCategory) {
      final nextCombo = incrementCombo
          ? max(1, _luckyComboCount + 1)
          : max(1, _luckyComboCount);
      final multiplier = min(5, nextCombo);
      luckyBonus = max(50, ((totalCost * multiplier) ~/ 10));
      nextCoins += luckyBonus;
    }

    await prefs.setInt('saved_user_coins', nextCoins);

    final nextRoomTotal = _totalRoomGifting + totalCost;
    await prefs.setInt('mochi_room_contrib_${widget.roomId}', nextRoomTotal);

    final prevGifted = prefs.getInt('mochi_gifted_total_coins') ?? 0;
    final nextGiftedTotal = max(prevGifted, _giftedTotalCoins) + totalCost;
    await prefs.setInt('mochi_gifted_total_coins', nextGiftedTotal);

    final existingIdx =
        _giftersHistory.indexWhere((g) => g['userId'] == _myUserId);
    if (existingIdx != -1) {
      final prevCoins = (_giftersHistory[existingIdx]['coins'] as int?) ?? 0;
      _giftersHistory[existingIdx]['coins'] = prevCoins + totalCost;
    } else {
      _giftersHistory.add({
        'userId': _myUserId,
        'userName': _myUserName,
        'avatarPath': _myAvatarPath,
        'coins': totalCost,
      });
    }
    _giftersHistory.sort((a, b) =>
        (((b['coins'] as int?) ?? 0)).compareTo(((a['coins'] as int?) ?? 0)));
    await prefs.setString(
        'mochi_room_gifters_${widget.roomId}', jsonEncode(_giftersHistory));

    final namesText = activeRecipients
        .map((r) => (r['name'] ?? 'User').toString())
        .where((n) => n.isNotEmpty)
        .join(', ');

    if (!mounted) return true;
    setState(() {
      _myCoins = nextCoins;
      _totalRoomGifting = nextRoomTotal;
      _giftedTotalCoins = nextGiftedTotal;
      if (_pkActive && _pkStarted) {
        _pkLeftScore += totalCost;
      }

      if (isLuckyCategory) {
        _lastLuckyGift = gift;
        _lastLuckyQty = safeQty;
        _lastLuckyReceivers = List<StrMap>.from(activeRecipients);
        _luckyComboVisible = true;
        _luckyComboCount = incrementCombo ? _luckyComboCount + 1 : 1;
        _luckyComboRemainingSec = 15;
        _startLuckyComboCountdown();
      }

      _messages.add(
        RoomChatMsg(
          sender: _myUserName,
          text:
              "Sent ${gift.name} x$safeQty ($totalCost Golds) to $namesText${luckyBonus > 0 ? ' • Lucky +$luckyBonus!' : '!'}",
          isGift: true,
        ),
      );
    });
    return true;
  }

  void _startLuckyComboCountdown() {
    _luckyComboTimer?.cancel();
    _luckyComboTimer = Timer.periodic(const Duration(seconds: 1), (tm) {
      if (!mounted) {
        tm.cancel();
        return;
      }
      if (_luckyComboRemainingSec <= 1) {
        tm.cancel();
        setState(() {
          _luckyComboVisible = false;
          _luckyComboCount = 0;
          _luckyComboRemainingSec = 0;
        });
      } else {
        setState(() => _luckyComboRemainingSec--);
      }
    });
  }

  Future<void> _onLuckyComboTap() async {
    final gift = _lastLuckyGift;
    if (gift == null) {
      setState(() {
        _luckyComboVisible = false;
        _luckyComboCount = 0;
      });
      return;
    }
    await _sendGiftsToRecipients(
      gift: gift,
      quantity: _lastLuckyQty,
      recipients: _lastLuckyReceivers,
      isLuckyCategory: true,
      incrementCombo: true,
    );
  }

  Widget _luckyComboBadge() {
    if (!_luckyComboVisible || _luckyComboCount <= 0) {
      return const SizedBox.shrink();
    }
    final progress = (_luckyComboRemainingSec / 15.0).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: _onLuckyComboTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 74,
              height: 74,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 3.5,
                backgroundColor: Colors.white24,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFFFFE082)),
              ),
            ),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFD97706),
                    Color(0xFF78350F),
                    Color(0xFF3B1906),
                  ],
                ),
                border: Border.all(color: const Color(0xFFFFE58F), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "COMBO",
                    style: TextStyle(
                      color: Color(0xFFFFF3B0),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    "X$_luckyComboCount",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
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

  void _onSeatTap(RoomSeatModel seat) {
    if (seat.isLocked && !_canManageRoom) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("This seat is locked")),
      );
      return;
    }

    if (seat.userId == _myUserId) {
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF1F1610),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person_rounded,
                    color: Color(0xFFFFD56B)),
                title: const Text("View Profile",
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  openClickedUserProfilePage(
                    context,
                    userId: _myUserId,
                    name: _myUserName,
                    avatarPath: _myAvatarPath ?? '',
                  );
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.exit_to_app_rounded, color: Colors.amber),
                title: const Text("Leave Mic Seat",
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    seat.userId = null;
                    seat.userName = null;
                    seat.avatarPath = null;
                  });
                },
              ),
            ],
          ),
        ),
      );
      return;
    }

    if (!seat.isOccupied) {
      if (_canManageRoom) {
        showModalBottomSheet(
          context: context,
          backgroundColor: const Color(0xFF1F1610),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!seat.isLocked)
                  ListTile(
                    leading: const Icon(Icons.event_seat_rounded,
                        color: Color(0xFFFFD56B)),
                    title: Text("Sit on Seat #${seat.seatNumber}",
                        style: const TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _takeSeat(seat);
                    },
                  ),
                ListTile(
                  leading: Icon(
                    seat.isLocked
                        ? Icons.lock_open_rounded
                        : Icons.lock_rounded,
                    color: const Color(0xFF38BDF8),
                  ),
                  title: Text(
                    seat.isLocked
                        ? "Unlock Seat #${seat.seatNumber}"
                        : "Lock Seat #${seat.seatNumber}",
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => seat.isLocked = !seat.isLocked);
                  },
                ),
              ],
            ),
          ),
        );
      } else {
        _takeSeat(seat);
      }
      return;
    }

    if (seat.userId != null) {
      final targetId = seat.userId!;
      final targetName = seat.userName ?? "User";
      final targetAvatar = seat.avatarPath ?? "";
      final alreadyAdmin = _admins.any((a) => a['userId'] == targetId);

      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF1F1610),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person_rounded,
                    color: Color(0xFFFFD56B)),
                title: Text("View $targetName's Profile",
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  openClickedUserProfilePage(
                    context,
                    userId: targetId,
                    name: targetName,
                    avatarPath: targetAvatar,
                  );
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.redeem_rounded, color: Color(0xFFFFD56B)),
                title: Text("Send Gift to $targetName",
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  _openGiftSheet(receiverName: targetName);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.chat_rounded, color: Color(0xFF38BDF8)),
                title: Text("Send Message ($targetName)",
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  _openInboxSheet(
                    startUserId: targetId,
                    startUserName: targetName,
                    startAvatar: targetAvatar,
                  );
                },
              ),
              if (_isOwner)
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_rounded,
                      color: Color(0xFFFFD56B)),
                  title: Text(
                    alreadyAdmin
                        ? "Remove Admin ($targetName)"
                        : "Set as Room Admin ($targetName)",
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _toggleRoomAdmin(targetId, targetName, targetAvatar);
                  },
                ),
              if (_canManageRoom)
                ListTile(
                  leading: const Icon(Icons.remove_circle_outline,
                      color: Colors.redAccent),
                  title: Text("Remove from Seat ($targetName)",
                      style: const TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      seat.userId = null;
                      seat.userName = null;
                      seat.avatarPath = null;
                    });
                  },
                ),
            ],
          ),
        ),
      );
    }
  }

  void _takeSeat(RoomSeatModel seat) {
    setState(() {
      for (final s in _seats) {
        if (s.userId == _myUserId) {
          s.userId = null;
          s.userName = null;
          s.avatarPath = null;
        }
      }
      seat.userId = _myUserId;
      seat.userName = _myUserName;
      seat.avatarPath = _myAvatarPath;
    });
  }

  Future<void> _toggleRoomAdmin(
      String userId, String userName, String avatar) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final idx = _admins.indexWhere((a) => a['userId'] == userId);
      if (idx != -1) {
        _admins.removeAt(idx);
      } else {
        _admins.add(
            {'userId': userId, 'userName': userName, 'avatarPath': avatar});
      }
    });
    await prefs.setString(
        'mochi_room_admins_${widget.roomId}', jsonEncode(_admins));
  }

  Future<void> _recordGiftCoins(int coins,
      {String? receiverName, String? giftName}) async {
    if (coins <= 0 || _myCoins < coins) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Insufficient Gold Coins!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final nextCoins = _myCoins - coins;
    await prefs.setInt('saved_user_coins', nextCoins);

    final nextRoomTotal = _totalRoomGifting + coins;
    await prefs.setInt('mochi_room_contrib_${widget.roomId}', nextRoomTotal);

    final prevGifted = prefs.getInt('mochi_gifted_total_coins') ?? 0;
    final nextGiftedTotal = max(prevGifted, _giftedTotalCoins) + coins;
    await prefs.setInt('mochi_gifted_total_coins', nextGiftedTotal);

    final existingIdx =
        _giftersHistory.indexWhere((g) => g['userId'] == _myUserId);
    if (existingIdx != -1) {
      _giftersHistory[existingIdx]['coins'] =
          (_giftersHistory[existingIdx]['coins'] as int) + coins;
    } else {
      _giftersHistory.add({
        'userId': _myUserId,
        'userName': _myUserName,
        'avatarPath': _myAvatarPath,
        'coins': coins,
      });
    }
    _giftersHistory
        .sort((a, b) => (b['coins'] as int).compareTo(a['coins'] as int));
    await prefs.setString(
        'mochi_room_gifters_${widget.roomId}', jsonEncode(_giftersHistory));

    if (!mounted) return;
    setState(() {
      _myCoins = nextCoins;
      _totalRoomGifting = nextRoomTotal;
      _giftedTotalCoins = nextGiftedTotal;
      if (_pkActive && _pkStarted) {
        _pkLeftScore += coins;
      }
      _messages.add(
        RoomChatMsg(
          sender: _myUserName,
          text: giftName != null
              ? "Sent $giftName ($coins Golds)${receiverName != null ? ' to $receiverName' : ''}!"
              : "Sent $coins Golds gift${receiverName != null ? ' to $receiverName' : ''}!",
          isGift: true,
        ),
      );
    });
  }

  Widget _buildSeatsGrid(JsonMap design, double maxHeight) {
    const perRow = 5;
    final rows = (_seats.length / perRow).ceil();

    double avatar;
    double labelSize;
    double rowGap;
    if (_seatCount <= 10) {
      avatar = 50;
      labelSize = 11.5;
      rowGap = 10;
    } else if (_seatCount <= 15) {
      avatar = 46;
      labelSize = 11;
      rowGap = 8;
    } else if (_seatCount <= 20) {
      avatar = 42;
      labelSize = 10.5;
      rowGap = 6;
    } else {
      avatar = 36;
      labelSize = 9.5;
      rowGap = 5;
    }

    final labelH = labelSize * 1.35;
    final needed = rows * (avatar + 3 + labelH + rowGap);
    if (needed > maxHeight) {
      final fit = maxHeight / rows - 3 - labelH - rowGap;
      avatar = max(26.0, min(avatar, fit));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(rows, (r) {
        return Padding(
          padding: EdgeInsets.only(bottom: r == rows - 1 ? 0 : rowGap),
          child: Row(
            children: List.generate(perRow, (c) {
              final idx = r * perRow + c;
              if (idx >= _seats.length) {
                return const Expanded(child: SizedBox());
              }
              return Expanded(
                child: _seatCell(_seats[idx], design, avatar, labelSize),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _seatCell(
      RoomSeatModel seat, JsonMap design, double avatar, double labelSize) {
    final borderColor = (design['border'] as Color?) ?? const Color(0xFFD4A34A);
    final glowColor = (design['glow'] as Color?) ?? const Color(0xFFE09F4B);
    final seatBg = (design['bg'] as Color?) ?? const Color(0xFF2A1412);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onSeatTap(seat),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: avatar,
            height: avatar,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: seatBg,
              border: Border.all(
                  color: borderColor.withValues(alpha: 0.9), width: 1.7),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.25),
                  blurRadius: 6,
                ),
              ],
            ),
            child: ClipOval(
              child: seat.isOccupied
                  ? _avatarWidget(seat.avatarPath, avatar - 4)
                  : seat.isLocked
                      ? Center(
                          child: Icon(Icons.lock_rounded,
                              color: Colors.white54, size: avatar * 0.44),
                        )
                      : _sofaGraphic(design: design, size: avatar - 4),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            seat.isOccupied
                ? (seat.userName ?? "User")
                : "No.${seat.seatNumber}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: labelSize,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  InboxThread _threadFor(String userId, String userName, String avatar) {
    final idx = _inbox.indexWhere((t) => t.userId == userId);
    if (idx != -1) return _inbox[idx];
    final t =
        InboxThread(userId: userId, userName: userName, avatarPath: avatar);
    _inbox.insert(0, t);
    return t;
  }

  Future<void> _saveInbox() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'mochi_inbox_threads',
      jsonEncode(_inbox.map((t) => t.toJson()).toList()),
    );
  }

  void _receiveInboxMessage({
    required String fromUserId,
    required String fromUserName,
    String fromAvatarPath = '',
    required String text,
  }) {
    if (!mounted || text.trim().isEmpty) return;
    final t = _threadFor(fromUserId, fromUserName, fromAvatarPath);
    t.messages.add({
      'from': 'them',
      'text': text.trim(),
      't': DateTime.now().millisecondsSinceEpoch,
    });
    if (_openInboxThreadId != fromUserId) {
      t.unread += 1;
    }
    _inbox.remove(t);
    _inbox.insert(0, t);
    setState(() {});
    _inboxRev.value++;
    _saveInbox();
  }

  void _sendInboxMessage(InboxThread t, String text) {
    final msg = text.trim();
    if (msg.isEmpty) return;
    t.messages.add({
      'from': 'me',
      'text': msg,
      't': DateTime.now().millisecondsSinceEpoch,
    });
    _inbox.remove(t);
    _inbox.insert(0, t);
    setState(() {});
    _inboxRev.value++;
    _saveInbox();
  }

  Widget _unreadBadge(int count, {double minSize = 17}) {
    final wide = count > 9;
    return Container(
      constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
      padding: EdgeInsets.symmetric(horizontal: wide ? 4 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444),
        shape: wide ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: wide ? BorderRadius.circular(10) : null,
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: Text(
        count > 99 ? "99+" : "$count",
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _inboxButton() {
    final unread = _inboxUnread;
    return GestureDetector(
      onTap: () => _openInboxSheet(),
      onLongPress: kDebugMode
          ? () => _receiveInboxMessage(
                fromUserId: 'test_user',
                fromUserName: 'Test User',
                text: 'Hello! (test message)',
              )
          : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.38),
            ),
            child: const Icon(Icons.mail_rounded,
                color: Colors.white70, size: 19),
          ),
          if (unread > 0)
            Positioned(
              top: -5,
              right: -5,
              child: _unreadBadge(unread),
            ),
        ],
      ),
    );
  }

  void _openInboxSheet({
    String? startUserId,
    String? startUserName,
    String? startAvatar,
  }) {
    if (startUserId != null) {
      final t =
          _threadFor(startUserId, startUserName ?? 'User', startAvatar ?? '');
      t.unread = 0;
      _openInboxThreadId = startUserId;
      setState(() {});
      _saveInbox();
    } else {
      _openInboxThreadId = null;
    }

    final msgCtrl = TextEditingController();
    final scrollCtrl = ScrollController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ValueListenableBuilder<int>(
          valueListenable: _inboxRev,
          builder: (_, __, ___) {
            final media = MediaQuery.of(ctx);
            final sheetH = media.size.height * 0.55;
            final matches =
                _inbox.where((t) => t.userId == _openInboxThreadId);
            final InboxThread? openThread =
                matches.isEmpty ? null : matches.first;

            if (openThread != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (scrollCtrl.hasClients) {
                  scrollCtrl.jumpTo(scrollCtrl.position.maxScrollExtent);
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
              child: Container(
                height: sheetH,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A1410),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  border: Border(
                      top: BorderSide(color: Color(0xFFD4A34A), width: 2)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 10, 14, 6),
                      child: Row(
                        children: [
                          if (openThread != null)
                            IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white70, size: 18),
                              onPressed: () {
                                setSheetState(() => _openInboxThreadId = null);
                              },
                            )
                          else
                            const SizedBox(width: 12),
                          if (openThread != null) ...[
                            GestureDetector(
                              onTap: () => openClickedUserProfilePage(
                                context,
                                userId: openThread.userId,
                                name: openThread.userName,
                                avatarPath: openThread.avatarPath,
                              ),
                              child: ClipOval(
                                  child: _avatarWidget(
                                      openThread.avatarPath, 32)),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: GestureDetector(
                              onTap: openThread != null
                                  ? () => openClickedUserProfilePage(
                                        context,
                                        userId: openThread.userId,
                                        name: openThread.userName,
                                        avatarPath: openThread.avatarPath,
                                      )
                                  : null,
                              child: Text(
                                openThread != null
                                    ? openThread.userName
                                    : "Inbox",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: Colors.white54),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    Expanded(
                      child: openThread == null
                          ? _inboxThreadList((t) {
                              setState(() => t.unread = 0);
                              setSheetState(
                                  () => _openInboxThreadId = t.userId);
                              _saveInbox();
                            })
                          : _inboxConversation(openThread, scrollCtrl, ctx),
                    ),
                    if (openThread != null) _inboxInput(openThread, msgCtrl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ).whenComplete(() {
      _openInboxThreadId = null;
    });
  }

  Widget _inboxThreadList(void Function(InboxThread) onOpen) {
    if (_inbox.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "No messages yet.\nTap a user on a seat and choose \"Send Message\".",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 13.5),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: _inbox.length,
      itemBuilder: (_, i) {
        final t = _inbox[i];
        return ListTile(
          onTap: () => onOpen(t),
          leading: GestureDetector(
            onTap: () => openClickedUserProfilePage(
              context,
              userId: t.userId,
              name: t.userName,
              avatarPath: t.avatarPath,
            ),
            child: ClipOval(child: _avatarWidget(t.avatarPath, 44)),
          ),
          title: Text(
            t.userName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            t.lastText.isEmpty ? "Say hi!" : t.lastText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.unread > 0 ? Colors.white : Colors.white54,
              fontWeight: t.unread > 0 ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          trailing: t.unread > 0 ? _unreadBadge(t.unread) : null,
        );
      },
    );
  }

  Widget _inboxConversation(
      InboxThread t, ScrollController ctrl, BuildContext ctx) {
    if (t.messages.isEmpty) {
      return const Center(
        child: Text("No messages yet. Say hello!",
            style: TextStyle(color: Colors.white54)),
      );
    }
    final maxW = MediaQuery.of(ctx).size.width * 0.72;
    return ListView.builder(
      controller: ctrl,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      itemCount: t.messages.length,
      itemBuilder: (_, i) {
        final m = t.messages[i];
        final mine = m['from'] == 'me';
        return Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxW),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: mine
                  ? const Color(0xFFF3C64F)
                  : Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(mine ? 14 : 4),
                bottomRight: Radius.circular(mine ? 4 : 14),
              ),
            ),
            child: Text(
              (m['text'] ?? '').toString(),
              style: TextStyle(
                color: mine ? Colors.black : Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inboxInput(InboxThread t, TextEditingController ctrl) {
    void send() {
      _sendInboxMessage(t, ctrl.text);
      ctrl.clear();
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: ctrl,
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
                decoration: const InputDecoration(
                  hintText: "Type a message...",
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                  isDense: true,
                ),
                onSubmitted: (_) => send(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: send,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFB45309)],
                ),
              ),
              child: const Icon(Icons.send_rounded,
                  color: Color(0xFF2B1402), size: 19),
            ),
          ),
        ],
      ),
    );
  }

  Widget _giftBoxButton() {
    return GestureDetector(
      onTap: () => _openGiftSheet(),
      child: AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, child) {
          final v = _pulseCtrl.value;
          return Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFE082),
                  Color(0xFFF472B6),
                  Color(0xFF8B5CF6),
                ],
              ),
              border: Border.all(color: const Color(0xFFFFE58F), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEC4899)
                      .withValues(alpha: 0.35 + 0.30 * v),
                  blurRadius: 8 + 8 * v,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          );
        },
        child: ClipOval(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Image.asset(
              _kGiftBoxImage,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Center(
                child:
                    Icon(Icons.redeem_rounded, color: Colors.white, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openGiftSheet({String? receiverName}) {
    int tab = 0;
    const tabNames = ["Popular", "Lucky", "CP"];
    const qtyPresets = [1, 10, 99, 520, 1314];

    final candidates = _availableGiftReceivers(
      preferredReceiverName: receiverName,
    );
    final Set<String> selectedIds = <String>{};
    if (candidates.isNotEmpty) {
      selectedIds.add(candidates.first['id']!);
    }

    GiftItem? selected;
    int sendQuantity = 1;
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final items = _giftCatalog[tabNames[tab]] ?? <GiftItem>[];
          final allSelected = candidates.isNotEmpty &&
              candidates.every((c) => selectedIds.contains(c['id']));

          return Container(
            height: MediaQuery.of(context).size.height * 0.64,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2A1458), Color(0xFF140A2E)],
              ),
              border:
                  Border(top: BorderSide(color: Color(0xFFFFD56B), width: 2)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      const Text(
                        "To:",
                        style: TextStyle(
                          color: Color(0xFFFFE58F),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: candidates.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final c = candidates[idx];
                              final cid = c['id'] ?? '';
                              final cname = c['name'] ?? 'User';
                              final cavatar = c['avatar'] ?? '';
                              final active = selectedIds.contains(cid);

                              return GestureDetector(
                                onTap: () => setSheetState(() {
                                  if (active && selectedIds.length > 1) {
                                    selectedIds.remove(cid);
                                  } else {
                                    selectedIds.add(cid);
                                  }
                                  errorText = null;
                                }),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: active
                                              ? const Color(0xFFFFD56B)
                                              : Colors.white24,
                                          width: active ? 2.2 : 1.2,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: _avatarWidget(cavatar, 38),
                                      ),
                                    ),
                                    if (active)
                                      Positioned(
                                        bottom: -2,
                                        right: -2,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFBBF24),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            cname.length > 5
                                                ? cname.substring(0, 5)
                                                : cname,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 8,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setSheetState(() {
                          if (allSelected && candidates.isNotEmpty) {
                            selectedIds
                              ..clear()
                              ..add(candidates.first['id']!);
                          } else {
                            for (final c in candidates) {
                              if (c['id'] != null) selectedIds.add(c['id']!);
                            }
                          }
                          errorText = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: allSelected
                                ? const Color(0xFFFBBF24)
                                : Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFFD56B)
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: Text(
                            "All (${selectedIds.length})",
                            style: TextStyle(
                              color: allSelected ? Colors.black : Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: const Color(0xFFFFD56B)
                              .withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: List.generate(3, (i) {
                        final active = tab == i;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() {
                              tab = i;
                              selected = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(19),
                                gradient: active
                                    ? const LinearGradient(colors: [
                                        Color(0xFFFFE082),
                                        Color(0xFFB45309)
                                      ])
                                    : null,
                              ),
                              child: Text(
                                tabNames[i],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: active
                                      ? const Color(0xFF2B1402)
                                      : Colors.white70,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.redeem_rounded,
                                  size: 54,
                                  color: Colors.white.withValues(alpha: 0.22)),
                              const SizedBox(height: 8),
                              const Text("No gifts added yet",
                                  style: TextStyle(color: Colors.white54)),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                          itemCount: items.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.78,
                          ),
                          itemBuilder: (_, i) {
                            final g = items[i];
                            final sel = selected?.id == g.id;
                            return GestureDetector(
                              onTap: () => setSheetState(() {
                                selected = g;
                                errorText = null;
                              }),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? const Color(0xFFFFD56B)
                                          .withValues(alpha: 0.16)
                                      : Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: sel
                                        ? const Color(0xFFFFD56B)
                                        : Colors.white12,
                                    width: sel ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: _assetOrNetImage(g.imagePath, 50,
                                            Icons.redeem_rounded),
                                      ),
                                    ),
                                    Text(
                                      g.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                            Icons.monetization_on_rounded,
                                            color: Color(0xFFFBBF24),
                                            size: 12),
                                        const SizedBox(width: 2),
                                        Text(
                                          _formatCompact(g.price),
                                          style: const TextStyle(
                                            color: Color(0xFFFFD56B),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                  decoration: const BoxDecoration(
                    color: Colors.black26,
                    border: Border(top: BorderSide(color: Colors.white10)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on_rounded,
                          color: Color(0xFFFBBF24), size: 19),
                      const SizedBox(width: 4),
                      Text(
                        _formatCompact(_myCoins),
                        style: const TextStyle(
                          color: Color(0xFFFFD56B),
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: errorText != null
                            ? Text(
                                errorText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.redAccent, fontSize: 11.5),
                              )
                            : const SizedBox.shrink(),
                      ),
                      PopupMenuButton<int>(
                        color: const Color(0xFF231147),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Color(0xFFFFD56B)),
                        ),
                        initialValue: sendQuantity,
                        onSelected: (val) =>
                            setSheetState(() => sendQuantity = val),
                        itemBuilder: (_) => qtyPresets
                            .map(
                              (q) => PopupMenuItem<int>(
                                value: q,
                                child: Text(
                                  "x$q",
                                  style: const TextStyle(
                                    color: Color(0xFFFFE58F),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(19),
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFD56B)
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "$sendQuantity",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.arrow_drop_up_rounded,
                                color: Color(0xFFFFE58F),
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFBBF24),
                          foregroundColor: Colors.black,
                          disabledBackgroundColor: Colors.white12,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(19),
                            ),
                          ),
                        ),
                        onPressed: selected == null
                            ? null
                            : () async {
                                final g = selected!;
                                final chosenReceivers = candidates
                                    .where((c) => selectedIds.contains(c['id']))
                                    .toList();
                                final totalNeeded = g.price *
                                    sendQuantity *
                                    max(1, chosenReceivers.length);
                                if (_myCoins < totalNeeded) {
                                  setSheetState(() =>
                                      errorText = "Insufficient Gold Coins!");
                                  return;
                                }
                                Navigator.pop(ctx);
                                await _sendGiftsToRecipients(
                                  gift: g,
                                  quantity: sendQuantity,
                                  recipients: chosenReceivers,
                                  isLuckyCategory: tabNames[tab] == 'Lucky',
                                  incrementCombo: true,
                                );
                              },
                        child: const Text(
                          "Send",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _gamesButton() {
    return GestureDetector(
      onTap: _openGamesSheet,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (_, child) {
              final v = _pulseCtrl.value;
              return Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF38BDF8),
                      Color(0xFF7C3AED),
                      Color(0xFFEC4899),
                    ],
                  ),
                  border: Border.all(color: const Color(0xFFFFE58F), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3AED)
                          .withValues(alpha: 0.35 + 0.30 * v),
                      blurRadius: 8 + 6 * v,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: ClipOval(
              child: Image.asset(
                _kGamesImage,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.sports_esports_rounded,
                      color: Colors.white, size: 26),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            "Games",
            style: TextStyle(
              color: Color(0xFFFFE58F),
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  void _openGamesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1B4B), Color(0xFF0F0A2A)],
          ),
          border: Border(top: BorderSide(color: Color(0xFFFFD56B), width: 2)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Games",
              style: TextStyle(
                color: Color(0xFFFFE58F),
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _games.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sports_esports_rounded,
                              size: 54,
                              color: Colors.white.withValues(alpha: 0.22)),
                          const SizedBox(height: 8),
                          const Text("No games added yet",
                              style: TextStyle(color: Colors.white54)),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: _games.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.85,
                      ),
                      itemBuilder: (_, i) {
                        final g = _games[i];
                        return GestureDetector(
                          onTap: () {
                            Navigator.pop(ctx);
                            g.onOpen?.call();
                          },
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: const Color(0xFFFFD56B)
                                            .withValues(alpha: 0.5)),
                                  ),
                                  child: Center(
                                    child: _assetOrNetImage(
                                        g.imagePath, 52, g.icon,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                g.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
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

  Widget _treasureButton() {
    return GestureDetector(
      onTap: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('mochi_room_stay_seconds', _roomStaySeconds);
        await prefs.setInt('mochi_mic_seat_seconds', _micSeatSeconds);
        await prefs.setInt('mochi_gifted_total_coins', _giftedTotalCoins);
        await prefs.setInt('mochi_room_chat_count', _roomChatCount);
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TreasureScreen()),
        );
        if (!mounted) return;
        final updatedPrefs = await SharedPreferences.getInstance();
        setState(() {
          _myCoins = updatedPrefs.getInt('saved_user_coins') ?? _myCoins;
          _roomStaySeconds =
              updatedPrefs.getInt('mochi_room_stay_seconds') ?? _roomStaySeconds;
          _micSeatSeconds =
              updatedPrefs.getInt('mochi_mic_seat_seconds') ?? _micSeatSeconds;
          _giftedTotalCoins = updatedPrefs.getInt('mochi_gifted_total_coins') ??
              _giftedTotalCoins;
          _roomChatCount =
              updatedPrefs.getInt('mochi_room_chat_count') ?? _roomChatCount;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (_, child) {
              final v = _pulseCtrl.value;
              return Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF3B0),
                      Color(0xFFF5B841),
                      Color(0xFFB45309),
                    ],
                  ),
                  border: Border.all(color: const Color(0xFFFFE58F), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF5B841)
                          .withValues(alpha: 0.35 + 0.30 * v),
                      blurRadius: 8 + 6 * v,
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Image.asset(
                  _kTreasureImage,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.inventory_2_rounded,
                        color: Color(0xFF4A2300), size: 28),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            "Treasure",
            style: TextStyle(
              color: Color(0xFFFFE58F),
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rocketBadge() {
    final lv = _roomLevel;
    final assetPath = _currentRocketAsset;

    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Rocket Lv.$lv • Room Value: ${_formatCompact(_totalRoomGifting)}",
            ),
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -4 * _pulseCtrl.value),
          child: child,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              width: 68,
              height: 68,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: Colors.black.withValues(alpha: 0.32),
                border: Border.all(
                  color: const Color(0xFFFFD56B).withValues(alpha: 0.75),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Image.asset(
                    _kRocketImage,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(
                        Icons.rocket_launch_rounded,
                        size: 50,
                        color: Color(0xFFF5B841),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A0D0A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFFD56B), width: 1),
                ),
                child: Text(
                  "Lv.$lv",
                  style: const TextStyle(
                    color: Color(0xFFFFE58F),
                    fontSize: 9.5,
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

  void _openRoomProfileAndMembersSheet() {
    int selectedTab = 0;
    final adminIdInputCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isFollowing = _followers.any((f) => f['userId'] == _myUserId);
          final lv = (_totalRoomGifting ~/ 1000000);
          final progress =
              ((_totalRoomGifting % 1000000) / 1000000).clamp(0.0, 1.0);

          return Container(
            height: MediaQuery.of(context).size.height * 0.72,
            decoration: const BoxDecoration(
              color: Color(0xFF1E1712),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              border:
                  Border(top: BorderSide(color: Color(0xFFD4A34A), width: 2)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      ClipOval(child: _avatarWidget(_roomAvatar, 64)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _roomName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "ID:$_roomDisplayId",
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_isOwner)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFollowing
                                ? Colors.white24
                                : const Color(0xFFF3C64F),
                            foregroundColor:
                                isFollowing ? Colors.white : Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            setState(() {
                              if (isFollowing) {
                                _followers.removeWhere(
                                    (f) => f['userId'] == _myUserId);
                              } else {
                                _followers.add({
                                  'userId': _myUserId,
                                  'userName': _myUserName,
                                  'avatarPath': _myAvatarPath ?? '',
                                });
                              }
                            });
                            await prefs.setString(
                              'mochi_room_followers_${widget.roomId}',
                              jsonEncode(_followers),
                            );
                            if (!ctx.mounted) return;
                            setSheetState(() {});
                          },
                          child: Text(isFollowing ? "Following" : "+ Follow"),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.edit_square,
                              color: Colors.white70),
                          onPressed: () {
                            final ctrl =
                                TextEditingController(text: _announcement);
                            showDialog(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: const Color(0xFF281E17),
                                title: const Text(
                                  "Edit Announcement",
                                  style: TextStyle(color: Color(0xFFF3C64F)),
                                ),
                                content: TextField(
                                  controller: ctrl,
                                  style: const TextStyle(color: Colors.white),
                                ),
                                actions: [
                                  ElevatedButton(
                                    onPressed: () {
                                      setState(() =>
                                          _announcement = ctrl.text.trim());
                                      setSheetState(() {});
                                      Navigator.pop(dCtx);
                                    },
                                    child: const Text("Save"),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selectedTab = 0),
                        child: Column(
                          children: [
                            Text(
                              "Profile",
                              style: TextStyle(
                                color: selectedTab == 0
                                    ? const Color(0xFFF3C64F)
                                    : Colors.white54,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 3,
                              width: 44,
                              color: selectedTab == 0
                                  ? const Color(0xFFF3C64F)
                                  : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selectedTab = 1),
                        child: Column(
                          children: [
                            Text(
                              "Member",
                              style: TextStyle(
                                color: selectedTab == 1
                                    ? const Color(0xFFF3C64F)
                                    : Colors.white54,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 3,
                              width: 44,
                              color: selectedTab == 1
                                  ? const Color(0xFFF3C64F)
                                  : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 1),
                Expanded(
                  child: selectedTab == 0
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RoomRewardEventScreen(
                                          roomId: widget.roomId),
                                    ),
                                  );
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    width: double.infinity,
                                    constraints: const BoxConstraints(
                                        minHeight: 82, maxHeight: 120),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                          color: const Color(0xFFFFD56B),
                                          width: 1.8),
                                    ),
                                    child: Image.asset(
                                      _kRoomRewardsBannerImage,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 20, horizontal: 16),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Color(0xFF7F1D1D),
                                              Color(0xFFB91C1C),
                                              Color(0xFF450A0A)
                                            ],
                                          ),
                                        ),
                                        child: const Column(
                                          children: [
                                            Icon(
                                              Icons.workspace_premium_rounded,
                                              color: Color(0xFFFFD56B),
                                              size: 32,
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              "ROOM REWARDS",
                                              style: TextStyle(
                                                color: Color(0xFFFFE58F),
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1.2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Text(
                                "Announcement",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _announcement,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 14),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Room Value",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          "LV$lv",
                                          style: const TextStyle(
                                            color: Color(0xFF38BDF8),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 7,
                                        backgroundColor: Colors.white12,
                                        valueColor:
                                            const AlwaysStoppedAnimation(
                                                Color(0xFFF3C64F)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Room Owner",
                                style: TextStyle(
                                  color: Color(0xFFF3C64F),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _memberTile(
                                name: widget.ownerName,
                                id: widget.ownerId,
                                avatar: widget.ownerAvatarPath,
                                badge: "OWNER",
                                badgeColor: const Color(0xFFF3C64F),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Admin (${_admins.length})",
                                    style: const TextStyle(
                                      color: Color(0xFF38BDF8),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  if (_isOwner)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.person_add_alt_1_rounded,
                                        size: 16,
                                        color: Color(0xFFF3C64F),
                                      ),
                                      label: const Text(
                                        "Add Admin ID",
                                        style: TextStyle(
                                            color: Color(0xFFF3C64F),
                                            fontSize: 12),
                                      ),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (aCtx) => AlertDialog(
                                            backgroundColor:
                                                const Color(0xFF281E17),
                                            title: const Text(
                                              "Add Room Admin by ID",
                                              style: TextStyle(
                                                  color: Color(0xFFF3C64F)),
                                            ),
                                            content: TextField(
                                              controller: adminIdInputCtrl,
                                              style: const TextStyle(
                                                  color: Colors.white),
                                              decoration: const InputDecoration(
                                                hintText: "Enter User ID",
                                                hintStyle: TextStyle(
                                                    color: Colors.white38),
                                              ),
                                            ),
                                            actions: [
                                              ElevatedButton(
                                                onPressed: () async {
                                                  final id = adminIdInputCtrl
                                                      .text
                                                      .trim();
                                                  if (id.isNotEmpty) {
                                                    await _toggleRoomAdmin(
                                                        id, "User $id", "");
                                                    setSheetState(() {});
                                                  }
                                                  if (aCtx.mounted) {
                                                    Navigator.pop(aCtx);
                                                  }
                                                },
                                                child: const Text("Add"),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (_admins.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    "No admins assigned yet",
                                    style: TextStyle(
                                        color: Colors.white38, fontSize: 12.5),
                                  ),
                                )
                              else
                                ..._admins.map(
                                  (adm) => _memberTile(
                                    name: adm['userName'] ?? 'Admin',
                                    id: adm['userId'] ?? '',
                                    avatar: adm['avatarPath'],
                                    badge: "ADMIN",
                                    badgeColor: const Color(0xFF38BDF8),
                                  ),
                                ),
                              const SizedBox(height: 16),
                              Text(
                                "Followers (${_followers.length})",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_followers.isEmpty)
                                const Text(
                                  "No followers yet",
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 12.5),
                                )
                              else
                                ..._followers.map(
                                  (fol) => _memberTile(
                                    name: fol['userName'] ?? 'Member',
                                    id: fol['userId'] ?? '',
                                    avatar: fol['avatarPath'],
                                    badge: "MEMBER",
                                    badgeColor: Colors.white54,
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _memberTile({
    required String name,
    required String id,
    String? avatar,
    required String badge,
    required Color badgeColor,
  }) {
    return GestureDetector(
      onTap: () => openClickedUserProfilePage(
        context,
        userId: id,
        name: name,
        avatarPath: avatar ?? '',
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            ClipOval(child: _avatarWidget(avatar, 42)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                  Text("ID: $id",
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: badgeColor),
              ),
              child: Text(
                badge,
                style: TextStyle(
                    color: badgeColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTrophyGiftingSheet() {
    int tab = 0;
    const tabNames = ["Daily", "Weekly", "Monthly"];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.54,
            decoration: const BoxDecoration(
              color: Color(0xFF26160C),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              border:
                  Border(top: BorderSide(color: Color(0xFFD4A34A), width: 2)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                const Text(
                  "Contribution Ranking",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                        color: const Color(0xFFD4A34A).withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: List.generate(3, (i) {
                      final active = tab == i;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => tab = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(19),
                              gradient: active
                                  ? const LinearGradient(colors: [
                                      Color(0xFFFFE082),
                                      Color(0xFFB45309)
                                    ])
                                  : null,
                            ),
                            child: Text(
                              tabNames[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: active
                                    ? const Color(0xFF2B1402)
                                    : Colors.white70,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _giftersHistory.isEmpty
                      ? const Center(
                          child: Text("No more data",
                              style: TextStyle(color: Colors.white54)),
                        )
                      : ListView.builder(
                          itemCount: _giftersHistory.length,
                          itemBuilder: (_, idx) {
                            final g = _giftersHistory[idx];
                            return GestureDetector(
                              onTap: () => openClickedUserProfilePage(
                                context,
                                userId: (g['userId'] ?? '').toString(),
                                name: (g['userName'] ?? 'User').toString(),
                                avatarPath:
                                    (g['avatarPath'] ?? '').toString(),
                              ),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF3E1F0F),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFFD4A34A)
                                          .withValues(alpha: 0.55)),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: const Color(0xFFF3C64F),
                                      child: Text(
                                        "${idx + 1}",
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ClipOval(
                                        child: _avatarWidget(
                                            g['avatarPath'] as String?, 38)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (g['userName'] ?? 'User')
                                                .toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            "ID: ${g['userId']}",
                                            style: const TextStyle(
                                                color: Colors.white54,
                                                fontSize: 11.5),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      _formatCompact(
                                          (g['coins'] ?? 0) as int),
                                      style: const TextStyle(
                                        color: Color(0xFFFFD56B),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openRoomToolsSheet() {
    final tools = [
      {
        'title': 'YouTube',
        'image': _kToolYouTubeImage,
        'icon': Icons.play_circle_fill_rounded,
        'color': Colors.redAccent,
      },
      {
        'title': 'Red Envelope',
        'image': _kToolRedEnvelopeImage,
        'icon': Icons.mail_rounded,
        'color': const Color(0xFFFF4D6D),
      },
      {
        'title': 'PK',
        'image': _kToolPkImage,
        'icon': Icons.flash_on_rounded,
        'color': const Color(0xFFFACC15),
      },
      {
        'title': 'Music',
        'image': _kToolMusicImage,
        'icon': Icons.music_note_rounded,
        'color': const Color(0xFF38BDF8),
      },
      {
        'title': 'Seats Count',
        'image': _kToolSeatsCountImage,
        'icon': Icons.event_seat_rounded,
        'color': const Color(0xFF4ADE80),
      },
      {
        'title': 'Seat Design',
        'image': _kToolSeatDesignImage,
        'icon': Icons.palette_rounded,
        'color': const Color(0xFFC084FC),
      },
      {
        'title': 'Clear Message',
        'image': _kToolClearMessageImage,
        'icon': Icons.cleaning_services_rounded,
        'color': const Color(0xFFFB923C),
      },
      {
        'title': _roomLocked ? 'Unlock Room' : 'Lock',
        'image': _kToolLockImage,
        'icon': _roomLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
        'color': const Color(0xFF818CF8),
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF23180F),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: Color(0xFFD4A34A), width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Room tools",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tools.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (_, idx) {
                final t = tools[idx];
                final imgPath = t['image'] as String;
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    final label = t['title'] as String;
                    if (label == 'Red Envelope') {
                      _openRedEnvelopeCreatorSheet();
                    } else if (label == 'PK') {
                      _openPkSetupSheet();
                    } else if (label == 'Music') {
                      _openMusicPlayerSheet();
                    } else if (label == 'Seats Count') {
                      _openSeatCountSelector();
                    } else if (label == 'Seat Design') {
                      _openSeatDesignAndBgSelector();
                    } else if (label == 'Clear Message') {
                      setState(() => _messages.clear());
                    } else if (label == 'Lock' || label == 'Unlock Room') {
                      setState(() => _roomLocked = !_roomLocked);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _roomLocked ? "Room Locked" : "Room Unlocked",
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("$label opened")),
                      );
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF362417),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color:
                              const Color(0xFFD4A34A).withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: Image.asset(
                            imgPath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              t['icon'] as IconData,
                              color: t['color'] as Color,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t['title'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openSeatCountSelector() {
    const counts = [10, 15, 20, 30];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F1610),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Select Room Seats",
              style: TextStyle(
                  color: Color(0xFFF3C64F),
                  fontSize: 18,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            Row(
              children: counts.map((c) {
                final active = _seatCount == c;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            active ? const Color(0xFFF3C64F) : Colors.white12,
                        foregroundColor: active ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setInt(
                            'mochi_room_seat_count_${widget.roomId}', c);
                        if (!mounted) return;
                        setState(() => _buildSeats(c));
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text("$c Seats",
                          style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _openSeatDesignAndBgSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F1610),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  "Seat Design & Room Background",
                  style: TextStyle(
                      color: Color(0xFFF3C64F),
                      fontSize: 17,
                      fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Seat Sofa Design (4 Boxes)",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _seatDesigns.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (_, idx) {
                  final d = _seatDesigns[idx];
                  final selected = _selectedSeatDesignIndex == idx;
                  return GestureDetector(
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setInt(
                          'mochi_room_seat_design_${widget.roomId}', idx);
                      if (!mounted) return;
                      setState(() => _selectedSeatDesignIndex = idx);
                      if (ctx.mounted) setSheetState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: (d['bg'] as Color?) ?? const Color(0xFF2A1412),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFFD56B)
                              : ((d['border'] as Color?) ??
                                  const Color(0xFFD4A34A)),
                          width: selected ? 2.5 : 1.3,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Center(
                              child: _sofaGraphic(design: d, size: 42),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (d['name'] ?? 'Sofa').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              const Text(
                "Room Background (4 Boxes)",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _roomBgPresets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (_, idx) {
                  final preset = _roomBgPresets[idx];
                  final bgPath =
                      idx < _kRoomBgImages.length ? _kRoomBgImages[idx] : '';
                  final colors = (preset['colors'] as List<Color>?) ??
                      const [
                        Color(0xFF431C18),
                        Color(0xFF28100E),
                        Color(0xFF170807)
                      ];
                  final accent =
                      (preset['accent'] as Color?) ?? const Color(0xFFD4A34A);
                  final selected = _selectedBgIndex == idx;

                  return GestureDetector(
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setInt(
                          'mochi_room_bg_${widget.roomId}', idx);
                      if (!mounted) return;
                      setState(() => _selectedBgIndex = idx);
                      if (ctx.mounted) setSheetState(() {});
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: colors,
                        ),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFFD56B)
                              : accent.withValues(alpha: 0.55),
                          width: selected ? 2.5 : 1.3,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (bgPath.isNotEmpty)
                              Image.asset(
                                bgPath,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            Center(
                              child: Text(
                                (preset['label'] ?? 'BG').toString(),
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
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMusicPlayerSheet() {
    final searchCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final query = searchCtrl.text.trim().toLowerCase();
          final filtered = _playlist
              .where((t) => t.title.toLowerCase().contains(query))
              .toList();

          return Container(
            height: MediaQuery.of(context).size.height * 0.68,
            decoration: const BoxDecoration(
              color: Color(0xFF1A1410),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              border:
                  Border(top: BorderSide(color: Color(0xFF38BDF8), width: 2)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Room Music",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: const Color(0xFF38BDF8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                      icon: const Icon(Icons.library_music_rounded, size: 18),
                      label: const Text("Add Music",
                          style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.audio,
                          allowMultiple: true,
                        );
                        if (res != null && res.files.isNotEmpty) {
                          final prefs = await SharedPreferences.getInstance();
                          for (final f in res.files) {
                            final String trackPath =
                                kIsWeb ? f.name : (f.path ?? f.name);
                            _playlist.add(
                              MusicTrackItem(
                                title: f.name,
                                path: trackPath,
                              ),
                            );
                          }
                          await prefs.setString(
                            'mochi_room_music_${widget.roomId}',
                            jsonEncode(
                                _playlist.map((e) => e.toJson()).toList()),
                          );
                          if (!mounted) return;
                          setState(() {});
                          if (ctx.mounted) setSheetState(() {});
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: searchCtrl,
                  onChanged: (_) => setSheetState(() {}),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Search song name...",
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: Color(0xFF38BDF8)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.08),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            "No music added yet. Tap 'Add Music' to select songs from your device.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white54),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final track = filtered[idx];
                            final realIdx = _playlist.indexOf(track);
                            final isPlaying = _playingTrackIndex == realIdx;
                            return ListTile(
                              leading: Icon(
                                isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: const Color(0xFF38BDF8),
                                size: 32,
                              ),
                              title: Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isPlaying
                                      ? const Color(0xFF38BDF8)
                                      : Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onTap: () {
                                setState(() {
                                  _playingTrackIndex = isPlaying ? -1 : realIdx;
                                });
                                setSheetState(() {});
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openPkSetupSheet() {
    int selectedMinutes = 1;
    const options = [1, 3, 4];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            gradient: LinearGradient(
              colors: [Color(0xFF3B0764), Color(0xFF1E1B4B)],
            ),
            border: Border(top: BorderSide(color: Color(0xFFFACC15), width: 2)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      ClipOval(child: _avatarWidget(_myAvatarPath, 58)),
                      const SizedBox(height: 6),
                      Text(
                        _myUserName,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        "ID: $_myUserId",
                        style: const TextStyle(
                            color: Color(0xFFFACC15), fontSize: 11.5),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEF4444), Color(0xFF2563EB)],
                      ),
                    ),
                    child: const Text(
                      "PK",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white12,
                          border: Border.all(
                              color: const Color(0xFFFACC15), width: 2),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: Color(0xFFFACC15), size: 32),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "Waiting...",
                        style: TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: options.map((m) {
                  final sel = selectedMinutes == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selectedMinutes = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color:
                                sel ? const Color(0xFFFACC15) : Colors.white12,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            "$m min",
                            style: TextStyle(
                              color: sel ? Colors.black : Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF090D16),
                    foregroundColor: const Color(0xFFFACC15),
                    side:
                        const BorderSide(color: Color(0xFFFACC15), width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _pkActive = true;
                      _pkStarted = false;
                      _pkRemainingSeconds = selectedMinutes * 60;
                      _pkLeftName = _myUserName;
                      _pkLeftAvatar = _myAvatarPath;
                      _pkLeftScore = 0;
                      _pkRightUserId = null;
                      _pkRightName = null;
                      _pkRightAvatar = null;
                      _pkRightScore = 0;
                    });
                  },
                  child: const Text(
                    "START",
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _joinPkOpponentSlot() {
    if (_pkStarted) return;
    _pkTimer?.cancel();
    setState(() {
      _pkStarted = true;
      _pkRightUserId = _myUserId;
      _pkRightName = _myUserName;
      _pkRightAvatar = _myAvatarPath;
      _pkRightScore = 0;
    });

    _pkTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_pkRemainingSeconds <= 1) {
        t.cancel();
        final winner = _pkLeftScore >= _pkRightScore
            ? _pkLeftName
            : (_pkRightName ?? "Challenger");
        setState(() {
          _pkActive = false;
          _pkStarted = false;
          _messages.add(
            RoomChatMsg(
              sender: "PK Result",
              text: "PK Finished! Winner: $winner",
              isSystem: true,
            ),
          );
        });
      } else {
        setState(() => _pkRemainingSeconds--);
      }
    });
  }

  void _openRedEnvelopeCreatorSheet() {
    const prices = [10000, 20000, 50000, 100000];
    const counts = [10, 20, 30, 40, 60];
    const timers = [0, 1, 2, 5];

    int selPrice = 10000;
    int selCount = 10;
    int selTimer = 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.56,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF991B1B), Color(0xFF450A0A)],
            ),
            border: Border(top: BorderSide(color: Color(0xFFFFD56B), width: 2)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            children: [
              const Text(
                "Red Envelope",
                style: TextStyle(
                  color: Color(0xFFFFE58F),
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Select Coins",
                  style: TextStyle(
                      color: Colors.white70, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: prices.map((p) {
                  final active = selPrice == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selPrice = p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFFBBF24)
                                : Colors.black38,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFFD56B)),
                          ),
                          child: Text(
                            "$p",
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Number of Envelopes",
                  style: TextStyle(
                      color: Colors.white70, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: counts.map((c) {
                  final active = selCount == c;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selCount = c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFFBBF24)
                                : Colors.black38,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFFD56B)),
                          ),
                          child: Text(
                            "$c",
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Timer",
                  style: TextStyle(
                      color: Colors.white70, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: timers.map((t) {
                  final active = selTimer == t;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setSheetState(() => selTimer = t),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFFBBF24)
                                : Colors.black38,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFFD56B)),
                          ),
                          child: Text(
                            t == 0 ? "No Timer" : "$t min",
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const Spacer(),
              SizedBox(
                width: 210,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFBBF24),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: () async {
                    if (_myCoins < selPrice) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                "Need $selPrice coins (Balance: $_myCoins)")),
                      );
                      return;
                    }
                    await _recordGiftCoins(selPrice);
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);

                    setState(() {
                      _activeRedEnvelope = {
                        'senderName': _myUserName,
                        'senderAvatar': _myAvatarPath,
                        'coins': selPrice,
                        'count': selCount,
                      };
                      _envelopeRemainingSec = selTimer * 60;
                    });

                    _envelopeTimer?.cancel();
                    if (selTimer > 0) {
                      _envelopeTimer =
                          Timer.periodic(const Duration(seconds: 1), (tm) {
                        if (!mounted) {
                          tm.cancel();
                          return;
                        }
                        if (_envelopeRemainingSec <= 1) {
                          tm.cancel();
                        } else {
                          setState(() => _envelopeRemainingSec--);
                        }
                      });
                    }
                  },
                  child: const Text(
                    "Send",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openClaimRedEnvelopeDialog() {
    if (_activeRedEnvelope == null) return;
    final env = _activeRedEnvelope!;
    final total = env['coins'] as int;
    final cnt = env['count'] as int;
    final reward = max(100, (total / cnt).round());
    bool opened = false;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setDlgState) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  colors: [Color(0xFF7F1D1D), Color(0xFF3B0712)]),
              border: Border.all(color: const Color(0xFFFFD56B), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipOval(
                    child: _avatarWidget(env['senderAvatar'] as String?, 60)),
                const SizedBox(height: 8),
                Text(
                  "${env['senderName']}'s Red Envelope",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                if (!opened)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFBBF24),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 36, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22)),
                    ),
                    onPressed: () async {
                      final prefs = await SharedPreferences.getInstance();
                      final next = _myCoins + reward;
                      await prefs.setInt('saved_user_coins', next);
                      if (!mounted) return;
                      setState(() {
                        _myCoins = next;
                        _activeRedEnvelope = null;
                      });
                      if (dCtx.mounted) setDlgState(() => opened = true);
                    },
                    child: const Text(
                      "Open",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  )
                else ...[
                  Text(
                    "$reward Coins",
                    style: const TextStyle(
                      color: Color(0xFFFFE58F),
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Credited to your account",
                    style: TextStyle(
                        color: Color(0xFF4ADE80), fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openKeepOrExitDialog() {
    showDialog(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _powerCircleOption(
              icon: Icons.picture_in_picture_alt_rounded,
              label: "Keep",
              onTap: () {
                MinimizedRoomController.instance.minimize(
                  MinimizedRoomData(
                    roomId: widget.roomId,
                    roomName: _roomName,
                    roomAvatarPath: _roomAvatar,
                    ownerId: widget.ownerId,
                    ownerName: widget.ownerName,
                    ownerAvatarPath: widget.ownerAvatarPath,
                    initialAnnouncement: _announcement,
                  ),
                );
                Navigator.pop(dCtx);
                Navigator.pop(context);
              },
            ),
            _powerCircleOption(
              icon: Icons.logout_rounded,
              label: "Exit",
              onTap: () {
                MinimizedRoomController.instance.clear();
                Navigator.pop(dCtx);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _powerCircleOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF7F1D1D),
              border: Border.all(color: const Color(0xFFFFD56B), width: 2.5),
            ),
            child: Icon(icon, color: const Color(0xFFFFE58F), size: 34),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final design =
        _seatDesigns[_selectedSeatDesignIndex.clamp(0, _seatDesigns.length - 1)];
    final mq = MediaQuery.of(context);
    final usableH = mq.size.height -
        mq.padding.top -
        mq.padding.bottom -
        mq.viewInsets.bottom;
    final reservedH =
        58.0 + 38.0 + 30.0 + 56.0 + 110.0 + (_pkActive ? 165.0 : 0.0);
    final seatMaxH = max(120.0, usableH - reservedH);
    final filteredMessages = _messages.where((m) {
      if (_chatFilterTab == 1) return !m.isGift && !m.isSystem;
      if (_chatFilterTab == 2) return m.isGift;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF1A0D0A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildRoomBackgroundLayer(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _openRoomProfileAndMembersSheet,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Row(
                            children: [
                              ClipOval(child: _avatarWidget(_roomAvatar, 38)),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _roomName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    "ID:$_roomDisplayId",
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => openClickedUserProfilePage(
                          context,
                          userId: _myUserId,
                          name: _myUserName,
                          avatarPath: _myAvatarPath ?? '',
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              ClipOval(child: _avatarWidget(_myAvatarPath, 22)),
                              const SizedBox(width: 6),
                              const Icon(Icons.graphic_eq_rounded,
                                  color: Color(0xFFF5B841), size: 14),
                              const SizedBox(width: 3),
                              const Text(
                                "1",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _topCircleIcon(Icons.share_rounded, () {}),
                      const SizedBox(width: 8),
                      _topCircleIcon(Icons.error_outline_rounded, () {}),
                      const SizedBox(width: 8),
                      _topCircleIcon(Icons.power_settings_new_rounded,
                          _openKeepOrExitDialog),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _openTrophyGiftingSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: const Color(0xFFF5B841)
                                    .withValues(alpha: 0.45)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.emoji_events_rounded,
                                  color: Color(0xFFF5B841), size: 16),
                              const SizedBox(width: 6),
                              Text(
                                _formatCompact(_totalRoomGifting),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded,
                                  color: Colors.white70, size: 15),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_pkActive)
                  Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7F1D1D), Color(0xFF1E3A8A)],
                      ),
                      border: Border.all(
                          color: const Color(0xFFFACC15), width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _pkStarted
                              ? "PK LIVE • ${_pkRemainingSeconds ~/ 60}:${(_pkRemainingSeconds % 60).toString().padLeft(2, '0')}"
                              : "Tap + to Join PK Match",
                          style: const TextStyle(
                            color: Color(0xFFFACC15),
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                ClipOval(
                                    child: _avatarWidget(_pkLeftAvatar, 46)),
                                const SizedBox(height: 4),
                                Text(
                                  _pkLeftName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  "$_pkLeftScore",
                                  style: const TextStyle(
                                    color: Color(0xFFFACC15),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              "VS",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900),
                            ),
                            GestureDetector(
                              onTap: _joinPkOpponentSlot,
                              child: Column(
                                children: [
                                  _pkRightUserId == null
                                      ? Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white12,
                                            border: Border.all(
                                                color: const Color(0xFFFACC15),
                                                width: 2),
                                          ),
                                          child: const Icon(
                                            Icons.add_rounded,
                                            color: Color(0xFFFACC15),
                                            size: 28,
                                          ),
                                        )
                                      : ClipOval(
                                          child: _avatarWidget(
                                              _pkRightAvatar, 46)),
                                  const SizedBox(height: 4),
                                  Text(
                                    _pkRightName ?? "Join (+)",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    "$_pkRightScore",
                                    style: const TextStyle(
                                      color: Color(0xFFFACC15),
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      return ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: seatMaxH),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: c.maxWidth,
                            child: _buildSeatsGrid(design, seatMaxH),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 2, 82, 10),
                        itemCount: filteredMessages.length,
                        itemBuilder: (_, idx) {
                          final msg = filteredMessages[idx];
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                msg.isSystem
                                    ? msg.text
                                    : "${msg.sender}: ${msg.text}",
                                style: TextStyle(
                                  color: msg.isGift
                                      ? const Color(0xFFFFD56B)
                                      : (msg.isSystem
                                          ? const Color(0xFFD6A87C)
                                          : Colors.white),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      Positioned(
                        right: 10,
                        top: 0,
                        bottom: 6,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomRight,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_activeRedEnvelope != null)
                                GestureDetector(
                                  onTap: _openClaimRedEnvelopeDialog,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF991B1B),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: const Color(0xFFFFD56B),
                                          width: 1.5),
                                    ),
                                    child: Column(
                                      children: [
                                        const Icon(Icons.mail_rounded,
                                            color: Color(0xFFFFD56B),
                                            size: 28),
                                        if (_envelopeRemainingSec > 0)
                                          Text(
                                            "${_envelopeRemainingSec ~/ 60}:${(_envelopeRemainingSec % 60).toString().padLeft(2, '0')}",
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10),
                                          ),
                                        const Text(
                                          "Open >",
                                          style: TextStyle(
                                              color: Color(0xFFFFE58F),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              _luckyComboBadge(),
                              _rocketBadge(),
                              const SizedBox(height: 8),
                              _treasureButton(),
                              const SizedBox(height: 8),
                              _gamesButton(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: List.generate(3, (i) {
                      const labels = ["All", "Chat", "Gift"];
                      final sel = _chatFilterTab == i;
                      return GestureDetector(
                        onTap: () => setState(() => _chatFilterTab = i),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 24),
                          child: Column(
                            children: [
                              Text(
                                labels[i],
                                style: TextStyle(
                                  color: sel ? Colors.white : Colors.white54,
                                  fontWeight:
                                      sel ? FontWeight.w700 : FontWeight.w500,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                height: 2,
                                width: sel ? 18 : 0,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sentiment_satisfied_alt_rounded,
                                color: Colors.white70,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _chatCtrl,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                  decoration: const InputDecoration(
                                    hintText: "Say Something",
                                    hintStyle: TextStyle(
                                        color: Colors.white54, fontSize: 13),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                  onSubmitted: (txt) async {
                                    final clean = txt.trim();
                                    if (clean.isEmpty) return;
                                    _chatCtrl.clear();
                                    setState(() {
                                      _messages.add(RoomChatMsg(
                                          sender: _myUserName, text: clean));
                                    });
                                    await _trackChatSent();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _bottomCircleBtn(
                        _speakerOn
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        () => setState(() => _speakerOn = !_speakerOn),
                      ),
                      const SizedBox(width: 8),
                      _bottomCircleBtn(
                        _micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                        () => setState(() => _micOn = !_micOn),
                      ),
                      const SizedBox(width: 8),
                      _inboxButton(),
                      const SizedBox(width: 8),
                      _bottomCircleBtn(
                        Icons.grid_view_rounded,
                        _openRoomToolsSheet,
                      ),
                      const SizedBox(width: 8),
                      _giftBoxButton(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topCircleIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.32),
        ),
        child: Icon(icon, color: Colors.white70, size: 17),
      ),
    );
  }

  Widget _bottomCircleBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.38),
        ),
        child: Icon(icon, color: Colors.white70, size: 19),
      ),
    );
  }
}

class RoomRewardEventScreen extends StatefulWidget {
  final String roomId;

  const RoomRewardEventScreen({super.key, required this.roomId});

  @override
  State<RoomRewardEventScreen> createState() => _RoomRewardEventScreenState();
}

class _RoomRewardEventScreenState extends State<RoomRewardEventScreen> {
  final List<IntMap> _tiers = const [
    {'contrib': 3000000, 'reward': 150000},
    {'contrib': 6000000, 'reward': 300000},
    {'contrib': 10000000, 'reward': 500000},
    {'contrib': 14000000, 'reward': 700000},
    {'contrib': 20000000, 'reward': 1000000},
    {'contrib': 30000000, 'reward': 1500000},
    {'contrib': 40000000, 'reward': 2000000},
    {'contrib': 50000000, 'reward': 2500000},
    {'contrib': 60000000, 'reward': 3000000},
    {'contrib': 100000000, 'reward': 5000000},
    {'contrib': 200000000, 'reward': 10000000},
    {'contrib': 400000000, 'reward': 20000000},
  ];

  int _totalClaimed = 0;
  int _availableReward = 0;
  int _weekContribution = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final contrib = prefs.getInt('mochi_room_contrib_${widget.roomId}') ?? 0;
    final claimed =
        prefs.getInt('mochi_room_reward_claimed_${widget.roomId}') ?? 0;

    int unlocked = 0;
    for (final t in _tiers) {
      if (contrib >= t['contrib']!) {
        unlocked += t['reward']!;
      }
    }
    final available = max(0, unlocked - claimed);

    if (!mounted) return;
    setState(() {
      _weekContribution = contrib;
      _totalClaimed = claimed;
      _availableReward = available;
    });
  }

  Future<void> _claimAvailable() async {
    if (_availableReward <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final coins = prefs.getInt('saved_user_coins') ?? 0;
    final claimedNow = _availableReward;
    await prefs.setInt('saved_user_coins', coins + claimedNow);
    await prefs.setInt(
      'mochi_room_reward_claimed_${widget.roomId}',
      _totalClaimed + claimedNow,
    );
    await _loadStats();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Claimed $claimedNow coins!",
          style:
              const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFFFD56B),
      ),
    );
  }

  String _fmtShort(int val) {
    if (val >= 1000000) {
      final m = val / 1000000;
      return m == m.roundToDouble()
          ? "${m.toInt()}M"
          : "${m.toStringAsFixed(1)}M";
    }
    if (val >= 1000) {
      final k = val / 1000;
      return k == k.roundToDouble()
          ? "${k.toInt()}K"
          : "${k.toStringAsFixed(1)}K";
    }
    return "$val";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF140D07),
      appBar: AppBar(
        backgroundColor: const Color(0xFF23160B),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Room Reward Event",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _loadStats,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            _summaryBox("Total", "$_totalClaimed"),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _claimAvailable,
              child: _summaryBox("Available", "$_availableReward"),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF281A0E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFFD4A34A).withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  Text(
                    "$_weekContribution",
                    style: const TextStyle(
                      color: Color(0xFFFFD56B),
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    "This week Room Contribution",
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD4A34A), width: 1.5),
                color: const Color(0xFF2A1458),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    decoration: const BoxDecoration(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(14)),
                      gradient: LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Room contribution",
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          "Rewards",
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  ..._tiers.map(
                    (t) => Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 18),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                              color: Colors.white.withValues(alpha: 0.12)),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _fmtShort(t['contrib']!),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700),
                          ),
                          Row(
                            children: [
                              Text(
                                _fmtShort(t['reward']!),
                                style: const TextStyle(
                                  color: Color(0xFFFFD56B),
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFFBBF24),
                                size: 17,
                              ),
                            ],
                          ),
                        ],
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

  Widget _summaryBox(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF281A0E),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFD4A34A).withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFFFFD56B),
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.monetization_on_rounded,
                  color: Color(0xFFFBBF24), size: 22),
            ],
          ),
        ],
      ),
    );
  }
}

class TreasureScreen extends StatefulWidget {
  const TreasureScreen({super.key});

  @override
  State<TreasureScreen> createState() => _TreasureScreenState();
}

class _TreasureScreenState extends State<TreasureScreen> {
  Timer? _liveTicker;
  int _goldCoins = 0;
  int _staySeconds = 0;
  int _giftedTotalCoins = 0;
  int _roomChatCount = 0;
  int _micSeatSeconds = 0;
  Set<String> _claimedIds = <String>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
    _liveTicker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      final nextStay =
          (prefs.getInt('mochi_room_stay_seconds') ?? _staySeconds) + 1;
      await prefs.setInt('mochi_room_stay_seconds', nextStay);
      if (!mounted) return;
      setState(() {
        _staySeconds = nextStay;
        _goldCoins = prefs.getInt('saved_user_coins') ?? _goldCoins;
        _giftedTotalCoins =
            prefs.getInt('mochi_gifted_total_coins') ?? _giftedTotalCoins;
        _roomChatCount = prefs.getInt('mochi_room_chat_count') ?? _roomChatCount;
        _micSeatSeconds =
            prefs.getInt('mochi_mic_seat_seconds') ?? _micSeatSeconds;
      });
    });
  }

  @override
  void dispose() {
    _liveTicker?.cancel();
    super.dispose();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final rawClaimed = prefs.getString('mochi_treasure_claimed_tasks');
    final Set<String> parsedClaimed = <String>{};
    if (rawClaimed != null && rawClaimed.isNotEmpty) {
      try {
        for (final item in (jsonDecode(rawClaimed) as List)) {
          parsedClaimed.add(item.toString());
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _goldCoins = prefs.getInt('saved_user_coins') ?? 0;
      _staySeconds = prefs.getInt('mochi_room_stay_seconds') ?? 0;
      _giftedTotalCoins = prefs.getInt('mochi_gifted_total_coins') ?? 0;
      _roomChatCount = prefs.getInt('mochi_room_chat_count') ?? 0;
      _micSeatSeconds = prefs.getInt('mochi_mic_seat_seconds') ?? 0;
      _claimedIds = parsedClaimed;
      _loading = false;
    });
  }

  int _currentValueFor(_TreasureTaskMetric metric) {
    switch (metric) {
      case _TreasureTaskMetric.roomStaySeconds:
        return _staySeconds;
      case _TreasureTaskMetric.giftedCoins:
        return _giftedTotalCoins;
      case _TreasureTaskMetric.roomChats:
        return _roomChatCount;
      case _TreasureTaskMetric.micSeatSeconds:
        return _micSeatSeconds;
    }
  }

  String _formatMetricValue(_TreasureTaskMetric metric, int val) {
    switch (metric) {
      case _TreasureTaskMetric.roomStaySeconds:
      case _TreasureTaskMetric.micSeatSeconds:
        final mins = val ~/ 60;
        final secs = val % 60;
        return "${mins}m ${secs.toString().padLeft(2, '0')}s";
      case _TreasureTaskMetric.giftedCoins:
        if (val >= 1000000) {
          return "${(val / 1000000).toStringAsFixed(2)}M";
        }
        if (val >= 1000) {
          return "${(val / 1000).toStringAsFixed(1)}K";
        }
        return "$val";
      case _TreasureTaskMetric.roomChats:
        return "$val";
    }
  }

  String _formatMetricTarget(_TreasureTaskDef task) {
    switch (task.metric) {
      case _TreasureTaskMetric.roomStaySeconds:
      case _TreasureTaskMetric.micSeatSeconds:
        return "${task.target ~/ 60}m 00s";
      case _TreasureTaskMetric.giftedCoins:
        if (task.target >= 1000000) {
          final m = task.target / 1000000;
          return m == m.roundToDouble()
              ? "${m.toInt()}M"
              : "${m.toStringAsFixed(1)}M";
        }
        return "${task.target ~/ 1000}K";
      case _TreasureTaskMetric.roomChats:
        return "${task.target}";
    }
  }

  String _formatCoins(int coins) {
    return coins.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => "${m[1]},",
        );
  }

  Future<void> _claimTask(_TreasureTaskDef task) async {
    final current = _currentValueFor(task.metric);
    if (current < task.target || _claimedIds.contains(task.id)) return;

    final prefs = await SharedPreferences.getInstance();
    final nextCoins =
        (prefs.getInt('saved_user_coins') ?? _goldCoins) + task.rewardCoins;
    final nextClaimed = <String>{..._claimedIds, task.id};

    await prefs.setInt('saved_user_coins', nextCoins);
    await prefs.setString(
        'mochi_treasure_claimed_tasks', jsonEncode(nextClaimed.toList()));

    if (!mounted) return;
    setState(() {
      _goldCoins = nextCoins;
      _claimedIds = nextClaimed;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Claimed +${_formatCoins(task.rewardCoins)} Gold Coins!",
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
        ),
        backgroundColor: const Color(0xFFFFD56B),
      ),
    );
  }

  Widget _buildTreasureBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1A0B3B),
                Color(0xFF0E0824),
                Color(0xFF070512),
              ],
            ),
          ),
        ),
        Positioned(
          top: -90,
          left: -50,
          right: -50,
          height: 280,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF7C3AED).withValues(alpha: 0.34),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Image.asset(
          _kTreasureBgImage,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        IgnorePointer(
          child: Container(
            color: Colors.black.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stayMins = _staySeconds ~/ 60;
    final staySecs = _staySeconds % 60;

    return Scaffold(
      backgroundColor: const Color(0xFF090514),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildTreasureBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 12, 6),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Text(
                          "Treasure & Tasks",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFFFFE58F),
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: "Refresh",
                        icon: const Icon(Icons.refresh_rounded,
                            color: Color(0xFF38BDF8)),
                        onPressed: _loadProgress,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: const Color(0xFFFFD56B), width: 1.3),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.monetization_on_rounded,
                                color: Color(0xFFFBBF24), size: 17),
                            const SizedBox(width: 5),
                            Text(
                              _formatCoins(_goldCoins),
                              style: const TextStyle(
                                color: Color(0xFFFFE58F),
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF4C1D95).withValues(alpha: 0.85),
                          const Color(0xFF1E1B4B).withValues(alpha: 0.90),
                        ],
                      ),
                      border: Border.all(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
                          width: 1.4),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                            border: Border.all(
                                color: const Color(0xFF38BDF8), width: 1.5),
                          ),
                          child: const Icon(Icons.schedule_rounded,
                              color: Color(0xFF38BDF8), size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Live Room Stay Timer",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${stayMins}m ${staySecs.toString().padLeft(2, '0')}s • 12 Tasks Active",
                                style: const TextStyle(
                                  color: Color(0xFF7DD3FC),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF34D399)),
                          ),
                          child: const Text(
                            "LIVE",
                            style: TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFFFFD56B)),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 22),
                          itemCount: _kTreasureTasks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final task = _kTreasureTasks[idx];
                            final currentVal = _currentValueFor(task.metric);
                            final isClaimed = _claimedIds.contains(task.id);
                            final canClaim =
                                !isClaimed && currentVal >= task.target;
                            final progress =
                                (currentVal / task.target).clamp(0.0, 1.0);

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF140D29)
                                    .withValues(alpha: 0.86),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: canClaim
                                      ? const Color(0xFFFFD56B)
                                      : task.accentColor.withValues(alpha: 0.45),
                                  width: canClaim ? 1.8 : 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: task.accentColor
                                          .withValues(alpha: 0.16),
                                      border: Border.all(
                                        color: task.accentColor
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Icon(
                                      task.icon,
                                      color: task.accentColor,
                                      size: 23,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          task.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          task.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: isClaimed ? 1.0 : progress,
                                            minHeight: 6,
                                            backgroundColor: Colors.white12,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              isClaimed
                                                  ? const Color(0xFF34D399)
                                                  : task.accentColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              "${_formatMetricValue(task.metric, min(currentVal, task.target))} / ${_formatMetricTarget(task)}",
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.monetization_on_rounded,
                                                  color: Color(0xFFFBBF24),
                                                  size: 13,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  "+${_formatCoins(task.rewardCoins)}",
                                                  style: const TextStyle(
                                                    color: Color(0xFFFFE58F),
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isClaimed
                                          ? Colors.white12
                                          : (canClaim
                                              ? const Color(0xFFFBBF24)
                                              : Colors.white.withValues(alpha: 0.08)),
                                      foregroundColor: isClaimed
                                          ? const Color(0xFF6EE7B7)
                                          : (canClaim
                                              ? Colors.black
                                              : Colors.white54),
                                      minimumSize: const Size(74, 36),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed:
                                        canClaim ? () => _claimTask(task) : null,
                                    child: Text(
                                      isClaimed
                                          ? "Claimed"
                                          : (canClaim ? "Claim" : "In Progress"),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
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
        ],
      ),
    );
  }
}