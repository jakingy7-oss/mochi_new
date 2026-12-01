import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedLanguage = "English";

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedLanguage = prefs.getString('mochi_app_language') ?? "English";
    });
  }

  Widget _buildOptionRow(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2A2112),
              Color(0xFF16120B),
              Color(0xFF0E0C08),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 12),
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
                        "Setting",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),

              // Options (Connection omitted as requested)
              _buildOptionRow("Language", () async {
                final picked = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LanguageSelectionPage(
                      currentLanguage: _selectedLanguage,
                    ),
                  ),
                );
                if (picked != null) {
                  setState(() => _selectedLanguage = picked);
                }
              }),
              _buildOptionRow("Account Security", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountSecurityPage(),
                  ),
                );
              }),
              _buildOptionRow("Feedback", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FeedbackGuidePage(),
                  ),
                );
              }),
              _buildOptionRow("About Us", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AboutUsPage(),
                  ),
                );
              }),

              const SizedBox(height: 44),

              // Golden LogOut Pill Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD60A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    onPressed: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('is_logged_in', false);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Logged out successfully"),
                          backgroundColor: Color(0xFFF3C64F),
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text(
                      "LogOut",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1. LANGUAGE PAGE
class LanguageSelectionPage extends StatefulWidget {
  final String currentLanguage;
  const LanguageSelectionPage({super.key, required this.currentLanguage});

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  final List<String> _languages = const [
    "English",
    "اردو (Urdu)",
    "العربية (Arabic)",
    "हिन्दी (Hindi)",
    "Türkçe (Turkish)",
    "Español (Spanish)",
  ];
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentLanguage;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Language", style: TextStyle(color: Colors.white)),
      ),
      body: ListView.builder(
        itemCount: _languages.length,
        itemBuilder: (_, idx) {
          final lang = _languages[idx];
          final isSel = lang == _selected;
          return ListTile(
            title: Text(
              lang,
              style: TextStyle(
                color: isSel ? const Color(0xFFFFD60A) : Colors.white,
                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            trailing: isSel
                ? const Icon(Icons.check_circle, color: Color(0xFFFFD60A))
                : null,
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('mochi_app_language', lang);
              setState(() => _selected = lang);
              if (!context.mounted) return;
              Navigator.pop(context, lang);
            },
          );
        },
      ),
    );
  }
}

/// 2. ACCOUNT SECURITY PAGE (Set Password / Verify Old Password to Change)
class AccountSecurityPage extends StatefulWidget {
  const AccountSecurityPage({super.key});

  @override
  State<AccountSecurityPage> createState() => _AccountSecurityPageState();
}

class _AccountSecurityPageState extends State<AccountSecurityPage> {
  final TextEditingController _oldPassCtrl = TextEditingController();
  final TextEditingController _newPassCtrl = TextEditingController();
  String? _savedPassword;
  bool _oldVerified = false;

  @override
  void initState() {
    super.initState();
    _loadPassword();
  }

