import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/theme_service.dart';
import '../services/translation_service.dart';
import '../main.dart'; // Temporarily importing main.dart for MainScreen

class LoginPage extends StatefulWidget {
  final ApiService apiService;
  final ThemeService themeService;
  const LoginPage({
    super.key,
    required this.apiService,
    required this.themeService,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtrl = TextEditingController(text: "test@example.com");
  final _passCtrl = TextEditingController(text: "password");
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() => _isLoading = true);
    final success = await widget.apiService.login(
      _emailCtrl.text,
      _passCtrl.text,
    );
    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainScreen(
              apiService: widget.apiService,
              themeService: widget.themeService,
            ),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Login failed')));
      }
    }
  }

  Future<void> _guestLogin() async {
    setState(() => _isLoading = true);
    final success = await widget.apiService.tryAutoLogin();
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(TranslationService.get('login_title'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _emailCtrl,
              decoration: InputDecoration(
                labelText: TranslationService.get('email'),
              ),
            ),
            TextField(
              controller: _passCtrl,
              decoration: InputDecoration(
                labelText: TranslationService.get('password'),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _login,
                    child: Text(TranslationService.get('login_submit')),
                  ),
          ],
        ),
      ),
    );
  }
}
