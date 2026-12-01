import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';
import 'create_profile_screen.dart';
import 'login_account_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? account = await googleSignIn.signIn();

      if (account == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await account.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final User? firebaseUser = userCredential.user;

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreateProfileScreen(
            initialName: firebaseUser?.displayName ?? account.displayName,
            initialEmail: firebaseUser?.email ?? account.email,
            initialPhotoUrl: firebaseUser?.photoURL ?? account.photoUrl,
          ),
        ),
      );
    } catch (e) {
      debugPrint("Google Sign-In Error: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Google Sign-In failed: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // 1. Mochi Logo Image
              SizedBox(
                height: 155,
                child: Image.asset(
                  'assets/images/mochi_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: MochiTheme.neonBlue.withOpacity(0.6),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "M",
                          style: TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.w900,
                            color: MochiTheme.goldTop,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // 2. Golden "MOCHI" Title
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [MochiTheme.goldTop, MochiTheme.goldBottom],
                ).createShader(bounds),
                child: const Text(
                  "MOCHI",
                  style: TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.orange,
                        blurRadius: 15,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Subtitle
              const Text(
                "VOICE CHAT APPLICATION",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                  color: Colors.white,
                ),
              ),

              const Spacer(flex: 2),

              // 4. "Welcome" Gradient Text
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFF7DD3FC), Color(0xFFE879F9)],
                ).createShader(bounds),
                child: const Text(
                  "Welcome",
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                  ),
                ),
              ),

              // Heart Divider
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(width: 45, height: 1.5, color: Colors.purpleAccent.withOpacity(0.5)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Icon(Icons.favorite, color: Color(0xFFC084FC), size: 16),
                  ),
                  Container(width: 45, height: 1.5, color: Colors.purpleAccent.withOpacity(0.5)),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                "Connect  •  Chat  •  Make Friends",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.85),
                  letterSpacing: 0.8,
                ),
              ),

              const Spacer(flex: 2),

              // 5. "Continue with Google" Button
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _isLoading ? null : _handleGoogleSignIn,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      colors: [Colors.white, Color(0xFFE0E7FF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: MochiTheme.neonBlue.withOpacity(0.55),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: _isLoading
                      ? const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF1E1B4B),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Image.asset(
                              'assets/images/google_icon.png',
                              width: 26,
                              height: 26,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.g_mobiledata_rounded,
                                size: 34,
                                color: Colors.redAccent,
                              ),
                            ),
                            const Expanded(
                              child: Center(
                                child: Text(
                                  "Continue with Google",
                                  style: TextStyle(
                                    color: Color(0xFF1E1B4B),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF1E1B4B), size: 26),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 18),

              // 6. "OR" Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.white.withOpacity(0.18), thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      "OR",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.white.withOpacity(0.18), thickness: 1)),
                ],
              ),

              const SizedBox(height: 18),

              // 7. "Login with Account" Button
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginAccountScreen()),
                  );
                },
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: const Color(0xFF150D38).withOpacity(0.85),
                    border: Border.all(color: MochiTheme.neonPurple, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: MochiTheme.neonPurple.withOpacity(0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.person_rounded, color: Colors.white, size: 26),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Login with Account",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Colors.white, size: 26),
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // 8. Bottom Text
              Transform.rotate(
                angle: -0.05,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Good Vibes Only ",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const Icon(Icons.favorite_border_rounded, color: Color(0xFFE879F9), size: 16),
                  ],
                ),
              ),

              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}