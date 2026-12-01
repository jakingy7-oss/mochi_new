import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';

class MomentPostModel {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorDpPath;
  final String timeString;
  final String caption;
  final List<String> imagePaths;
  int likesCount;
  bool isLiked;
  final List<String> comments;

  MomentPostModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorDpPath,
    required this.timeString,
    required this.caption,
    required this.imagePaths,
    this.likesCount = 0,
    this.isLiked = false,
    List<String>? comments,
  }) : comments = comments ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'authorDpPath': authorDpPath,
        'timeString': timeString,
        'caption': caption,
        'imagePaths': imagePaths,
        'likesCount': likesCount,
        'isLiked': isLiked,
        'comments': comments,
      };

  factory MomentPostModel.fromJson(Map<String, dynamic> json) {
    return MomentPostModel(
      id: json['id'] ?? '',
      authorId: json['authorId'] ?? json['authorName'] ?? 'user_default',
      authorName: json['authorName'] ?? 'Mochi User',
      authorDpPath: json['authorDpPath'],
      timeString: json['timeString'] ?? '',
      caption: json['caption'] ?? '',
      imagePaths: List<String>.from(json['imagePaths'] ?? []),
      likesCount: json['likesCount'] ?? 0,
      isLiked: json['isLiked'] ?? false,
      comments: List<String>.from(json['comments'] ?? []),
    );
  }
}

class MomentScreen extends StatefulWidget {
  const MomentScreen({super.key});

  @override
  State<MomentScreen> createState() => _MomentScreenState();
}

class _MomentScreenState extends State<MomentScreen> {
  // 0: Latest, 1: Hot, 2: Following
  int _selectedTabIndex = 0;

  String _currentUserId = "current_user";
  String _currentUserName = "Mochi User";
  String? _currentUserDpPath;

  // Permanent list of all uploaded posts (never deleted unless user deletes them)
  List<MomentPostModel> _posts = [];

  // Set of authorIds that the current user has followed
  Set<String> _followedUserIds = {};

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedName = prefs.getString('saved_name') ?? "Mochi User";
    final savedDp = prefs.getString('saved_dp_path');
    final savedUserId =
        prefs.getString('saved_user_id') ?? savedName.toLowerCase().trim();

    // Load permanent posts
    final String? postsJsonString = prefs.getString('permanent_moment_posts');
    List<MomentPostModel> loadedPosts = [];
    if (postsJsonString != null && postsJsonString.isNotEmpty) {
      final List<dynamic> decodedList = jsonDecode(postsJsonString);
      loadedPosts = decodedList
          .map((item) => MomentPostModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    // Load followed users list
    final List<String> savedFollowed =
        prefs.getStringList('followed_moment_users') ?? [];

    if (!mounted) return;
    setState(() {
      _currentUserId = savedUserId;
      _currentUserName = savedName;
      _currentUserDpPath = savedDp;
      _posts = loadedPosts;
      _followedUserIds = savedFollowed.toSet();
    });
  }

  // Save posts permanently to local storage
  Future<void> _savePostsPermanently() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(_posts.map((post) => post.toJson()).toList());
    await prefs.setString('permanent_moment_posts', encoded);
  }

