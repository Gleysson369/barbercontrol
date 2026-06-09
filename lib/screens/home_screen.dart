import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/firebase_service.dart';
import '../widgets/base_scaffold.dart';
import 'schedule_page.dart';
import 'clients_page.dart';
import 'services_page.dart';
import 'settings_page.dart';

// Extensão para obter o dia do ano
extension DateTimeExtension on DateTime {
  int get dayOfYear {
    return difference(DateTime(year, 1, 1)).inDays + 1;
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  int _selectedIndex = 0;
  String? _userShopName; // Adicionado para corrigir o erro de compilação
  
  // Estado do Filtro de Ganhos
  String _reportType = 'Diário'; // 'Diário', 'Mensal', 'Anual'
  DateTime _focusedDate = DateTime.now();

  // Lista de mensagens bíblicas para exibir diariamente
  final List<String> _biblicalMessages = [
    "Tudo posso naquele que me fortalece. (Filipenses 4:13)",
    "O Senhor é o meu pastor; nada me faltará. (Salmos 23:1)",
    "Entrega o teu caminho ao Senhor; confia nele, e ele tudo fará. (Salmos 37:5)",
    "Porque onde estiver o vosso tesouro, aí estará também o vosso coração. (Mateus 6:21)",
    "Deus é o nosso refúgio e fortaleza, socorro bem presente na angústia. (Salmos 46:1)",
    "O amor é paciente, o amor é bondoso. Não inveja, não se vangloria, não se orgulha. (1 Coríntios 13:4)",
    "Confia no Senhor de todo o teu coração e não te estribes no teu próprio entendimento. (Provérbios 3:5)",
    "Vinde a mim, todos os que estais cansados e oprimidos, e eu vos aliviarei. (Mateus 11:28)",
    "Porque Deus amou o mundo de tal maneira que deu o seu Filho unigênito, para que todo aquele que nele crê não pereça, mas tenha a vida eterna. (João 3:16)",
    "Alegrai-vos sempre no Senhor; outra vez digo, alegrai-vos. (Filipenses 4:4)",
    "Mas buscai primeiro o reino de Deus, e a sua justiça, e todas estas coisas vos serão acrescentadas. (Mateus 6:33)",
    "Eu sou o caminho, e a verdade, e a vida; ninguém vem ao Pai senão por mim. (João 14:6)",
    "Lança o teu pão sobre as águas, porque depois de muitos dias o acharás. (Eclesiastes 11:1)",
    "O Senhor te abençoe e te guarde; o Senhor faça resplandecer o seu rosto sobre ti e tenha misericórdia de ti. (Números 6:24-25)",
    "Porque para Deus nada é impossível. (Lucas 1:37)",
    "A fé é a certeza daquilo que esperamos e a prova das coisas que não vemos. (Hebreus 11:1)",
    "Sede fortes e corajosos. Não vos atemorizeis, nem vos espanteis diante deles, porque o Senhor, vosso Deus, é quem vai convosco; não vos deixará, nem vos desamparará. (Deuteronômio 31:6)",
    "Tudo tem o seu tempo determinado, e há tempo para todo o propósito debaixo do céu. (Eclesiastes 3:1)",
    "O Senhor é a minha força e o meu escudo; nele o meu coração confia, e sou socorrido. (Salmos 28:7)",
    "Não vos inquieteis, pois, pelo dia de amanhã, porque o dia de amanhã cuidará de si mesmo. Basta a cada dia o seu mal. (Mateus 6:34)",
  ];

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomeContent(),
      const SchedulePage(),
      const ClientsPage(),
      const ServicesPage(),
      const SettingsPage(),
    ];

    // Garante que o _userShopName seja carregado antes de construir o conteúdo da Home
    // Isso evita que os FutureBuilders de contagem tentem buscar dados com shopName nulo
    // O FutureBuilder dentro de _buildHomeContent() ainda é necessário para o nome do usuário
    // e para passar o userShopName para os _buildDashboardCard

