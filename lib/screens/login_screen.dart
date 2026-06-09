import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../routes/app_routes.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Nova dependência
import 'package:local_auth/local_auth.dart'; // Nova dependência
import '../services/firebase_service.dart';
import '../utils/snackbar_manager.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final _barberShopController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegistering = false;
  bool _isLoading = false;
  bool _rememberMe = false; // Novo campo para o checkbox "Lembrar-me"
  final LocalAuthentication _localAuth = LocalAuthentication(); // Instância para autenticação local

  @override
  void initState() {
    super.initState();
    _loadCredentials(); // Carrega credenciais salvas ao iniciar a tela
  }

  // Novo método para carregar credenciais salvas
  Future<void> _loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('email');
    final savedPassword = prefs.getString('password');
    final savedRememberMe = prefs.getBool('rememberMe') ?? false;

    if (savedEmail != null && savedPassword != null && savedRememberMe) {
      setState(() {
        _emailController.text = savedEmail;
        _passwordController.text = savedPassword;
        _rememberMe = savedRememberMe;
      });
    }
  }

  // Novo método para salvar/remover credenciais
  Future<void> _saveCredentials(String email, String password, bool rememberMe) async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString('email', email);
      await prefs.setString('password', password);
      await prefs.setBool('rememberMe', true);
    } else {
      await prefs.remove('email');
      await prefs.remove('password');
      await prefs.setBool('rememberMe', false);
    }
  }

  // Novo método para "Esqueceu a senha?"
  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      SnackBarManager.show("Por favor, digite seu e-mail para redefinir a senha.", isError: true);
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _firebaseService.sendPasswordResetEmail(email);
      if (!mounted) return;
      SnackBarManager.show("Um e-mail de redefinição de senha foi enviado para $email.", isError: false);
    } catch (e) {
      // _logError no FirebaseService já lida com o SnackBar para erros
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    try {
      UserCredential userCredential = await _firebaseService.signIn(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      // Salva credenciais se "Lembrar-me" estiver marcado
      await _saveCredentials(_emailController.text.trim(), _passwordController.text.trim(), _rememberMe);

      // Validação da Barbearia vinculada ao usuário
      final userData = await _firebaseService.getUserData(userCredential.user!.uid);
      if (userData.exists) {
        final String registeredShop = userData.get('barberShopName') ?? "";
        if (registeredShop.toLowerCase() != _barberShopController.text.trim().toLowerCase()) {
          await _firebaseService.signOut();
          if (!mounted) return;
          SnackBarManager.show("Este usuário não pertence a esta barbearia.", isError: true);
          return;
        }

        if (!mounted) return;
        // Navega para a Agenda após o login bem-sucedido
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      // Tradução de erros comuns do Firebase
      String message = _getFirebaseErrorMessage(e.code);
      debugPrint("FALHA NO LOGIN: ${e.code} - ${e.message}");
      SnackBarManager.show(message);
    } catch (e) {
      if (!mounted) return;
      SnackBarManager.show("Erro inesperado. Verifique sua conexão.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      await _firebaseService.signInWithGoogle();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } catch (e) {
      // O erro já é tratado e exibido pelo FirebaseService via SnackBarManager
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _authenticateWithDevice() async {
    setState(() => _isLoading = true);
    try {
      bool canAuthenticate = await _localAuth.canCheckBiometrics && await _localAuth.isDeviceSupported();
      if (!canAuthenticate) {
        SnackBarManager.show("Autenticação biométrica não disponível neste dispositivo.", isError: true);
        return;
      }

      final bool didAuthenticate = await _firebaseService.authenticateWithBiometrics();
      if (didAuthenticate) {
        SnackBarManager.show("Autenticação de dispositivo realizada com sucesso!", isError: false);
      }
    } catch (e) {
      // O erro já é tratado e exibido pelo FirebaseService via SnackBarManager
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return "Usuário não encontrado. Verifique o e-mail ou crie uma conta.";
      case 'wrong-password':
        return "Senha incorreta.";
      case 'invalid-email':
        return "O formato do e-mail é inválido.";
      case 'invalid-credential':
        return "Credenciais inválidas ou provedor desativado no console.";
      case 'operation-not-allowed':
        return "O login por E-mail/Senha não está ativado no Firebase Console.";
      default:
        return "Erro no Firebase: $code";
    }
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final shopName = _barberShopController.text.trim();

    if (shopName.isEmpty || name.isEmpty || email.isEmpty || password.isEmpty) {
      SnackBarManager.show("Por favor, preencha todos os campos.");
      return;
    }

    // Validação de E-mail
    final bool emailValid = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
    if (!emailValid) {
      SnackBarManager.show("Por favor, insira um e-mail válido.");
      return;
    }

    // Validação de Senha: mais de 5 caracteres (mínimo 6), letras e números
    final bool hasLetters = RegExp(r'[a-zA-Z]').hasMatch(password);
    final bool hasNumbers = RegExp(r'[0-9]').hasMatch(password);
    if (password.length <= 5 || !hasLetters || !hasNumbers) {
      SnackBarManager.show("A senha deve ter mais de 5 caracteres e conter letras e números.");
      return;
    }

    setState(() => _isLoading = true);
    try {
      bool isMaster = email.toLowerCase() == "admin@barbercontrol.com";
      await _firebaseService.register(email, password, name, shopName, isMaster);

      if (!mounted) return;
      // Navega para a Agenda após o cadastro bem-sucedido
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = "Erro ao cadastrar.";
      if (e.code == 'email-already-in-use') {
        message = "Este e-mail já está em uso.";
      } else if (e.code == 'weak-password') {
        message = "A senha é muito fraca. Use pelo menos 6 caracteres.";
      }
      SnackBarManager.show(message);
    } catch (e) {
      if (!mounted) return;
      // Exibe o erro detalhado no console para o desenvolvedor
      debugPrint("DEBUG ERRO REGISTRO: $e");
      SnackBarManager.show("Erro técnico ao cadastrar. Tente novamente.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center( // Centraliza o conteúdo verticalmente
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450), // Tamanho ideal para formulário em qualquer tela
            child: SingleChildScrollView( // Permite rolagem se o teclado cobrir campos
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // Centraliza os elementos na coluna
              children: [
                // Logo Oficial da Barbearia
                Image.asset(
                  'assets/icon/meu_icone.png',
                  height: 100,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 30), // Espaçamento após o ícone

                TextField(
                  controller: _barberShopController,
                  decoration: const InputDecoration(labelText: "Nome da Barbearia"),
                ),
                const SizedBox(height: 16),

                if (_isRegistering) ...[
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: "Nome Completo"),
                  ),
                  const SizedBox(height: 16), // Espaçamento
                ],
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: "E-mail"),
                ),
                const SizedBox(height: 16), // Espaçamento
                TextField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: "Senha"),
                  obscureText: true,
                ),
                const SizedBox(height: 20), // Espaçamento antes do botão
                _isLoading 
                  ? const CircularProgressIndicator()
                  : Column( // Agrupa os botões em uma coluna para melhor layout
                      children: [
                        ElevatedButton(
                          onPressed: _isRegistering ? _register : _signIn, 
                          child: Text(_isRegistering ? "Cadastrar" : "Entrar")
                        ),
                        const SizedBox(height: 10),
                        // Opção "Lembrar-me"
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              onChanged: (bool? newValue) {
                                setState(() {
                                  _rememberMe = newValue ?? false;
                                });
                              },
                              activeColor: Theme.of(context).colorScheme.secondary,
                            ),
                            const Text("Lembrar-me", style: TextStyle(color: Colors.white)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (!_isRegistering) // Apenas mostra "Esqueceu a senha?" e logins sociais na tela de login
                          TextButton(
                            onPressed: _forgotPassword,
                            child: const Text(
                              "Esqueceu a senha?",
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        const SizedBox(height: 20),
                        if (!_isRegistering) ...[
                          ElevatedButton.icon(
                            onPressed: _signInWithGoogle,
                            icon: Image.asset('assets/google_logo.png', height: 24.0), // Você precisará adicionar um asset do logo do Google
                            label: const Text("Entrar com Google"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 40),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _authenticateWithDevice,
                            icon: const Icon(Icons.fingerprint, color: Colors.black),
                            label: const Text("Entrar com Biometria/Senha do Aparelho"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[300],
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 40),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ],
                    ),
                TextButton(
                  onPressed: () => setState(() => _isRegistering = !_isRegistering),
                  child: Text(
                    _isRegistering ? "Já tem conta? Entre aqui" : "Novo por aqui? Crie uma conta",
                    style: const TextStyle(color: Colors.white), // Texto em branco
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}