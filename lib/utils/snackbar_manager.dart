import 'package:flutter/material.dart';

class SnackBarManager {
  // Chave global que permite acessar o ScaffoldMessenger de qualquer lugar
  static final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

  static void show(String message, {bool isError = true}) {
    messengerKey.currentState?.clearSnackBars();
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green, // Agora suporta verde para sucesso
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.all(10),
      ),
    );
  }
}