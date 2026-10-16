import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool isLogin = true;
  bool isLoading = false;
  bool hidePassword = true;
  bool rememberMe = true;

  static const Color navy = Color(0xFF020B20);
  static const Color blue = Color(0xFF087BFF);
  static const Color cyan = Color(0xFF16C8FF);
  static const Color gold = Color(0xFFFFC45C);

  Future<void> _createOrUpdatePlayerProfile(User user) async {
    final playerRef =
    FirebaseFirestore.instance.collection('players').doc(user.uid);

    final playerDoc = await playerRef.get();

    if (!playerDoc.exists) {
      final playerId =
          'BK-${user.uid.substring(0, 8).toUpperCase()}';

      await playerRef.set({
        'uid': user.uid,
        'playerId': playerId,
        'playerName': user.displayName ?? 'Business King Player',
        'email': user.email ?? '',
        'about': 'Ready to build, trade and become the King!',
        'coins': 200,
        'diamonds': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await playerRef.set({
        'uid': user.uid,
        'playerName': user.displayName ?? 'Business King Player',
        'email': user.email ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }
  Future<void> _authenticate() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Please enter email and password.');
      return;
    }

    if (!isLogin && name.isEmpty) {
      _showMessage('Please enter your name.');
      return;
    }

    if (!isLogin && password != confirm) {
      _showMessage('Passwords do not match.');
      return;
    }

    if (password.length < 6) {
      _showMessage('Password must contain at least 6 characters.');
      return;
    }

    setState(() => isLoading = true);

    try {
      UserCredential credential;

      if (isLogin) {
        credential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await credential.user?.updateDisplayName(name);
      }

      final user = credential.user;

      if (user == null) {
        _showMessage('Unable to load player account.');
        return;
      }

      await _createOrUpdatePlayerProfile(user);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Authentication failed.');
    } catch (e) {
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Enter your registered email businessking.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      _showMessage('Password reset link sent. Check your email.');
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Unable to send reset email.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF173B70),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/board/business_king_login.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    navy.withOpacity(0.08),
                    navy.withOpacity(0.78),
                    navy,
                  ],
                  stops: const [0.0, 0.36, 0.59, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 25),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 37,
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: screenHeight * 0.39),

                        Text(
                          isLogin ? 'WELCOME BACK' : 'JOIN THE KINGDOM',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                          isLogin
                              ? 'Login to continue your business journey'
                              : 'Create your player account',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                            color: const Color(0xE9081933),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: blue.withOpacity(0.65),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: blue.withOpacity(0.12),
                                blurRadius: 28,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              if (!isLogin) ...[
                                _inputField(
                                  controller: _nameController,
                                  hint: 'Full Name',
                                  icon: Icons.person_outline,
                                ),
                                const SizedBox(height: 13),
                              ],

                              _inputField(
                                controller: _emailController,
                                hint: 'Email Address',
                                icon: Icons.mail_outline,
                                keyboardType: TextInputType.emailAddress,
                              ),

                              const SizedBox(height: 13),

                              _inputField(
                                controller: _passwordController,
                                hint: 'Password',
                                icon: Icons.lock_outline,
                                obscure: hidePassword,
                                suffix: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      hidePassword = !hidePassword;
                                    });
                                  },
                                  icon: Icon(
                                    hidePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),

                              if (!isLogin) ...[
                                const SizedBox(height: 13),
                                _inputField(
                                  controller: _confirmController,
                                  hint: 'Confirm Password',
                                  icon: Icons.lock_outline,
                                  obscure: true,
                                ),
                              ],

                              if (isLogin) ...[
                                const SizedBox(height: 7),

                                Row(
                                  children: [
                                    Checkbox(
                                      value: rememberMe,
                                      activeColor: blue,
                                      checkColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white70,
                                      ),
                                      onChanged: (value) {
                                        setState(() {
                                          rememberMe = value ?? true;
                                        });
                                      },
                                    ),

                                    const Expanded(
                                      child: Text(
                                        'Remember me',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),

                                    TextButton(
                                      onPressed: _forgotPassword,
                                      child: const Text(
                                        'Forgot Password?',
                                        style: TextStyle(
                                          color: cyan,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],

                              const SizedBox(height: 12),

                              SizedBox(
                                width: double.infinity,
                                height: 58,
                                child: ElevatedButton(
                                  onPressed:
                                  isLoading ? null : _authenticate,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: blue,
                                    foregroundColor: Colors.white,
                                    elevation: 8,
                                    shadowColor: blue.withOpacity(0.55),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(17),
                                      side: const BorderSide(
                                        color: cyan,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: isLoading
                                      ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                      : Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        isLogin
                                            ? 'LOGIN'
                                            : 'CREATE ACCOUNT',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Icon(Icons.arrow_forward),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withOpacity(0.3),
                                    ),
                                  ),
                                  const Padding(
                                    padding:
                                    EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'BUSINESS KING',
                                      style: TextStyle(
                                        color: gold,
                                        fontSize: 10,
                                        letterSpacing: 1.4,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withOpacity(0.3),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    isLogin = !isLogin;
                                    hidePassword = true;
                                  });
                                },
                                child: Text.rich(
                                  TextSpan(
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: isLogin
                                            ? "Don't have an account? "
                                            : 'Already have an account? ',
                                      ),
                                      TextSpan(
                                        text: isLogin
                                            ? 'Sign Up'
                                            : 'Login',
                                        style: const TextStyle(
                                          color: cyan,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'BUILD  •  TRADE  •  BECOME THE KING',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                            letterSpacing: 1.2,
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
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFF9CB1D1),
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          color: Colors.white,
          size: 21,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF10294C).withOpacity(0.88),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 19,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(
            color: blue.withOpacity(0.55),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(
            color: cyan,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}