  Future<void> _loadPassword() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savedPassword = prefs.getString('mochi_account_password');
    });
  }

  Future<void> _savePassword() async {
    final newPass = _newPassCtrl.text.trim();
    if (newPass.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password must be at least 4 characters"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (_savedPassword != null && _savedPassword!.isNotEmpty && !_oldVerified) {
      if (_oldPassCtrl.text.trim() != _savedPassword) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Old password is incorrect!"),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mochi_account_password', newPass);

    if (!mounted) return;
    setState(() {
      _savedPassword = newPass;
      _oldVerified = false;
      _oldPassCtrl.clear();
      _newPassCtrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Account password saved successfully!",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Color(0xFFFFD60A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingPassword =
        _savedPassword != null && _savedPassword!.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Account Security",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasExistingPassword
                  ? "Password is active. Enter your Old Password first to set a New Password."
                  : "Protect your account by setting a security password.",
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (hasExistingPassword) ...[
              TextField(
                controller: _oldPassCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Enter Old Password",
                  labelStyle: const TextStyle(color: Color(0xFFF3C64F)),
                  filled: true,
                  fillColor: const Color(0xFF241D17),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _newPassCtrl,
              obscureText: true,
              onTap: () {
                if (hasExistingPassword &&
                    _oldPassCtrl.text.trim() != _savedPassword) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Please enter your correct Old Password first!"),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                } else if (hasExistingPassword) {
                  setState(() => _oldVerified = true);
                }
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "New Password",
                labelStyle: const TextStyle(color: Color(0xFFF3C64F)),
                filled: true,
                fillColor: const Color(0xFF241D17),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
                onPressed: _savePassword,
                child: const Text(
                  "Set Password",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3. FEEDBACK / HOW TO USE APPLICATION GUIDE (2000+ Characters Detailed Guide)
class FeedbackGuidePage extends StatelessWidget {
  const FeedbackGuidePage({super.key});

  static const String _detailedUsageGuide = """
Welcome to MOCHI Voice Chat & Social Entertainment Platform — Complete User Guide & Support Manual

1. Getting Started & Profile Identity:
When you open MOCHI Voice Chat, your account is assigned a unique numeric User ID. You can customize your profile photo, display name, and gender anytime from the 'Me' profile tab by tapping the edit icon beside your name. Your profile displays your live Following, Visitors, and Followers counters, allowing you to track everyone who interacts with your profile.

2. Multi-Seat Voice Rooms & Social Interaction:
MOCHI allows users to enter live audio chat rooms, take a microphone seat, converse in real time with friends around the world, and send animated virtual gifts. Every room is identified by a unique Room ID that you can search directly from the Home screen's top-right Search icon.

3. Wallet, Gold Coins & Economy System:
Inside the Wallet section, you can view your current Gold Coin balance and complete transaction history. Gold Coins are used across the entire ecosystem: purchasing exclusive Avatar Frames, Entrance Vehicles, Chat Bubbles, Room Locks, and Themes in the Store; activating VIP (VIP 1 to VIP 10) or SVIP (SVIP 1 to SVIP 5) memberships; creating your own Family; and sending gifts to hosts and friends in live rooms.

4. Wealth, Charm & Game Level Progression (Lv. 1 - Lv. 120):
Your Level Center tracks three distinct progression paths:
• Wealth Level: Increases automatically whenever you spend Gold Coins in the Store or send gifts to other users.
• Charm Level: Increases whenever you receive gifts from supporters in voice rooms.
• Game Level: Increases as you participate in and win interactive mini-games.

5. Families, Ranking & Community Clans:
Users can browse top-performing families in the Family Ranking hall or create their own Family for 2,000,000 Gold Coins (one family per user). Family owners can customize their square family emblem, announcement tips, approve or reject member join requests, and monitor daily and weekly member gifting via the Family Trophy leaderboard.

6. Invite Friends & Referral Commissions:
Share your personal Invitation Code from the 'Invite Friends' menu. When your invited friends bind your ID under 'Who Invited Me', you automatically earn 10% Gold Coin commission on their coin purchases and 5% Gold Coin commission on their daily game activity.

7. Host Center & Agency Program:
Creators and team leaders can open 'Host' in My Tool to either join an existing agency using an Agent UID or create their own agency by registering their UID and 11-digit WhatsApp contact number.

8. Account Security & Support:
Always protect your account by setting a strong password under Setting -> Account Security. Never share your password with anyone. For further assistance, reach out through our official support channels.
""";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Feedback & User Guide",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF211A14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFF3C64F).withOpacity(0.45),
            ),
          ),
          child: Text(
            _detailedUsageGuide.trim(),
            style: TextStyle(
              color: Colors.white.withOpacity(0.88),
              fontSize: 14,
              height: 1.55,
            ),
          ),
        ),
      ),
    );
  }
}

/// 4. ABOUT US PAGE (Version Info)
class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("About Us", style: TextStyle(color: Colors.white)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF241D17),
                border: Border.all(color: const Color(0xFFFFD60A), width: 2),
              ),
              child: const Icon(
                Icons.mic_rounded,
                color: Color(0xFFFFD60A),
                size: 42,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "MOCHI VOICE CHAT",
              style: TextStyle(
                color: Color(0xFFFFD60A),
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Application Version: v1.0.0",
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Build 2026.11 • All Rights Reserved",
              style: TextStyle(
                color: Colors.white.withOpacity(0.55),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}