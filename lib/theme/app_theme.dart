import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart'; // Importa as cores que acabamos de definir

class AppTheme {
  // Notificador global para gerenciar a troca de tema (Claro/Escuro)
  static final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.dark);

  static ThemeData darkTheme = ThemeData(
    // Define o brilho geral como escuro
    brightness: Brightness.dark,
    useMaterial3: true, // Habilita o Material Design 3
    // Cor primária (usada em AppBar, etc.)
    primaryColor: AppColors.primary,
    // Esquema de cores para o tema escuro
    colorScheme: ColorScheme.dark(
      primary: AppColors.primary, // Cor principal
      secondary: AppColors.secondary, // Cor de destaque (dourado)
      surface: const Color(0xFF1E1E1E), // Cor para superfícies como Cards
      background: AppColors.background, // Cor de fundo geral
      error: AppColors.error, // Cor para mensagens de erro
      onPrimary: AppColors.textPrimary, // Cor do texto sobre a cor primária
      onSecondary: AppColors.primary, // Cor do texto sobre a cor secundária (dourado)
      onSurface: AppColors.textPrimary, // Cor do texto sobre superfícies
      onBackground: AppColors.textPrimary, // Cor do texto sobre o fundo
      onError: AppColors.textPrimary, // Cor do texto sobre a cor de erro
    ),
    // Aplica a tipografia moderna do Google Fonts
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
      displayLarge: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white),
      titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
      bodyMedium: GoogleFonts.inter(color: AppColors.textPrimary),
      bodySmall: GoogleFonts.inter(color: AppColors.textSecondary),
    ),
    // Cor de fundo do Scaffold
    scaffoldBackgroundColor: AppColors.background,
    // Tema da AppBar
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.textPrimary,
      elevation: 0, // Sem sombra na AppBar
      centerTitle: true,
    ),
    // Tema dos Cards
    cardTheme: CardThemeData(
      color: const Color(0xFF1E1E1E),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Mais arredondado
    ),
    // Tema dos botões elevados (ElevatedButton)
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.secondary, // Fundo dourado
        foregroundColor: AppColors.primary, // Texto escuro no botão dourado
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
        shape: StadiumBorder(), // Botão estilo pílula
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    // Tema dos botões de texto (TextButton)
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.secondary, // Texto dourado
      ),
    ),
    // Tema dos campos de entrada de texto (TextField)
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E1E1E),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      hintStyle: const TextStyle(color: AppColors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.secondary, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.textSecondary, width: 1),
      ),
    ),
    // Tema da barra de navegação inferior (BottomNavigationBar)
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.primary,
      selectedItemColor: AppColors.secondary,
      unselectedItemColor: AppColors.textSecondary,
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
    ),
    // Adicione outras propriedades de tema conforme necessário
  );

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.secondary,
      brightness: Brightness.light,
      primary: Colors.white,
      secondary: const Color(0xFFB8860B), // Dourado um pouco mais escuro para contraste no branco
      surface: Colors.grey[100]!,
      background: Colors.white,
      onBackground: Colors.black87,
      onSurface: Colors.black87,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
      displayLarge: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87),
      titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      bodyMedium: GoogleFonts.inter(color: Colors.black87),
      bodySmall: GoogleFonts.inter(color: Colors.black54),
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: Colors.black87),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey[300]!)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFB8860B),
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey[200],
      labelStyle: const TextStyle(color: Colors.black54),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[400]!),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: const Color(0xFFB8860B),
      unselectedItemColor: Colors.grey[600],
      type: BottomNavigationBarType.fixed,
    ),
  );
}