import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firebase_service.dart';
import '../widgets/base_scaffold.dart';
import '../utils/snackbar_manager.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  final FirebaseService _firebaseService = FirebaseService();
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _searchController = TextEditingController();
  bool _isWhatsapp = true;
  String _searchQuery = "";
  String? _userShopName;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final doc = await _firebaseService.getUserData(_firebaseService.currentUser?.uid ?? "");
    if (doc.exists && mounted) {
      setState(() => _userShopName = doc.get('barberShopName'));
    }
  }

  // Método para abrir o WhatsApp
  Future<void> _contactWhatsApp(String phone) async {
    // Remove caracteres não numéricos
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    // Formato internacional (assumindo +55 para Brasil se não houver código)
    final whatsappUrl = Uri.parse("https://wa.me/55$cleanPhone");
    
    try {
      if (!await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication)) {
        SnackBarManager.show("Não foi possível abrir o WhatsApp", isError: true);
      }
    } catch (e) {
      SnackBarManager.show("Erro ao tentar abrir o aplicativo de mensagem", isError: true);
    }
  }

  // Método para abrir o E-mail
  Future<void> _contactEmail(String email) async {
    if (email.isEmpty) return;
    final emailUri = Uri.parse("mailto:$email?subject=Contato Barber Control");
    
    try {
      if (!await launchUrl(emailUri)) {
        SnackBarManager.show("Nenhum aplicativo de e-mail encontrado", isError: true);
      }
    } catch (e) {
      SnackBarManager.show("Erro ao tentar abrir o e-mail", isError: true);
    }
  }

  void _confirmDeleteClient(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Excluir Cliente"),
        content: const Text("Deseja realmente excluir este cliente?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await _firebaseService.deleteCliente(id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Excluir", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showClientForm({String? docId, Map<String, dynamic>? data}) {
    _nomeController.text = data?['nome'] ?? "";
    _emailController.text = data?['email'] ?? "";
    _phoneController.text = data?['telefone'] ?? "";
    _isWhatsapp = data?['isWhatsapp'] ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(docId == null ? "Novo Cliente" : "Editar Cliente"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: _nomeController, decoration: const InputDecoration(labelText: "Nome")),
                  const SizedBox(height: 16),
                  TextField(controller: _emailController, decoration: const InputDecoration(labelText: "E-mail"), keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 16),
                  TextField(controller: _phoneController, decoration: const InputDecoration(labelText: "Telefone"), keyboardType: TextInputType.phone),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text("Possui WhatsApp?"),
                      const Spacer(),
                      Switch(
                        value: _isWhatsapp,
                        onChanged: (val) => setDialogState(() => _isWhatsapp = val),
                        activeColor: Theme.of(context).colorScheme.secondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.red))),
              ElevatedButton(
                onPressed: () async {
                  if (_nomeController.text.trim().isEmpty || _phoneController.text.trim().isEmpty) {
                    SnackBarManager.show("Nome e telefone são obrigatórios.", isError: true);
                    return;
                  }
                  if (docId == null) {
                    await _firebaseService.addCliente(
                      _nomeController.text.trim(),
                      _emailController.text.trim(),
                      _phoneController.text.trim(),
                      _isWhatsapp,
                      _userShopName ?? "",
                    );
                  } else {
                    await _firebaseService.updateCliente(
                      docId,
                      _nomeController.text.trim(),
                      _emailController.text.trim(),
                      _phoneController.text.trim(),
                      _isWhatsapp,
                    );
                  }
                  if (mounted) Navigator.pop(context);
                },
                child: const Text("Salvar"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se ainda estiver carregando o nome da barbearia, mostra o loading
    if (_userShopName == null) return const Center(child: CircularProgressIndicator());

    return BaseScaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Buscar cliente por nome...",
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    suffixIcon: _searchQuery.isNotEmpty 
                      ? IconButton(icon: const Icon(Icons.clear), onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = "");
                        }) 
                      : null,
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firebaseService.getClientes(_userShopName ?? ""),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const Center(child: Text("Erro ao carregar clientes", style: TextStyle(color: Colors.white70)));
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                    final clients = snapshot.data!.docs.where((doc) {
                      final nome = (doc.get('nome') as String).toLowerCase();
                      return nome.contains(_searchQuery);
                    }).toList();

                    if (clients.isEmpty) return const Center(child: Text("Nenhum cliente encontrado.", style: TextStyle(color: Colors.white70)));

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        int crossAxisCount = constraints.maxWidth < 600 ? 1 : (constraints.maxWidth < 1000 ? 2 : 3);
                        return GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 100, // Aumentado levemente para comportar os novos botões
                          ),
                          itemCount: clients.length,
                          itemBuilder: (context, index) {
                            final data = clients[index].data() as Map<String, dynamic>;
                            final bool hasWhatsapp = data['isWhatsapp'] ?? false;
                            return Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.secondary,
                                  child: Text(data['nome'][0].toUpperCase(), style: const TextStyle(color: Colors.black)),
                                ),
                                title: Text(data['nome'], style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), overflow: TextOverflow.ellipsis),
                                subtitle: Text("${data['telefone']} ${data['isWhatsapp'] ? '(WhatsApp)' : ''}", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)), overflow: TextOverflow.ellipsis),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.message, color: hasWhatsapp ? Colors.green : Colors.grey, size: 20),
                                      onPressed: () => _contactWhatsApp(data['telefone']),
                                      tooltip: "WhatsApp",
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.email, color: Colors.orangeAccent, size: 20),
                                      onPressed: () => _contactEmail(data['email'] ?? ""),
                                      tooltip: "E-mail",
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                      onPressed: () => _showClientForm(docId: clients[index].id, data: data),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                      onPressed: () => _confirmDeleteClient(clients[index].id),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      }
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showClientForm(),
            backgroundColor: Theme.of(context).colorScheme.secondary,
            child: const Icon(Icons.person_add, color: Colors.black),
          ),
        );
  }
}