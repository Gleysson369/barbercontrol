import 'package:flutter/material.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../auth/auth_wrapper.dart';
import '../screens/schedule_page.dart';
import '../screens/clients_page.dart';
import '../screens/services_page.dart';
import '../screens/settings_page.dart';

class AppRoutes {
  static const String initial = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String agenda = '/agenda';
  static const String clientes = '/clientes';
  static const String servicos = '/servicos';
  static const String configuracoes = '/configuracoes';

  static Map<String, WidgetBuilder> routes = {
    initial: (context) => const AuthWrapper(),
    login: (context) => const LoginScreen(),
    home: (context) => const HomeScreen(),
    agenda: (context) => const SchedulePage(),
    // Agora apontando para os seus widgets reais
    clientes: (context) => const ClientsPage(),
    servicos: (context) => const ServicesPage(),
    configuracoes: (context) => const SettingsPage(),
  };
}