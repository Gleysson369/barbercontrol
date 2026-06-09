import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../widgets/base_scaffold.dart';
import '../utils/snackbar_manager.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final FirebaseService _firebaseService = FirebaseService();
  final _clienteController = TextEditingController();
  final _servicoController = TextEditingController();
  String? _userShopName;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final _searchController = TextEditingController(); // Novo controller para busca
  List<String> _selectedServices = []; // Lista para múltiplos serviços
  String _searchQuery = ""; // Query de busca
  String _selectedStatusFilter = 'Hoje'; // Filtro de status padrão agora é Hoje
  DateTime _filterDate = DateTime.now(); // Data de busca personalizada
  final ScrollController _serviceScrollController = ScrollController(); // Controller para a lista de serviços

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Excluir Agendamento"),
        content: const Text("Tem certeza que deseja remover este registro?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.red))), // Botão Cancelar em vermelho
          TextButton(
            onPressed: () async {
              await _firebaseService.deleteAgendamento(id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text("OK", style: TextStyle(color: Colors.green)), // Botão OK em verde
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
      return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.secondary, // Cor do texto no botão selecionado
              onPrimary: Theme.of(context).primaryColor, // Contraste do texto sobre o dourado
            ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      if (!mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: Theme.of(context).colorScheme.secondary, // Sua cor dourada
                onPrimary: Theme.of(context).primaryColor, // Contraste do texto sobre o dourado
              ),
            ),
            child: child!,
          );
        },
      );
      if (time != null) {
        setState(() {
          _selectedDate = date;
          _selectedTime = time;
        });
      }
    }
  }

  void _showFormDialog({String? docId, String? cliente, List<String>? servicos, DateTime? dataHora}) {
    _clienteController.text = cliente ?? "";
    _selectedServices = servicos != null ? List.from(servicos) : [];

    if (dataHora != null) {
      _selectedDate = dataHora;
      _selectedTime = TimeOfDay.fromDateTime(dataHora);
    } else {
      _selectedDate = null;
      _selectedTime = null;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Define a cor do texto baseada no tema para garantir visibilidade
          final Color dialogTextColor = Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white;

          return AlertDialog(
            title: Text(docId == null ? "Novo Agendamento" : "Editar Serviço"),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (docId == null) ...[
                    StreamBuilder<QuerySnapshot>(
                      stream: _firebaseService.getClientes(_userShopName ?? ""),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) return const Text("Erro ao carregar clientes");
                        if (!snapshot.hasData) return const LinearProgressIndicator();
                        
                        final docs = snapshot.data!.docs;
                        if (docs.isEmpty) {
                          return const Text("Nenhum cliente cadastrado.", 
                            style: TextStyle(color: Colors.orange, fontSize: 12));
                        }

                        return Autocomplete<String>(
                          initialValue: TextEditingValue(text: _clienteController.text),
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            if (textEditingValue.text == '') {
                              return const Iterable<String>.empty();
                            }
                            return docs
                                .map((doc) => doc['nome'] as String)
                                .where((String option) {
                              return option
                                  .toLowerCase()
                                  .contains(textEditingValue.text.toLowerCase());
                            });
                          },
                          onSelected: (String selection) {
                            setDialogState(() {
                              _clienteController.text = selection;
                            });
                          },
                          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              style: TextStyle(color: dialogTextColor),
                              decoration: InputDecoration(
                                labelText: "Nome do Cliente",
                                labelStyle: TextStyle(color: dialogTextColor),
                                prefixIcon: const Icon(Icons.person_search),
                              ),
                              onChanged: (val) {
                                _clienteController.text = val;
                              },
                            );
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 4.0,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxHeight: 200, maxWidth: 300),
                                  child: ListView.builder(
                                    padding: EdgeInsets.zero,
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    itemBuilder: (BuildContext context, int index) {
                                      final String option = options.elementAt(index);
                                      return ListTile(
                                        title: Text(option),
                                        onTap: () => onSelected(option),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  StreamBuilder<QuerySnapshot>(
                    stream: _firebaseService.getServicos(_userShopName ?? ""),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const Text("Erro ao carregar serviços");
                      if (!snapshot.hasData) return const LinearProgressIndicator();

                      final servicos = snapshot.data!.docs.where((doc) => doc['isAtivo'] == true).toList();

                      if (servicos.isEmpty) {
                        return const Text("Nenhum serviço ativo cadastrado.", 
                          style: TextStyle(color: Colors.orange, fontSize: 12));
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Selecione os Serviços:",
                              style: TextStyle(fontWeight: FontWeight.bold, color: dialogTextColor)),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.3),
                            child: Scrollbar(
                              controller: _serviceScrollController,
                              thumbVisibility: true,
                              child: ListView(
                                controller: _serviceScrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: servicos.map((doc) {
                                  final name = doc['nome'] as String;
                                  return CheckboxListTile(
                                    activeColor: Theme.of(context).colorScheme.secondary,
                                    checkColor: Theme.of(context).primaryColor,
                                    title: Text(name, style: TextStyle(color: dialogTextColor)),
                                    value: _selectedServices.contains(name),
                                    onChanged: (bool? checked) {
                                      setDialogState(() {
                                        if (checked == true) {
                                          _selectedServices.add(name);
                                        } else {
                                          _selectedServices.remove(name);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile( // Data e Hora agora sempre editáveis
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _selectedDate == null 
                        ? "Selecionar Data e Hora" 
                        : "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year} às ${_selectedTime!.format(context)}",
                      style: TextStyle(color: dialogTextColor),
                    ),
                    trailing: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.secondary),
                    onTap: () async {
                      await _pickDateTime();
                      setDialogState(() {}); // Atualiza o texto dentro do diálogo
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context), 
                child: Text(
                  "Cancelar", 
                  style: TextStyle(color: dialogTextColor),
                )
              ),
              ElevatedButton(
                onPressed: () async {
                  // Validação básica
                  if (_selectedServices.isEmpty || _selectedDate == null || _selectedTime == null ||
                      (docId == null && _clienteController.text.trim().isEmpty)) {
                    SnackBarManager.show("Por favor, preencha todos os campos e selecione a data/hora.", isError: true);
                    return;
                  }
                  
                  if (docId == null) {
                    final finalDateTime = DateTime(
                      _selectedDate!.year, _selectedDate!.month, _selectedDate!.day,
                      _selectedTime!.hour, _selectedTime!.minute,
                    );

                    // Verifica conflito antes de adicionar
                    final hasConflict = await _firebaseService.checkAppointmentConflict(
                      _userShopName ?? "", finalDateTime
                    );
                    if (hasConflict) {
                      SnackBarManager.show("Já existe um agendamento para esta data e hora.", isError: true);
                      return;
                    }

                    await _firebaseService.addAgendamento(
                      _clienteController.text, _selectedServices, _userShopName ?? "", finalDateTime
                    );
                  } else {
                    final finalDateTime = DateTime(
                      _selectedDate!.year, _selectedDate!.month, _selectedDate!.day,
                      _selectedTime!.hour, _selectedTime!.minute,
                    );

                    // Verifica conflito ao editar, excluindo o próprio agendamento
                    final hasConflict = await _firebaseService.checkAppointmentConflict(
                      _userShopName ?? "", finalDateTime, excludeDocId: docId
                    );
                    if (hasConflict) {
                      SnackBarManager.show("Já existe outro agendamento para esta data e hora.", isError: true);
                      return;
                    }

                    await _firebaseService.updateAgendamento(docId, _selectedServices, finalDateTime);
                  }
                  _clienteController.clear();
                  _servicoController.clear();
                  if (mounted) Navigator.pop(context);
                },
                child: Text(
                  "Salvar",
                  style: TextStyle(color: Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white),
                ),
              ),
            ],
          );
        }
      ),
    );
  }

  // Novo método para determinar o status do agendamento
  String _getAppointmentStatus(DateTime appointmentTime) {
    final now = DateTime.now();
    final difference = appointmentTime.difference(now);

    if (difference.isNegative) {
      return 'Passados';
    } else if (difference.inHours <= 1) {
      return 'Próximos (1h)';
    } else if (appointmentTime.day == now.day && appointmentTime.month == now.month && appointmentTime.year == now.year) {
      return 'Hoje';
    } else {
      return 'Futuros';
    }
  }

  Color _getAppointmentColor(DateTime appointmentTime) {
    final now = DateTime.now();
    final difference = appointmentTime.difference(now);

    if (difference.isNegative) {
      return Colors.yellow.shade700; // Agendamento passado
    } else if (difference.inHours <= 1) {
      return Colors.green.shade700; // Agendamento próximo (verde)
    } else if (difference.inHours <= 24) {
      return Colors.blue.shade700; // Agendamento para hoje/próximas 24h (azul)
    } else {
      return Colors.grey.shade800; // Agendamento futuro distante
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _serviceScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _firebaseService.getUserData(_firebaseService.currentUser?.uid ?? ""),
      builder: (context, userSnapshot) {
        if (userSnapshot.hasError) return const Center(child: Text("Erro de permissão no Firebase. Verifique as regras."));
        if (userSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const Center(
            child: Text(
              "Dados do usuário não encontrados no banco.\nPor favor, entre em contato com o suporte.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          );
        }
        
        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        _userShopName = userData['barberShopName'];

        return BaseScaffold(
          backgroundColor: Colors.transparent, // Permite ver o fundo da HomeScreen
          body: StreamBuilder<QuerySnapshot>(
            stream: _firebaseService.getAgendamentos(_userShopName ?? ""),
            builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    "Erro ao carregar dados.\nO administrador foi notificado.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              // Aplica filtros de busca e status
              final allDocs = snapshot.data!.docs;
              final filteredDocs = allDocs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final clienteNome = (data['cliente'] as String).toLowerCase();
                final appointmentDateTime = (data['data'] as Timestamp).toDate();
                final status = _getAppointmentStatus(appointmentDateTime);
                final bool isFinalizado = data['finalizado'] ?? false;

                // Não mostrar finalizados na tela principal
                if (isFinalizado) return false;

                // Filtro por nome
                final matchesSearch = clienteNome.contains(_searchQuery.toLowerCase());

                // Filtro por status
                bool matchesStatus = true;
                if (_selectedStatusFilter == 'Todos') {
                  matchesStatus = true;
                } else if (_selectedStatusFilter == 'Hoje') {
                  // Quando 'Hoje' é selecionado, queremos agendamentos 'Hoje' e 'Próximos (1h)', mas não 'Passados'
                  matchesStatus = (status == 'Hoje' || status == 'Próximos (1h)');
                } else {
                  matchesStatus = status == _selectedStatusFilter;
                }

                return matchesSearch && matchesStatus;
              }).toList();

              // SEPARAÇÃO: Vencidos vs Data Selecionada
              final now = DateTime.now();
              final todayStart = DateTime(now.year, now.month, now.day);
              
              final vencidos = filteredDocs.where((doc) {
                final date = (doc['data'] as Timestamp).toDate();
                return date.isBefore(todayStart);
              }).toList();

              final agendamentosDoDia = filteredDocs.where((doc) {
                final date = (doc['data'] as Timestamp).toDate();
                return date.day == _filterDate.day && 
                       date.month == _filterDate.month && 
                       date.year == _filterDate.year;
              }).toList();

              List<Widget> listItems = [];
              String? lastDateLabel;

              // Adiciona os campos de filtro no topo
              listItems.add(
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Busca por Data (Botão moderno)
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _filterDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) setState(() => _filterDate = picked);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Data: ${_filterDate.day}/${_filterDate.month}/${_filterDate.year}",
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              const Icon(Icons.calendar_month),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: "Buscar cliente...",
                          prefixIcon: const Icon(Icons.search, color: Colors.white70),
                          suffixIcon: _searchQuery.isNotEmpty 
                            ? IconButton(icon: const Icon(Icons.clear), onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = "");
                              }) 
                            : null,
                        ),
                        onChanged: (val) => setState(() => _searchQuery = val),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedStatusFilter,
                        decoration: const InputDecoration(labelText: "Filtrar por Status"),
                        items: <String>['Todos', 'Passados', 'Próximos (1h)', 'Hoje', 'Futuros']
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedStatusFilter = newValue!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              );

              // Seção de Vencidos
              if (vencidos.isNotEmpty) {
                listItems.add(const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text("⚠️ ATENDIMENTOS VENCIDOS", 
                    style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                ));
                for (var doc in vencidos) {
                  listItems.add(_buildAppointmentItem(doc));
                }
              }

              // Seção da Data Selecionada
              listItems.add(Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text("📅 AGENDAMENTOS DO DIA", 
                  style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 12)),
              ));

              if (agendamentosDoDia.isEmpty) {
                listItems.add(const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text("Nenhum agendamento para esta data.", style: TextStyle(color: Colors.white38)),
                  ),
                ));
              }

              for (var doc in agendamentosDoDia) {
                listItems.add(_buildAppointmentItem(doc));
              }

              return ListView(children: listItems); // Remove o padding aqui, já que os itens já têm padding
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showFormDialog(),
            backgroundColor: Theme.of(context).colorScheme.secondary,
            child: const Icon(Icons.add, color: Colors.black),
          ),
        );
      },
    );
  }

  // Widget extraído para evitar repetição e organizar o layout
  Widget _buildAppointmentItem(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final appointmentDateTime = (data['data'] as Timestamp).toDate();
    final cardColor = _getAppointmentColor(appointmentDateTime);
    final bool isVencido = cardColor == Colors.yellow.shade700;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Card(
          margin: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
          color: cardColor,
          child: ListTile(
            title: Text(
              data['cliente'] ?? "Cliente",
              style: TextStyle(color: isVencido ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['servico'] is List ? (data['servico'] as List).join(', ') : (data['servico'] ?? "Serviço"),
                  style: TextStyle(color: isVencido ? Colors.black87 : Colors.white70),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  "Horário: ${appointmentDateTime.hour.toString().padLeft(2, '0')}:${appointmentDateTime.minute.toString().padLeft(2, '0')}",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isVencido ? Colors.black : Colors.white),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botão Finalizar Atendimento
                IconButton(
                  icon: Icon(Icons.check_circle, color: isVencido ? Colors.black54 : Colors.greenAccent),
                  onPressed: () => _firebaseService.finalizarAgendamento(doc.id),
                  tooltip: "Finalizar Atendimento",
                ),
                IconButton(
                  icon: Icon(Icons.edit, color: isVencido ? Colors.black54 : Colors.white),
                  onPressed: () => _showFormDialog(
                    docId: doc.id,
                    cliente: data['cliente'],
                    servicos: data['servico'] != null ? List<String>.from(data['servico']) : null,
                    dataHora: appointmentDateTime,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _confirmDelete(doc.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}