    return BaseScaffold(
      appBar: AppBar(
        toolbarHeight: 80, // Aumentado para descer o nome e fugir da câmera frontal
        title: Image.asset(
          'assets/icon/meu_icone.png',
          height: 50,
          fit: BoxFit.contain,
        ),
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.secondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Agenda'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Clientes'),
          BottomNavigationBarItem(icon: Icon(Icons.design_services), label: 'Serviços'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Configurações'),
        ],
      ),
      // O FloatingActionButton foi movido para dentro da SchedulePage
    );
  }

  DateTimeRange _getRange() {
    if (_reportType == 'Diário') {
      return DateTimeRange(
        start: DateTime(_focusedDate.year, _focusedDate.month, _focusedDate.day),
        end: DateTime(_focusedDate.year, _focusedDate.month, _focusedDate.day, 23, 59, 59),
      );
    } else if (_reportType == 'Mensal') {
      return DateTimeRange(
        start: DateTime(_focusedDate.year, _focusedDate.month, 1),
        end: DateTime(_focusedDate.year, _focusedDate.month + 1, 0, 23, 59, 59),
      );
    } else {
      return DateTimeRange(
        start: DateTime(_focusedDate.year, 1, 1),
        end: DateTime(_focusedDate.year, 12, 31, 23, 59, 59),
      );
    }
  }

  String _getDailyBiblicalMessage() {
    final dayOfYear = DateTime.now().dayOfYear;
    return _biblicalMessages[dayOfYear % _biblicalMessages.length];
  }

  Widget _buildEarningsChart() {
    final range = _getRange();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _firebaseService.getEarningsStats(_userShopName ?? "", range.start, range.end),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("Sem dados financeiros para este período.", style: TextStyle(color: Colors.white54)));
        }

        final data = snapshot.data!;
        return Column(
          children: [
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: data.map((e) => e['total'] as double).reduce((a, b) => a > b ? a : b) * 1.2,
                  barGroups: data.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(toY: entry.value['total'], color: Colors.grey.shade800, width: 15),
                        BarChartRodData(toY: entry.value['ganho'], color: Theme.of(context).colorScheme.secondary, width: 15),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= data.length) return const Text('');
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(data[value.toInt()]['servico'].toString().substring(0, 3), style: const TextStyle(fontSize: 10)),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text("Legenda: Cinza (Total Previsto) | Dourado (Ganho Realizado)", style: TextStyle(fontSize: 10, color: Colors.white60)),
          ],
        );
      },
    );
  }

  Widget _buildHomeContent() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FutureBuilder<DocumentSnapshot>(
                    future: _firebaseService.getUserData(_firebaseService.currentUser?.uid ?? ""),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Text("Carregando...");
                      String nome = "Usuário";
                      if (snapshot.hasData && snapshot.data!.exists) {
                        var data = snapshot.data!.data() as Map<String, dynamic>;
                        nome = data['nome'] ?? "Usuário";
                        _userShopName = data['barberShopName'];
                      }
                      return Text(
                        "Seja Bem Vindo $nome!",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onBackground,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Gerencie sua barbearia de forma simples e profissional.",
                    style: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.7), fontSize: 16),
                  ),
                  const SizedBox(height: 25),
                  if (_userShopName != null)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.2,
                      children: [
                        _buildStatCard("Hoje", _firebaseService.getTodayAppointmentsCount(_userShopName!), Icons.event),
                        _buildStatCard("Clientes", _firebaseService.getClientsCount(_userShopName!), Icons.people),
                        _buildStatCard("Serviços", _firebaseService.getServicesCount(_userShopName!), Icons.content_cut),
                      ],
                    ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Relatório de Ganhos", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      DropdownButton<String>(
                        value: _reportType,
                        items: ['Diário', 'Mensal', 'Anual'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (val) => setState(() => _reportType = val!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _focusedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _focusedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month, size: 16),
                          const SizedBox(width: 8),
                          Text(_reportType == 'Diário' 
                              ? "${_focusedDate.day}/${_focusedDate.month}/${_focusedDate.year}"
                              : _reportType == 'Mensal' ? "${_focusedDate.month}/${_focusedDate.year}" : "${_focusedDate.year}"),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_userShopName == null)
                    const Center(child: CircularProgressIndicator())
                  else
                    _buildEarningsChart(),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.2)),
                    ),
                    child: Text(
                      _getDailyBiblicalMessage(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.9),
                        fontStyle: FontStyle.italic,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, Future<int> future, IconData icon) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.secondary),
            const SizedBox(height: 4),
            FutureBuilder<int>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 15, width: 15, child: CircularProgressIndicator(strokeWidth: 2));
                }
                return Text(
                  "${snapshot.data ?? 0}",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                );
              },
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(IconData icon, String title, int index) {
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: Card(
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.secondary),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ],
        ),
      ),
    );
  }
}