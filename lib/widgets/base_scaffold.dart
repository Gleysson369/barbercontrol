import 'package:flutter/material.dart';

class BaseScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;

  const BaseScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      backgroundColor: backgroundColor,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      // O SafeArea protege o conteúdo de áreas como o notch da câmera
      body: SafeArea(
        child: Padding(
          // Padding inferior de 70px para garantir que o conteúdo (como o último item de uma lista)
          // não fique escondido atrás da BottomNavigationBar
          padding: const EdgeInsets.only(bottom: 70.0),
          child: body,
        ),
      ),
    );
  }
}
