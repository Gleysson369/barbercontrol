import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../widgets/base_scaffold.dart';
import '../utils/snackbar_manager.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  final FirebaseService _firebaseService = FirebaseService();
  final _nomeController = TextEditingController();
  final _precoController = TextEditingController();
  final _duracaoController = TextEditingController();
  final _produtosController = TextEditingController();
  final _adicionaisController = TextEditingController();
  final _searchController = TextEditingController();
  bool _isAtivo = true;
  String _searchQuery = "";
  String _selectedStatusFilter = 'Ativo'; // Filtro de status fixado em Ativo por padrão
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

  void _showServiceForm({String? docId, Map<String, dynamic>? data}) {
    _nomeController.text = data?['nome'] ?? "";
    _precoController.text = data?['preco']?.toString() ?? "";
    _duracaoController.text = data?['duracao'] ?? "";
    _produtosController.text = data?['produtos'] ?? "";
    _adicionaisController.text = data?['adicionais'] ?? "";
    _isAtivo = data?['isAtivo'] ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(docId == null ? "Novo Serviço" : "Editar Serviço"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: _nomeController, decoration: const InputDecoration(labelText: "Nome do Serviço")),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _precoController, decoration: const InputDecoration(labelText: "Preço (R\$)"), keyboardType: TextInputType.number)),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: _duracaoController, decoration: const InputDecoration(labelText: "Duração (Ex: 30min)"))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _produtosController, decoration: const InputDecoration(labelText: "Produtos Utilizados")),
                  const SizedBox(height: 12),
                  TextField(controller: _adicionaisController, decoration: const InputDecoration(labelText: "Adicionais/Observações")),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text("Serviço Ativo?"),
                    value: _isAtivo,
                    activeColor: Theme.of(context).colorScheme.secondary,
                    onChanged: (val) => setDialogState(() => _isAtivo = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.red))),
              ElevatedButton(
                onPressed: () async {
                  if (_nomeController.text.isEmpty || _precoController.text.isEmpty) {
                    SnackBarManager.show("Nome e Preço são obrigatórios.", isError: true);
                    return;
                  }
                  final preco = double.tryParse(_precoController.text) ?? 0.0;
                  
                  if (docId == null) {
                    await _firebaseService.addServico(
                      _nomeController.text.trim(), preco, _duracaoController.text.trim(),
                      _produtosController.text.trim(), _adicionaisController.text.trim(),
                      _isAtivo, _userShopName ?? "",
                    );
                  } else {
                    await _firebaseService.updateServico(
                      docId, _nomeController.text.trim(), preco, _duracaoController.text.trim(),
                      _produtosController.text.trim(), _adicionaisController.text.trim(), _isAtivo,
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
    if (_userShopName == null) return const Center(child: CircularProgressIndicator());

    return BaseScaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Buscar serviço...",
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
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedStatusFilter,
                  decoration: const InputDecoration(labelText: "Filtrar por Status"),
                  items: <String>['Ativo', 'Inativo', 'Todos']
                      .map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedStatusFilter = val!;
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firebaseService.getServicos(_userShopName ?? ""),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("Erro ao carregar serviços"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final filteredDocs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nome = (data['nome'] as String).toLowerCase();
                  final bool isAtivo = data['isAtivo'] ?? true;

                  final matchesSearch = nome.contains(_searchQuery);
                  
                  bool matchesStatus = true;
                  if (_selectedStatusFilter == 'Ativo') {
                    matchesStatus = isAtivo;
                  } else if (_selectedStatusFilter == 'Inativo') {
                    matchesStatus = !isAtivo;
                  }

                  return matchesSearch && matchesStatus;
                }).toList();

                if (filteredDocs.isEmpty) return const Center(child: Text("Nenhum serviço cadastrado.", style: TextStyle(color: Colors.white70)));

                return LayoutBuilder(
                  builder: (context, constraints) {
                    int crossAxisCount = constraints.maxWidth < 600 ? 1 : (constraints.maxWidth < 1000 ? 2 : 3);
                    return GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: 100, // Altura fixa para manter o padrão de lista em grid
                      ),
                      itemCount: filteredDocs.length,
                      itemBuilder: (context, index) {
                        final doc = filteredDocs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final bool ativo = data['isAtivo'] ?? true;

                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: ativo ? Theme.of(context).colorScheme.secondary : Colors.grey,
                              child: Icon(Icons.cut, color: ativo ? Colors.black : Colors.white),
                            ),
                            title: Text(
                              data['nome'], 
                              style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              "R\$ ${data['preco']} | ${data['duracao']}\nStatus: ${ativo ? 'Ativo' : 'Inativo'}",
                              style: TextStyle(color: ativo ? Theme.of(context).colorScheme.onSurface.withOpacity(0.7) : Colors.redAccent),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                  onPressed: () => _showServiceForm(docId: doc.id, data: data),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text("Excluir Serviço"),
                                        content: const Text("Deseja realmente excluir este serviço?"),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
                                          TextButton(
                                            onPressed: () {
                                              _firebaseService.deleteServico(doc.id);
                                              Navigator.pop(context);
                                            },
                                            child: const Text("Excluir", style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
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
        onPressed: () => _showServiceForm(),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }
}