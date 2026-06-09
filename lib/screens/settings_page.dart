import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/firebase_service.dart';
import '../widgets/base_scaffold.dart';
import '../utils/snackbar_manager.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final FirebaseService _firebaseService = FirebaseService();
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true);
  }

  Future<void> _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    setState(() => _notificationsEnabled = value);
    SnackBarManager.show(value ? "Alertas ativados!" : "Alertas desativados.", isError: false);
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Excluir Conta"),
        content: Text(
          "Esta ação é permanente e todos os seus dados serão removidos. Tem certeza?",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _firebaseService.deleteUserAccount();
                if (!mounted) return;
                Navigator.pushReplacementNamed(context, AppRoutes.login);
                SnackBarManager.show("Sua conta foi excluída com sucesso.", isError: false);
              } catch (e) {
                if (mounted) Navigator.pop(context);
                // Erro (como reautenticação necessária) já logado no service
              }
            },
            child: const Text("Excluir", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _changeAppColor() {
    if (AppTheme.themeNotifier.value == ThemeMode.dark) {
      AppTheme.themeNotifier.value = ThemeMode.light;
      SnackBarManager.show("Tema Claro ativado!", isError: false);
    } else {
      AppTheme.themeNotifier.value = ThemeMode.dark;
      SnackBarManager.show("Tema Escuro ativado!", isError: false);
    }
    setState(() {}); // Atualiza a tela de configurações
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Texto Bíblico de Força
          Card(
            color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                "\"Seja forte e corajoso! Não se apavore nem desanime, pois o Senhor, o seu Deus, estará com você por onde você andar.\" (Josué 1:9)",
                textAlign: TextAlign.center,
                style: TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionTitle("Conta"),
          _buildSettingsTile(
            icon: Icons.logout,
            title: "Sair do Aplicativo",
            subtitle: "Encerra sua sessão atual com segurança",
            onTap: () => _firebaseService.signOut(),
          ),
          _buildSettingsTile(
            icon: Icons.delete_forever,
            title: "Excluir Minha Conta",
            subtitle: "Remove permanentemente seu acesso e dados",
            color: Colors.redAccent,
            onTap: _confirmDeleteAccount,
          ),
          const Divider(height: 32, color: Colors.white12),
          _buildSectionTitle("Notificações"),
          SwitchListTile(
            secondary: Icon(Icons.notifications_active, color: Theme.of(context).colorScheme.secondary),
            title: const Text("Alertas de Agendamento"),
            subtitle: const Text("Avisar 30 min antes do atendimento"),
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
            activeColor: Theme.of(context).colorScheme.secondary,
          ),
          _buildSectionTitle("Personalização"),
          _buildSettingsTile(
            icon: Icons.palette,
            title: "Cores do Sistema",
            subtitle: "Altere o esquema de cores dourado/escuro",
            onTap: _changeAppColor,
          ),
          
          const SizedBox(height: 40),
          // Rodapé Copyright
          Column(
            children: [
              Text(
                "© 2024 RED-G Sistemas | Versão 1.0.0",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                "Desenvolvimento: +55 (62) 9 8264-9977",
                style: TextStyle(color: Theme.of(context).colorScheme.secondary.withOpacity(0.7), fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.secondary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color ?? Theme.of(context).colorScheme.secondary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 12)),
        onTap: onTap,
      ),
    );
  }
}