  // Save followed users list permanently
  Future<void> _saveFollowedUsersPermanently() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'followed_moment_users',
      _followedUserIds.toList(),
    );
  }

  void _toggleFollowUser(String authorId, String authorName) {
    setState(() {
      if (_followedUserIds.contains(authorId)) {
        _followedUserIds.remove(authorId);
      } else {
        _followedUserIds.add(authorId);
      }
    });
    _saveFollowedUsersPermanently();
  }

  void _openCreatePostSheet() {
    final TextEditingController captionController = TextEditingController();
    final List<String> selectedImages = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF150D38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: MochiTheme.neonPurple, width: 1.5),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Create Moment",
                        style: TextStyle(
                          color: MochiTheme.goldTop,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: captionController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: "Share what's on your mind...",
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.45),
                      ),
                      filled: true,
                      fillColor: const Color(0xFF0A0922),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: MochiTheme.neonPurple,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 92,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        GestureDetector(
                          onTap: () async {
                            final picker = ImagePicker();
                            final List<XFile> pickedFiles =
                                await picker.pickMultiImage();
                            if (pickedFiles.isNotEmpty) {
                              setSheetState(() {
                                for (final file in pickedFiles) {
                                  selectedImages.add(file.path);
                                }
                              });
                            }
                          },
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A0922),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: MochiTheme.goldTop.withOpacity(0.75),
                                width: 1.5,
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_rounded,
                                  color: MochiTheme.goldTop,
                                  size: 32,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  "Add Photo",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ...selectedImages.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final path = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: SizedBox(
                                    width: 90,
                                    height: 90,
                                    child: kIsWeb
                                        ? Image.network(path, fit: BoxFit.cover)
                                        : Image.file(
                                            File(path),
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () {
                                      setSheetState(() {
                                        selectedImages.removeAt(idx);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.black87,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      final captionText = captionController.text.trim();
                      if (captionText.isEmpty && selectedImages.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Please add a photo or write something to post.",
                            ),
                            backgroundColor: MochiTheme.neonPink,
                          ),
                        );
                        return;
                      }

                      final now = DateTime.now();
                      final formattedTime =
                          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";

                      setState(() {
                        _posts.insert(
                          0,
                          MomentPostModel(
                            id: DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            authorId: _currentUserId,
                            authorName: _currentUserName,
                            authorDpPath: _currentUserDpPath,
                            timeString: formattedTime,
                            caption: captionText,
                            imagePaths: List<String>.from(selectedImages),
                          ),
                        );
                      });

                      await _savePostsPermanently();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Container(
                      height: 50,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: const LinearGradient(
                          colors: [MochiTheme.neonPurple, MochiTheme.neonBlue],
                        ),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.5),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: MochiTheme.neonPurple.withOpacity(0.5),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "Post Moment",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openCommentsSheet(MomentPostModel post) {
    final TextEditingController commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF150D38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Comments (${post.comments.length})",
                    style: const TextStyle(
                      color: MochiTheme.goldTop,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (post.comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        "No comments yet. Be the first to comment!",
                        style: TextStyle(color: Colors.white.withOpacity(0.5)),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: post.comments.length,
                        itemBuilder: (context, idx) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              "• ${post.comments[idx]}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Write a comment...",
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.45),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF0A0922),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: MochiTheme.goldTop,
                        ),
                        onPressed: () async {
                          final text = commentController.text.trim();
                          if (text.isEmpty) return;
                          setState(() {
                            post.comments.add("$_currentUserName: $text");
                          });
                          await _savePostsPermanently();
                          setSheetState(() {});
                          commentController.clear();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Filter posts based on Latest / Hot / Following tabs
    final List<MomentPostModel> visiblePosts = _posts.where((post) {
      if (_selectedTabIndex == 2) {
        // Following tab shows ONLY posts from users the current user has followed
        return _followedUserIds.contains(post.authorId);
      }
      return true;
    }).toList();

    if (_selectedTabIndex == 1) {
      visiblePosts.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    }

    return SizedBox.expand(
      child: Stack(
        children: [
          Column(
            children: [
              // TOP TABS: Latest | Hot | Following
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Row(
                  children: [
                    _buildTopTab("Latest", 0),
                    const SizedBox(width: 24),
                    _buildTopTab("Hot", 1),
                    const SizedBox(width: 24),
                    _buildTopTab("Following", 2),
                  ],
                ),
              ),

              // POSTS FEED OR EMPTY STATE
              Expanded(
                child: visiblePosts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_camera_back_outlined,
                              size: 62,
                              color: Colors.white.withOpacity(0.28),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedTabIndex == 2
                                  ? "You haven't followed any users yet"
                                  : "No moments uploaded yet",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.75),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _selectedTabIndex == 2
                                  ? "Tap Follow on a user's post to see their moments here"
                                  : "Tap the camera icon to share your first photo",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.45),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 90),
                        itemCount: visiblePosts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildMomentPostCard(visiblePosts[index]);
                        },
                      ),
              ),
            ],
          ),

          // FLOATING CAMERA BUTTON (Bottom Right)
          Positioned(
            bottom: 18,
            right: 18,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _openCreatePostSheet,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [MochiTheme.goldTop, MochiTheme.goldBottom],
                  ),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: MochiTheme.goldTop.withOpacity(0.55),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [MochiTheme.neonPink, MochiTheme.neonPurple],
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopTab(String title, int index) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedTabIndex = index),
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
              width: 24,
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

  Widget _buildMomentPostCard(MomentPostModel post) {
    final bool isFollowingAuthor = _followedUserIds.contains(post.authorId);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF150D38).withOpacity(0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MochiTheme.neonPurple.withOpacity(0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MochiTheme.goldTop, width: 1.5),
                  color: const Color(0xFF0A0922),
                  image: post.authorDpPath != null
                      ? DecorationImage(
                          image: kIsWeb
                              ? NetworkImage(post.authorDpPath!)
                              : FileImage(File(post.authorDpPath!))
                                  as ImageProvider,
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: post.authorDpPath == null
                    ? const Icon(Icons.person_rounded, color: Colors.white70)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      post.timeString,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Follow / Following Pill Button
              GestureDetector(
                onTap: () => _toggleFollowUser(post.authorId, post.authorName),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: isFollowingAuthor
                        ? null
                        : const LinearGradient(
                            colors: [MochiTheme.goldTop, MochiTheme.neonPink],
                          ),
                    color: isFollowingAuthor
                        ? Colors.white.withOpacity(0.15)
                        : null,
                  ),
                  child: Text(
                    isFollowingAuthor ? "Following" : "Follow",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // More Options (Delete Post — post only disappears when deleted here)
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
                color: const Color(0xFF1A1042),
                onSelected: (val) async {
                  if (val == 'delete') {
                    setState(() {
                      _posts.removeWhere((p) => p.id == post.id);
                    });
                    await _savePostsPermanently();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      "Delete Post",
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (post.caption.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              post.caption,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                height: 1.35,
              ),
            ),
          ],
          if (post.imagePaths.isNotEmpty) ...[
            const SizedBox(height: 12),
            post.imagePaths.length == 1
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: MochiTheme.neonPurple.withOpacity(0.4),
                        ),
                      ),
                      child: kIsWeb
                          ? Image.network(
                              post.imagePaths.first,
                              fit: BoxFit.cover,
                            )
                          : Image.file(
                              File(post.imagePaths.first),
                              fit: BoxFit.cover,
                            ),
                    ),
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: post.imagePaths.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemBuilder: (context, imgIndex) {
                      final imgPath = post.imagePaths[imgIndex];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: kIsWeb
                            ? Image.network(imgPath, fit: BoxFit.cover)
                            : Image.file(File(imgPath), fit: BoxFit.cover),
                      );
                    },
                  ),
          ],
          const SizedBox(height: 14),
          Divider(color: Colors.white.withOpacity(0.1), height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    setState(() {
                      post.isLiked = !post.isLiked;
                      post.likesCount += post.isLiked ? 1 : -1;
                    });
                    await _savePostsPermanently();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.thumb_up_alt_rounded
                            : Icons.thumb_up_off_alt_rounded,
                        color: post.isLiked
                            ? MochiTheme.goldTop
                            : Colors.white60,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "${post.likesCount}",
                        style: TextStyle(
                          color: post.isLiked
                              ? MochiTheme.goldTop
                              : Colors.white60,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openCommentsSheet(post),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.chat_outlined,
                        color: Colors.white60,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "${post.comments.length}",
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}