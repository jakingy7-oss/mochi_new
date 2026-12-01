import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';
import 'moment_screen.dart';
import 'message_screen.dart';
import 'me_profile_screen.dart';
import 'voice_room_screen.dart';

typedef _EntryRow = Map<String, dynamic>;

class CountryChipItem {
  final String name;
  final String flag;
  const CountryChipItem({required this.name, required this.flag});
}

class VoiceRoomModel {
  final String roomId;
  final String ownerId;
  final String hostName;
  final String roomName;
  final String countryFlag;
  final String countryName;
  final String? coverImagePath;
  final int onlineCount;

  VoiceRoomModel({
    required this.roomId,
    required this.ownerId,
    required this.hostName,
    required this.roomName,
    required this.countryFlag,
    required this.countryName,
    this.coverImagePath,
    this.onlineCount = 1,
  });

  _EntryRow toJson() => {
        'roomId': roomId,
        'ownerId': ownerId,
        'hostName': hostName,
        'roomName': roomName,
        'countryFlag': countryFlag,
        'countryName': countryName,
        'coverImagePath': coverImagePath,
        'onlineCount': onlineCount,
      };

  factory VoiceRoomModel.fromJson(_EntryRow json) => VoiceRoomModel(
        roomId: (json['roomId'] ?? '').toString(),
        ownerId: (json['ownerId'] ?? '').toString(),
        hostName: (json['hostName'] ?? 'Host').toString(),
        roomName: (json['roomName'] ?? 'Voice Room').toString(),
        countryFlag: (json['countryFlag'] ?? '🌍').toString(),
        countryName: (json['countryName'] ?? 'Pakistan').toString(),
        coverImagePath: json['coverImagePath']?.toString(),
        onlineCount: (json['onlineCount'] as int?) ?? 1,
      );
}

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  static const String _kRecentRoomsPrefsKey = 'mochi_mine_recently_rooms_v1';
  static const String _kCpPrefsKey = 'mochi_cp_entries_v1';
  static const String _kFamilyPrefsKey = 'mochi_family_entries_v1';

  int _bottomNavIndex = 0;
  int _topTabIndex = 1;
  int _mineSubTabIndex = 0;
  String _selectedCountry = 'ALL';

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  String _currentUserName = 'Mochi User';
  String _currentUserId = 'Mochi User';
  String _defaultCountry = 'Pakistan';

  final List<VoiceRoomModel> _allRooms = [];
  final List<VoiceRoomModel> _recentlyVisitedRooms = [];
  VoiceRoomModel? _myActiveRoom;

  final List<CountryChipItem> _countries = const [
    CountryChipItem(name: 'ALL', flag: '👑'),
    CountryChipItem(name: 'Pakistan', flag: '🇵🇰'),
    CountryChipItem(name: 'Philippines', flag: '🇵🇭'),
    CountryChipItem(name: 'Nigeria', flag: '🇳🇬'),
    CountryChipItem(name: 'India', flag: '🇮🇳'),
    CountryChipItem(name: 'UAE', flag: '🇦🇪'),
  ];

  List<CountryChipItem> get _selectableCountries =>
      _countries.where((c) => c.name != 'ALL').toList();

  @override
  void initState() {
    super.initState();
    _initUserAndRecentRooms();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initUserAndRecentRooms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_created_permanent_room');
    await prefs.remove('perm_room_name');
    await prefs.remove('perm_room_country');
    await prefs.remove('perm_room_image');

    final savedName = prefs.getString('saved_name') ?? 'Mochi User';
    final savedCountry = prefs.getString('saved_country') ?? 'Pakistan';
    final savedId = prefs.getString('saved_user_id');

    final loadedRecent = await _loadRecentRoomsFromPrefs();

    if (!mounted) return;
    setState(() {
      _currentUserName = savedName;
      _currentUserId =
          (savedId != null && savedId.isNotEmpty) ? savedId : savedName;
      _defaultCountry = _selectableCountries.any(
        (c) => c.name.toLowerCase() == savedCountry.toLowerCase(),
      )
          ? _selectableCountries
              .firstWhere(
                (c) => c.name.toLowerCase() == savedCountry.toLowerCase(),
              )
              .name
          : 'Pakistan';

      _recentlyVisitedRooms
        ..clear()
        ..addAll(loadedRecent);

      for (final r in loadedRecent) {
        if (r.ownerId == _currentUserId && _myActiveRoom == null) {
          _myActiveRoom = r;
          if (!_allRooms.any((x) => x.roomId == r.roomId)) {
            _allRooms.insert(0, r);
          }
        }
      }
    });
  }

  Future<List<VoiceRoomModel>> _loadRecentRoomsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRecentRoomsPrefsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => VoiceRoomModel.fromJson(_EntryRow.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _recordRoomInRecently(VoiceRoomModel room) async {
    setState(() {
      _recentlyVisitedRooms.removeWhere((r) => r.roomId == room.roomId);
      _recentlyVisitedRooms.insert(0, room);
      if (_recentlyVisitedRooms.length > 30) {
        _recentlyVisitedRooms.removeRange(30, _recentlyVisitedRooms.length);
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kRecentRoomsPrefsKey,
      jsonEncode(_recentlyVisitedRooms.map((e) => e.toJson()).toList()),
    );
  }

  String _getFlagForCountry(String countryName) {
    for (final c in _countries) {
      if (c.name.toLowerCase() == countryName.toLowerCase()) {
        return c.flag;
      }
    }
    return '🌍';
  }

  void _handleCreateRoomAction() {
    if (_myActiveRoom != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Ek user sirf 1 room bana sakta hai. Aapka room '${_myActiveRoom!.roomName}' open ho raha hai.",
          ),
        ),
      );
      _openVoiceRoom(_myActiveRoom!);
      return;
    }

    final TextEditingController roomNameController = TextEditingController();
    final TextEditingController hostNameController =
        TextEditingController(text: _currentUserName);
    String? pickedImagePath;
    String chosenCountry = _defaultCountry;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF150D38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: MochiTheme.neonPurple, width: 2),
              ),
              title: const Text(
                "Create Voice Room",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MochiTheme.goldTop,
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
                        final file = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (file != null) {
                          setDialogState(() {
                            pickedImagePath = file.path;
                          });
                        }
                      },
                      child: Container(
                        width: 105,
                        height: 105,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0922),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: MochiTheme.goldTop,
                            width: 2,
                          ),
                          image: pickedImagePath != null
                              ? DecorationImage(
                                  image: kIsWeb
                                      ? NetworkImage(pickedImagePath!)
                                      : FileImage(File(pickedImagePath!))
                                          as ImageProvider,
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: pickedImagePath == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_rounded,
                                    color: MochiTheme.neonPurple,
                                    size: 34,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "Room Cover",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: hostNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: "Host Name",
                        labelStyle: const TextStyle(color: MochiTheme.goldTop),
                        hintText: "Enter host name (e.g. Ali, Usman)...",
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.45),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0A0922),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: MochiTheme.neonPurple,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: roomNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: "Room Name",
                        labelStyle: const TextStyle(color: MochiTheme.goldTop),
                        hintText: "Enter your room name...",
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.45),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0A0922),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: MochiTheme.neonPurple,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0922),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: MochiTheme.goldTop.withOpacity(0.75),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: chosenCountry,
                          dropdownColor: const Color(0xFF150D38),
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: MochiTheme.goldTop,
                          ),
                          items: _selectableCountries.map((country) {
                            return DropdownMenuItem<String>(
                              value: country.name,
                              child: Row(
                                children: [
                                  Text(
                                    country.flag,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    country.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                chosenCountry = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actionsAlignment: MainAxisAlignment.spaceEvenly,
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MochiTheme.neonPurple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    final rName = roomNameController.text.trim();
                    final hName = hostNameController.text.trim().isEmpty
                        ? _currentUserName
                        : hostNameController.text.trim();
                    if (rName.isEmpty) return;

                    final newRoom = VoiceRoomModel(
                      roomId: 'room_$_currentUserId',
                      ownerId: _currentUserId,
                      hostName: hName,
                      roomName: rName,
                      countryFlag: _getFlagForCountry(chosenCountry),
                      countryName: chosenCountry,
                      coverImagePath: pickedImagePath,
                      onlineCount: 1,
                    );

                    setState(() {
                      _myActiveRoom = newRoom;
                      _allRooms.removeWhere((r) => r.ownerId == _currentUserId);
                      _allRooms.insert(0, newRoom);
                    });

                    Navigator.pop(dialogContext);
                    _openVoiceRoom(newRoom);
                  },
                  child: const Text(
                    "Start Room",
                    style: TextStyle(
                      color: Colors.white,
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

  void _closeMyActiveRoom() {
    if (_myActiveRoom == null) return;
    setState(() {
      _allRooms.removeWhere((r) => r.roomId == _myActiveRoom!.roomId);
      _myActiveRoom = null;
    });
  }

  Future<void> _openVoiceRoom(VoiceRoomModel room) async {
    if (!mounted) return;
    await _recordRoomInRecently(room);
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VoiceRoomScreen(
          roomId: room.ownerId.isNotEmpty ? room.ownerId : room.roomId,
          roomName: room.roomName,
          roomAvatarPath: room.coverImagePath,
          ownerId: room.ownerId,
          ownerName: room.hostName,
          ownerAvatarPath: room.coverImagePath,
          initialAnnouncement:
              "Welcome everyone! Let's chat and have fun together.",
        ),
      ),
    );

    await _recordRoomInRecently(room);
  }

  void _openCpScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const _BlackGoldLeaderboardScreen(
          title: "CP",
          storageKey: _kCpPrefsKey,
          emptyMessage: "Abhi kisi user ne CP nahi lagaya.",
        ),
      ),
    );
  }

  void _openFamilyScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const _BlackGoldLeaderboardScreen(
          title: "Family",
          storageKey: _kFamilyPrefsKey,
          emptyMessage: "Abhi koi family list data mojood nahi hai.",
        ),
      ),
    );
  }

  void _openRankScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _MultiCategoryRankScreen(
          activeRooms: _allRooms,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: _buildCurrentFooterPage(),
      ),
      bottomNavigationBar: _buildFooterNavigation(),
    );
  }

  Widget _buildCurrentFooterPage() {
    switch (_bottomNavIndex) {
      case 0:
        return _buildHomeSection();
      case 1:
        return const MomentScreen();
      case 2:
        return const MessageScreen();
      case 3:
        return const MeProfileScreen();
      default:
        return _buildHomeSection();
    }
  }

  Widget _buildHomeSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 14, 8),
          child: _isSearching
              ? Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF150D38),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: MochiTheme.neonPurple),
                        ),
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: "Search room or host name...",
                            hintStyle: TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _isSearching = false;
                          _searchController.clear();
                        });
                      },
                    ),
                  ],
                )
              : Row(
                  children: [
                    _buildTopTab("Mine", 0),
                    const SizedBox(width: 24),
                    _buildTopTab("Popular", 1),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => setState(() => _isSearching = true),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.12),
                          border: Border.all(
                            color: MochiTheme.neonPurple.withOpacity(0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _handleCreateRoomAction,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              MochiTheme.neonPurple,
                              MochiTheme.neonBlue,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: MochiTheme.neonPurple.withOpacity(0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.mic_rounded,
                          color: MochiTheme.goldTop,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        Expanded(
          child: _topTabIndex == 0 ? _buildMinePage() : _buildPopularPage(),
        ),
      ],
    );
  }

  Widget _buildMinePage() {
    final List<VoiceRoomModel> mineRooms = _mineSubTabIndex == 0
        ? _recentlyVisitedRooms
        : const <VoiceRoomModel>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _myActiveRoom == null
                ? _handleCreateRoomAction
                : () => _openVoiceRoom(_myActiveRoom!),
            child: Container(
              height: 138,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF231454), Color(0xFF100B2C)],
                ),
                border: Border.all(color: MochiTheme.goldTop, width: 2.2),
                boxShadow: [
                  BoxShadow(
                    color: MochiTheme.neonPurple.withOpacity(0.45),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: _myActiveRoom == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: MochiTheme.neonPurple.withOpacity(0.25),
                              border: Border.all(color: MochiTheme.goldTop),
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: MochiTheme.goldTop,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Create Your Voice Room",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "1 user = 1 room • Choose any country",
                            style: TextStyle(
                              color: MochiTheme.goldTop.withOpacity(0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: MochiTheme.goldTop,
                                width: 2,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: _myActiveRoom!.coverImagePath != null
                                  ? (kIsWeb
                                      ? Image.network(
                                          _myActiveRoom!.coverImagePath!,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(_myActiveRoom!.coverImagePath!),
                                          fit: BoxFit.cover,
                                        ))
                                  : Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            MochiTheme.neonPurple,
                                            MochiTheme.neonBlue,
                                          ],
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.mic_rounded,
                                        color: Colors.white,
                                        size: 42,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MochiTheme.goldTop,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        "HOST: ${_myActiveRoom!.hostName.toUpperCase()}",
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    GestureDetector(
                                      onTap: _closeMyActiveRoom,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.redAccent
                                              .withOpacity(0.25),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                        child: const Text(
                                          "Close",
                                          style: TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _myActiveRoom!.roomName.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      _myActiveRoom!.countryFlag,
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _myActiveRoom!.countryName,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.8),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const Spacer(),
                                    const Icon(
                                      Icons.local_fire_department_rounded,
                                      color: Colors.orangeAccent,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      "${_myActiveRoom!.onlineCount}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildMineSubTab("Recently", 0),
              const SizedBox(width: 26),
              _buildMineSubTab("Follow", 1),
              const SizedBox(width: 26),
              _buildMineSubTab("Joined", 2),
            ],
          ),
          const SizedBox(height: 16),
          if (mineRooms.isEmpty) ...[
            const SizedBox(height: 36),
            Icon(
              Icons.meeting_room_outlined,
              size: 56,
              color: Colors.white.withOpacity(0.22),
            ),
            const SizedBox(height: 10),
            Text(
              _mineSubTabIndex == 0
                  ? "No recently visited rooms yet"
                  : (_mineSubTabIndex == 1
                      ? "No followed rooms yet"
                      : "No joined rooms yet"),
              style: TextStyle(
                color: Colors.white.withOpacity(0.55),
                fontSize: 14,
              ),
            ),
          ] else
            ...mineRooms.map(
              (room) => GestureDetector(
                onTap: () => _openVoiceRoom(room),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF150D38).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: MochiTheme.goldTop.withOpacity(0.75),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: room.coverImagePath != null
                            ? (kIsWeb
                                ? Image.network(
                                    room.coverImagePath!,
                                    width: 54,
                                    height: 54,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(room.coverImagePath!),
                                    width: 54,
                                    height: 54,
                                    fit: BoxFit.cover,
                                  ))
                            : Container(
                                width: 54,
                                height: 54,
                                color: const Color(0xFF231454),
                                child: const Icon(
                                  Icons.mic_rounded,
                                  color: MochiTheme.goldTop,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room.roomName.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              "${room.countryFlag} ${room.countryName} • Host: ${room.hostName}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: MochiTheme.goldTop,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMineSubTab(String title, int index) {
    final isSelected = _mineSubTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _mineSubTabIndex = index),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isSelected
                  ? MochiTheme.goldTop
                  : Colors.white.withOpacity(0.65),
              fontSize: 16,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          if (isSelected)
            Container(
              width: 28,
              height: 2.5,
              decoration: BoxDecoration(
                color: MochiTheme.goldTop,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPopularPage() {
    final filteredRooms = _allRooms.where((room) {
      final matchesCountry = _selectedCountry == 'ALL' ||
          room.countryName.toLowerCase() == _selectedCountry.toLowerCase();
      final q = _searchController.text.toLowerCase();
      final matchesSearch = q.isEmpty ||
          room.roomName.toLowerCase().contains(q) ||
          room.hostName.toLowerCase().contains(q);
      return matchesCountry && matchesSearch;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            height: 135,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: const Color(0xFF150D38).withOpacity(0.75),
              border: Border.all(color: MochiTheme.goldTop, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: MochiTheme.neonPurple.withOpacity(0.4),
                  blurRadius: 14,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/home_banner.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.panorama_outlined,
                          color: MochiTheme.goldTop.withOpacity(0.5),
                          size: 34,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Banner Space (assets/images/home_banner.png)",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.35),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _countries.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final country = _countries[index];
                final isSelected = _selectedCountry == country.name;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCountry = country.name),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [
                                MochiTheme.goldTop,
                                MochiTheme.goldBottom,
                              ],
                            )
                          : null,
                      color: isSelected
                          ? null
                          : const Color(0xFF150D38).withOpacity(0.85),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : MochiTheme.neonPurple.withOpacity(0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          country.flag,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          country.name,
                          style: TextStyle(
                            color: isSelected ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: "CP",
                  imagePath: "assets/images/cp_card.png",
                  fallbackIcon: Icons.favorite_rounded,
                  glowColor: MochiTheme.neonPink,
                  onTap: _openCpScreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFeatureCard(
                  title: "Family",
                  imagePath: "assets/images/family_card.png",
                  fallbackIcon: Icons.castle_rounded,
                  glowColor: MochiTheme.neonPurple,
                  onTap: _openFamilyScreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFeatureCard(
                  title: "Rank",
                  imagePath: "assets/images/rank_card.png",
                  fallbackIcon: Icons.emoji_events_rounded,
                  glowColor: MochiTheme.goldTop,
                  onTap: _openRankScreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          filteredRooms.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 45),
                  child: Column(
                    children: [
                      Icon(
                        Icons.meeting_room_outlined,
                        size: 55,
                        color: Colors.white.withOpacity(0.25),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _selectedCountry == 'ALL'
                            ? "No active rooms right now"
                            : "No active rooms in $_selectedCountry",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _handleCreateRoomAction,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: const LinearGradient(
                              colors: [
                                MochiTheme.neonPurple,
                                MochiTheme.neonBlue,
                              ],
                            ),
                            border: Border.all(
                              color: MochiTheme.goldTop,
                              width: 1.5,
                            ),
                          ),
                          child: const Text(
                            "+ Create Room",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredRooms.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.84,
                  ),
                  itemBuilder: (context, index) {
                    return _buildSquareRoomCard(filteredRooms[index]);
                  },
                ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildTopTab(String title, int index) {
    final isSelected = _topTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _topTabIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isSelected
                  ? MochiTheme.goldTop
                  : Colors.white.withOpacity(0.75),
              fontSize: isSelected ? 21 : 17,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
          if (isSelected)
            Container(
              margin: const EdgeInsets.only(top: 3),
              width: 22,
              height: 3,
              decoration: BoxDecoration(
                color: MochiTheme.goldTop,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String imagePath,
    required IconData fallbackIcon,
    required Color glowColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 105,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0xFF150D38),
          border: Border.all(
            color: MochiTheme.goldTop.withOpacity(0.85),
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(color: glowColor.withOpacity(0.35), blurRadius: 10),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        glowColor.withOpacity(0.45),
                        const Color(0xFF0A0922),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Icon(fallbackIcon, color: Colors.white, size: 38),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.85),
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: MochiTheme.goldTop,
                        ),
                        child: const Icon(
                          Icons.chevron_right,
                          size: 14,
                          color: Colors.black,
                        ),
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

  Widget _buildSquareRoomCard(VoiceRoomModel room) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openVoiceRoom(room),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF150D38),
                border: Border.all(color: MochiTheme.goldTop, width: 2.2),
                boxShadow: [
                  BoxShadow(
                    color: MochiTheme.neonPurple.withOpacity(0.45),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    room.coverImagePath != null
                        ? (kIsWeb
                            ? Image.network(
                                room.coverImagePath!,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                File(room.coverImagePath!),
                                fit: BoxFit.cover,
                              ))
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  MochiTheme.neonPurple,
                                  MochiTheme.neonBlue,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.mic_rounded,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: MochiTheme.goldTop.withOpacity(0.6),
                          ),
                        ),
                        child: Text(
                          room.hostName,
                          style: const TextStyle(
                            color: MochiTheme.goldTop,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: Colors.orangeAccent,
                              size: 15,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              "${room.onlineCount}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(room.countryFlag, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  room.roomName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooterNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0922),
        border: Border(
          top: BorderSide(
            color: MochiTheme.goldTop.withOpacity(0.6),
            width: 1.2,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _bottomNavIndex,
        onTap: (index) => setState(() => _bottomNavIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF0A0922),
        selectedItemColor: MochiTheme.goldTop,
        unselectedItemColor: Colors.white60,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore_rounded),
            label: "Moment",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            activeIcon: Icon(Icons.chat_bubble_rounded),
            label: "Message",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sentiment_satisfied_alt_outlined),
            activeIcon: Icon(Icons.sentiment_satisfied_alt_rounded),
            label: "Me",
          ),
        ],
      ),
    );
  }
}

class _BlackGoldLeaderboardScreen extends StatefulWidget {
  final String title;
  final String storageKey;
  final String emptyMessage;

  const _BlackGoldLeaderboardScreen({
    required this.title,
    required this.storageKey,
    required this.emptyMessage,
  });

  @override
  State<_BlackGoldLeaderboardScreen> createState() =>
      _BlackGoldLeaderboardScreenState();
}

class _BlackGoldLeaderboardScreenState
    extends State<_BlackGoldLeaderboardScreen> {
  int _tabIndex = 0;
  List<_EntryRow> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final suffix = _tabIndex == 0 ? 'weekly' : 'monthly';
    final raw = prefs.getString('${widget.storageKey}_$suffix') ??
        prefs.getString(widget.storageKey);

    List<_EntryRow> parsed = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        parsed = (jsonDecode(raw) as List)
            .map((e) => _EntryRow.from(e as Map))
            .toList();
      } catch (_) {}
    }

    parsed.sort((a, b) =>
        ((b['score'] ?? 0) as int).compareTo((a['score'] ?? 0) as int));

    if (!mounted) return;
    setState(() {
      _entries = parsed;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0B08),
        foregroundColor: const Color(0xFFFFD56B),
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFF16120D),
                borderRadius: BorderRadius.circular(22),
                border:
                    Border.all(color: const Color(0xFFD4A34A).withOpacity(0.65)),
              ),
              child: Row(
                children: [
                  _pillTab("Weekly List", 0),
                  _pillTab("Monthly List", 1),
                ],
              ),
            ),
          ),
          Expanded(
            child: _PodiumLeaderboardBody(
              loading: _loading,
              entries: _entries,
              emptyMessage: widget.emptyMessage,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillTab(String label, int idx) {
    final active = _tabIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _tabIndex = idx);
          _loadData();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: active
                ? const LinearGradient(
                    colors: [Color(0xFFFFE082), Color(0xFFB45309)],
                  )
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.black : Colors.white70,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _MultiCategoryRankScreen extends StatefulWidget {
  final List<VoiceRoomModel> activeRooms;

  const _MultiCategoryRankScreen({required this.activeRooms});

  @override
  State<_MultiCategoryRankScreen> createState() =>
      _MultiCategoryRankScreenState();
}

class _MultiCategoryRankScreenState extends State<_MultiCategoryRankScreen> {
  static const List<String> _categories = ['Wealth', 'Charm', 'Game', 'Room'];
  int _selectedCategory = 0;
  int _periodIndex = 0;
  List<_EntryRow> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategoryEntries();
  }

  Future<void> _loadCategoryEntries() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final catKey = _categories[_selectedCategory].toLowerCase();
    final periodKey = _periodIndex == 0
        ? 'daily'
        : (_periodIndex == 1 ? 'weekly' : 'monthly');
    final raw = prefs.getString('mochi_rank_${catKey}_$periodKey');

    List<_EntryRow> parsed = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        parsed = (jsonDecode(raw) as List)
            .map((e) => _EntryRow.from(e as Map))
            .toList();
      } catch (_) {}
    } else if (_selectedCategory == 3) {
      parsed = widget.activeRooms
          .map((r) => <_EntryRow>[
                {
                  'userName': r.roomName,
                  'avatarPath': r.coverImagePath ?? '',
                  'score': r.onlineCount,
                }
              ].first)
          .toList();
    }

    parsed.sort((a, b) =>
        ((b['score'] ?? 0) as int).compareTo((a['score'] ?? 0) as int));

    if (!mounted) return;
    setState(() {
      _entries = parsed;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0B08),
        foregroundColor: const Color(0xFFFFD56B),
        title: const Text(
          "Ranking",
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: List.generate(_categories.length, (i) {
                final active = _selectedCategory == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = i);
                      _loadCategoryEntries();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: active
                            ? const LinearGradient(
                                colors: [Color(0xFFFFE082), Color(0xFFB45309)],
                              )
                            : null,
                        color: active ? null : const Color(0xFF16120D),
                        border: Border.all(
                          color: active
                              ? const Color(0xFFFFE58F)
                              : const Color(0xFFD4A34A).withOpacity(0.45),
                        ),
                      ),
                      child: Text(
                        _categories[i],
                        style: TextStyle(
                          color: active ? Colors.black : Colors.white70,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Row(
              children: List.generate(3, (i) {
                const labels = ['Daily', 'Weekly', 'Monthly'];
                final active = _periodIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _periodIndex = i);
                      _loadCategoryEntries();
                    },
                    child: Column(
                      children: [
                        Text(
                          labels[i],
                          style: TextStyle(
                            color: active
                                ? const Color(0xFFFFD56B)
                                : Colors.white54,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 2.5,
                          width: 36,
                          color: active
                              ? const Color(0xFFFFD56B)
                              : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: _PodiumLeaderboardBody(
              loading: _loading,
              entries: _entries,
              emptyMessage:
                  "Abhi ${_categories[_selectedCategory]} ka koi record nahi hai.",
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumLeaderboardBody extends StatelessWidget {
  final bool loading;
  final List<_EntryRow> entries;
  final String emptyMessage;

  const _PodiumLeaderboardBody({
    required this.loading,
    required this.entries,
    required this.emptyMessage,
  });

  String _formatScore(int v) {
    if (v >= 1000000) return "${(v / 1000000).toStringAsFixed(2)}M";
    if (v >= 1000) return "${(v / 1000).toStringAsFixed(1)}K";
    return "$v";
  }

  Widget _avatarWidget(String? path, double size) {
    if (path == null || path.trim().isEmpty) {
      return Container(
        width: size,
        height: size,
        color: const Color(0xFF1B150E),
        alignment: Alignment.center,
        child: Icon(
          Icons.person_rounded,
          color: const Color(0xFFD4A34A),
          size: size * 0.55,
        ),
      );
    }
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.person_rounded,
          color: const Color(0xFFD4A34A),
          size: size * 0.55,
        ),
      );
    }
    if (path.startsWith('http') || kIsWeb) {
      return Image.network(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.person_rounded,
          color: const Color(0xFFD4A34A),
          size: size * 0.55,
        ),
      );
    }
    return Image.file(
      File(path),
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Icon(
        Icons.person_rounded,
        color: const Color(0xFFD4A34A),
        size: size * 0.55,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFFD56B)),
      );
    }

    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 13.5),
          ),
        ),
      );
    }

    final first = entries.isNotEmpty ? entries[0] : null;
    final second = entries.length > 1 ? entries[1] : null;
    final third = entries.length > 2 ? entries[2] : null;
    final rest = entries.length > 3 ? entries.sublist(3) : <_EntryRow>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: second != null
                  ? _podiumSlot(second, rank: 2, avatarSize: 56)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: first != null
                  ? _podiumSlot(first, rank: 1, avatarSize: 68)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: third != null
                  ? _podiumSlot(third, rank: 3, avatarSize: 56)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 18),
        ...List.generate(rest.length, (i) {
          final item = rest[i];
          final rank = i + 4;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF14110E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFD4A34A).withOpacity(0.55),
              ),
            ),
            child: Row(
              children: [
                Text(
                  "$rank",
                  style: const TextStyle(
                    color: Color(0xFFFFD56B),
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 12),
                ClipOval(
                  child: _avatarWidget(
                    (item['avatarPath'] ?? '').toString(),
                    42,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    (item['userName'] ?? 'User').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  _formatScore((item['score'] ?? 0) as int),
                  style: const TextStyle(
                    color: Color(0xFFFFD56B),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _podiumSlot(
    _EntryRow item, {
    required int rank,
    required double avatarSize,
  }) {
    final name = (item['userName'] ?? 'User').toString();
    final partner = (item['partnerName'] ?? '').toString();
    final score = (item['score'] ?? 0) as int;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF14110E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: rank == 1
              ? const Color(0xFFFFD56B)
              : const Color(0xFFD4A34A).withOpacity(0.6),
          width: rank == 1 ? 2 : 1.3,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFD4A34A).withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "#$rank",
              style: const TextStyle(
                color: Color(0xFFFFD56B),
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD56B), width: 1.8),
            ),
            child: ClipOval(
              child: _avatarWidget(
                (item['avatarPath'] ?? '').toString(),
                avatarSize,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            partner.isNotEmpty ? "$name & $partner" : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatScore(score),
            style: const TextStyle(
              color: Color(0xFFFFD56B),
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}