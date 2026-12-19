import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../theme/mosqscape_theme.dart';

class AuthResult {
  const AuthResult({required this.name, required this.email});
  final String name;
  final String email;
}

/// Demo-mode auth screen matching Figma Sec 01 (`Create account`, `12:58`)
/// and Sec 03 (`Sign in`, `12:87`). Accepts inputs locally without backend calls.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.isSignUp = true});
  final bool isSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _isSignUp = widget.isSignUp;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final rawEmail = _email.text.trim();
    final email = rawEmail.isEmpty ? 'demo@mosqscape.app' : rawEmail;
    final rawName = _name.text.trim();
    final name = rawName.isNotEmpty
        ? rawName
        : (rawEmail.contains('@')
            ? rawEmail.split('@').first
            : 'Hafiz');
    Navigator.pop(context, AuthResult(name: name, email: email));
  }

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: Column(
        children: [
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/Explore1.jpg', fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x9E031D1B), Color(0x33031D1B)],
                    ),
                  ),
                ),
                const SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: MosqBackButton(dark: true),
                        ),
                        Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: MosqscapeBrandMark(light: true, fontSize: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSignUp
                          ? l.tr('Create your account', 'Daftar akaun anda')
                          : l.tr('Welcome back', 'Selamat kembali'),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.9,
                        color: MosqColors.pine,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSignUp
                          ? l.tr(
                              'Save places and sync your preferences.',
                              'Simpan tempat dan segerakkan pilihan anda.',
                            )
                          : l.tr(
                              'Sign in to access your saved mosques and settings.',
                              'Log masuk untuk akses masjid simpanan dan tetapan anda.',
                            ),
                      style: const TextStyle(
                        fontSize: 15,
                        color: MosqColors.muted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_isSignUp) ...[
                      _FieldLabel(l.tr('First name', 'Nama pertama')),
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Hafiz',
                          prefixIcon: Icon(
                            Icons.person_outline_rounded,
                            color: MosqColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _FieldLabel(l.tr('Email', 'E-mel')),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'hafiz@example.com',
                        prefixIcon: Icon(
                          Icons.mail_outline_rounded,
                          color: MosqColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel(l.tr('Password', 'Kata laluan')),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        hintText: '••••••••••••',
                        prefixIcon: Icon(
                          Icons.lock_outline_rounded,
                          color: MosqColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    MosqPillButton(
                      label: _isSignUp
                          ? l.tr('Create account', 'Daftar akaun')
                          : l.tr('Sign in', 'Log masuk'),
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _isSignUp = !_isSignUp),
                        style: TextButton.styleFrom(
                          foregroundColor: MosqColors.emerald,
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(
                          _isSignUp
                              ? l.tr('Sign in instead', 'Log masuk sahaja')
                              : l.tr(
                                  'Create an account instead',
                                  'Daftar akaun baharu',
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: MosqColors.pine,
      ),
    ),
  );
}
