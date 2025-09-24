import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:neopop/widgets/buttons/neopop_button/neopop_button.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stratify/auth/authservice.dart';
import 'package:stratify/auth/signup.dart';
import 'package:stratify/screens/home.dart';
import 'package:stratify/widgets/textfield.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onTap;

  const LoginPage({super.key, required this.onTap});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController resetEmailController = TextEditingController();

  bool isLoading = false;
  final AuthService authService = AuthService();

  @override
  void initState() {
    super.initState();
    _clearGoogleSession();
  }

  Future<void> _clearGoogleSession() async {
    final googleSignIn = GoogleSignIn();
    try {
      await googleSignIn.signOut();
      await googleSignIn.disconnect();
    } catch (e) {
      debugPrint('Google disconnect error: $e');
    }
  }

  // Helper method to clear skip login state
  Future<void> _clearSkipLoginState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_skipped_login');
  }

  // Login with Email & Password
  Future<void> login() async {
    try {
      setState(() => isLoading = true);

      await authService.signInWithEmailPassword(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      // Clear skip login state since user is now logged in
      await _clearSkipLoginState();
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? "An error occurred",
            style: GoogleFonts.poppins(color: Colors.black),
          ),
          backgroundColor: Colors.deepPurple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        ),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Skip Login - Navigate to HomePage directly and save state
  Future<void> skipLogin() async {
    try {
      // Save that user has skipped login
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_skipped_login', true);

      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const HomePage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = 0.0;
            const end = 1.0;
            const curve = Curves.easeInOut;
            var tween = Tween(
              begin: begin,
              end: end,
            ).chain(CurveTween(curve: curve));
            return FadeTransition(
              opacity: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
    } catch (e) {
      print('Error saving skip login state: $e');
      // Even if saving fails, still navigate to homepage
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const HomePage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = 0.0;
            const end = 1.0;
            const curve = Curves.easeInOut;
            var tween = Tween(
              begin: begin,
              end: end,
            ).chain(CurveTween(curve: curve));
            return FadeTransition(
              opacity: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
    }
  }

  // Google Sign-In - Only allow login if user exists in Firestore
  Future<void> signInWithGoogle() async {
    try {
      setState(() => isLoading = true);

      // Step 1: Get Google account without signing into Firebase yet
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        // User cancelled the sign-in
        return;
      }

      // Step 2: Get authentication details
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Step 3: Get user info to check email
      final String email = googleUser.email;

      // Step 4: Check if user with this email exists in Firestore
      // Query by email field in your Users collection
      final QuerySnapshot userQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        // No user found with this email
        await GoogleSignIn().signOut(); // Sign out from Google

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.black),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'No account found with this email. Please sign up first.',
                    style: TextStyle(fontSize: 15, color: Colors.black),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.deepPurple,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(0),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        return; // Exit early
      }

      // Step 5: User exists, now proceed with Firebase Auth sign-in
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      User? user = userCredential.user;
      if (user != null) {
        // ✅ User exists and is now signed in → Clear skip login state
        await _clearSkipLoginState();
      }
    } catch (e) {
      // Make sure to sign out from Google if there's an error
      await GoogleSignIn().signOut();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error: $e',
            style: GoogleFonts.poppins(color: Colors.black),
          ),
          backgroundColor: Colors.deepPurple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        ),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  void showForgotPasswordDialog() {
    resetEmailController.text = emailController.text;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          "Reset Password",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Enter your email address and we'll send you a link to reset your password.",
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[400]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              style: GoogleFonts.poppins(color: Colors.white),
              decoration: InputDecoration(
                labelText: "Email",
                labelStyle: GoogleFonts.poppins(color: Colors.grey[400]),
                prefixIcon: const Icon(
                  Icons.email_outlined,
                  color: Colors.deepPurple,
                ),
                filled: true,
                fillColor: Colors.black,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(0),
                  borderSide: const BorderSide(color: Color(0xFF333333)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(0),
                  borderSide: const BorderSide(color: Color(0xFF333333)),
                ),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(color: Colors.grey[400]),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                // Validate email first
                if (resetEmailController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Please enter an email address',
                        style: GoogleFonts.poppins(color: Colors.white),
                      ),
                      backgroundColor: Colors.red[600],
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0),
                      ),
                    ),
                  );
                  return;
                }

                if (context.mounted) Navigator.pop(context);

                if (!mounted) return;
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: CircularProgressIndicator(color: Colors.deepPurple),
                  ),
                );

                // Debug: Print the email being sent
                print(
                  'Sending reset email to: ${resetEmailController.text.trim()}',
                );

                await authService.sendPasswordResetEmail(
                  resetEmailController.text.trim(),
                );

                print('Reset email sent successfully');

                if (!mounted) return;
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.black),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Password reset link sent to ${resetEmailController.text}. Check your spam folder if you don\'t see it within 5 minutes.',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.deepPurple,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(0),
                    ),
                    duration: const Duration(seconds: 6),
                  ),
                );
              } on FirebaseAuthException catch (e) {
                print('Firebase Auth Error: ${e.code} - ${e.message}');

                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }

                String errorMessage = 'An error occurred';
                Color backgroundColor = Colors.red[600]!;

                switch (e.code) {
                  case 'user-not-found':
                    errorMessage = 'No account found with this email address';
                    break;
                  case 'invalid-email':
                    errorMessage = 'Please enter a valid email address';
                    break;
                  case 'too-many-requests':
                    errorMessage = 'Too many requests. Please try again later';
                    break;
                  case 'operation-not-allowed':
                    errorMessage =
                        'Password reset is not enabled. Please contact support.';
                    break;
                  default:
                    errorMessage = e.message ?? 'An error occurred';
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: backgroundColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(0),
                    ),
                  ),
                );
              } catch (e) {
                print('General Error: $e');

                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Network error. Please check your connection and try again.',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.red[600],
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(0),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(0),
              ),
            ),
            child: Text(
              "Send Reset Link",
              style: GoogleFonts.poppins(color: Colors.black),
            ),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xffede7f6),
      resizeToAvoidBottomInset: true,
      body: StreamBuilder<User?>(
        stream: authService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.active) {
            final user = snapshot.data;
            if (user != null) {
              return const HomePage();
            }
          }

          return Center(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 40.0),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth:
                                450, // 👈 prevents full screen stretch on web
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              children: [
                                // Skip Login Button at the top
                                Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 20.0),
                                    child: GestureDetector(
                                      onTap: skipLogin,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.deepPurple,
                                            width: 1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          "Skip Login",
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: Colors.deepPurple,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Main content centered
                                Expanded(
                                  child: Center(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Welcome Text
                                        Text(
                                          "Welcome Back",
                                          style: GoogleFonts.poppins(
                                            fontSize: 32,
                                            fontWeight: FontWeight.w300,
                                            color: Colors.deepPurple,
                                          ),
                                        ),

                                        const SizedBox(height: 6),
                                        Text(
                                          "Sign in to your account and continue",
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),

                                        const SizedBox(height: 30),

                                        // Email Field
                                        AuthTextField(
                                          controller: emailController,
                                          hintText: 'email address',
                                          icon: Icons.email_outlined,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                        ),

                                        const SizedBox(height: 16),

                                        // Password Field
                                        AuthTextField(
                                          controller: passwordController,
                                          hintText: 'password',
                                          icon: Icons.lock_outline,
                                          obscureText: true,
                                          suffixIcon: TextButton(
                                            onPressed: showForgotPasswordDialog,
                                            child: Text(
                                              "forgot?",
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.deepPurple,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          keyboardType:
                                              TextInputType.visiblePassword,
                                        ),

                                        const SizedBox(height: 30),

                                        // Sign In Button
                                        NeoPopButton(
                                          color: Colors.deepPurple,
                                          depth: 4,
                                          animationDuration: const Duration(
                                            milliseconds: 500,
                                          ),
                                          onTapUp: isLoading ? null : login,
                                          onTapDown: () {},
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 17,
                                              vertical: 17,
                                            ),
                                            child: Center(
                                              child: Text(
                                                isLoading
                                                    ? 'Signing in...'
                                                    : 'Sign In',
                                                style: GoogleFonts.poppins(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 20),

                                        // Divider
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                height: 1,
                                                color: Colors.grey[800],
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: Text(
                                                "OR",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 1,
                                                color: Colors.grey[800],
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 20),

                                        // Google Sign In Button
                                        NeoPopButton(
                                          color: Colors.white,
                                          depth: 4,
                                          animationDuration: const Duration(
                                            milliseconds: 500,
                                          ),
                                          onTapUp: isLoading
                                              ? null
                                              : signInWithGoogle,
                                          onTapDown: () {},
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 17,
                                              vertical: 15,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Image.asset(
                                                  "assets/images/googlelogo.png",
                                                  height: 20,
                                                  width: 20,
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  "Continue with Google",
                                                  style: GoogleFonts.poppins(
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 20),
                                        Center(
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                "Don't have an account? ",
                                                style: GoogleFonts.poppins(
                                                  color: Colors.grey[600],
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.pushReplacement(
                                                    context,
                                                    PageRouteBuilder(
                                                      pageBuilder:
                                                          (
                                                            context,
                                                            animation,
                                                            secondaryAnimation,
                                                          ) => SignUpPage(
                                                            onTap: () {},
                                                          ),
                                                      transitionsBuilder:
                                                          (
                                                            context,
                                                            animation,
                                                            secondaryAnimation,
                                                            child,
                                                          ) {
                                                            const begin = 0.0;
                                                            const end = 1.0;
                                                            const curve = Curves
                                                                .easeInOut;
                                                            var tween =
                                                                Tween(
                                                                  begin: begin,
                                                                  end: end,
                                                                ).chain(
                                                                  CurveTween(
                                                                    curve:
                                                                        curve,
                                                                  ),
                                                                );
                                                            return FadeTransition(
                                                              opacity: animation
                                                                  .drive(tween),
                                                              child: child,
                                                            );
                                                          },
                                                    ),
                                                  );
                                                },
                                                child: Text(
                                                  'Sign up',
                                                  style: GoogleFonts.poppins(
                                                    color: Colors.deepPurple,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 14,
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
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
