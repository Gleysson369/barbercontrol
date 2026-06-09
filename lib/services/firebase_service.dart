import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/snackbar_manager.dart';
import 'package:google_sign_in/google_sign_in.dart'; // Nova dependência
import 'package:local_auth/local_auth.dart'; // Nova dependência
import 'notification_service.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Função central para log de falhas no terminal
  void _logError(String processo, dynamic error) {
    String userMessage = "Ocorreu um erro em: $processo";

    print("==================================================");
    print("⚠️ FALHA NO PROCESSO: $processo");
    print("⏰ MOMENTO: ${DateTime.now()}");
    
    if (error is FirebaseAuthException) {
      print("🔴 TIPO: Firebase Auth Error");
      print("ID DO ERRO: ${error.code}");
      print("MENSAGEM: ${error.message}");
      userMessage = _getFriendlyAuthMessage(error.code);
    } else if (error is FirebaseException) {
      print("🔴 TIPO: Firestore Error");
      print("ID DO ERRO: ${error.code}");
      print("MENSAGEM: ${error.message}");
      if (error.code == 'failed-precondition') {
        if (error.message?.contains('building') ?? false) {
          print("💡 DICA: O índice já está sendo criado. Aguarde a conclusão no console.");
          userMessage = "O sistema está sendo otimizado. Aguarde alguns minutos...";
        } else {
          print("💡 DICA: Isso geralmente significa que falta um ÍNDICE COMPOSTO no Firestore.");
          userMessage = "Erro de sincronização. O administrador foi avisado.";
        }
      } else if (error.code == 'permission-denied') {
        userMessage = "Você não tem permissão para realizar esta ação.";
      }
    } else {
      print("🔴 TIPO: Erro Desconhecido");
      print("DETALHE: $error");
    }
    print("==================================================");

    // Dispara o SnackBar Global
    SnackBarManager.show(userMessage);
  }

  String _getFriendlyAuthMessage(String code) {
    switch (code) {
      case 'user-not-found': return "Usuário não encontrado.";
      case 'wrong-password': return "Senha incorreta.";
      case 'email-already-in-use': return "Este e-mail já está sendo usado.";
      case 'weak-password': return "A senha escolhida é muito fraca.";
      case 'network-request-failed': return "Falha na conexão com a internet.";
      case 'user-cancelled-google-sign-in': return "O login com o Google foi cancelado."; // Novo erro
      default: return "Erro na autenticação. Tente novamente.";
    }
  }

  // --- AUTENTICAÇÃO ---
  // Novo método para redefinição de senha
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      _logError("Envio de Redefinição de Senha", e);
      rethrow;
    }
  }

  // Novo método para login com Google
  Future<UserCredential> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        // Usuário cancelou o login com o Google
        throw FirebaseAuthException(
          code: 'user-cancelled-google-sign-in',
          message: 'O usuário cancelou o login com o Google.',
        );
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } catch (e) {
      _logError("Login com Google", e);
      rethrow;
    }
  }

  // Novo método para autenticação local (biometria/senha do aparelho)
  Future<bool> authenticateWithBiometrics() async {
    final LocalAuthentication auth = LocalAuthentication();
    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Por favor, autentique-se para acessar o aplicativo',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false), // Permite fallback para senha do aparelho
      );
      return didAuthenticate;
    } catch (e) {
      _logError("Autenticação Biométrica", e);
      return false;
    }
  }

  // --- AUTENTICAÇÃO ---
  Future<UserCredential> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      _logError("Login de Usuário", e);
      rethrow;
    }
  }

  Future<void> register(String email, String password, String nome, String barberShopName, bool isMaster) async {
    print("Iniciando criação de usuário no Auth...");
    UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
      email: email, 
      password: password
    );
    print("Usuário criado no Auth com UID: ${userCredential.user?.uid}");

    // Se o registro de autenticação foi bem-sucedido, prossegue para o Firestore
    try {
      print("Tentando criar documento no Firestore...");
      await _db.collection('users').doc(userCredential.user!.uid).set({
        'nome': nome,
        'email': email,
        'barberShopName': barberShopName,
        'isAdmin': isMaster,
        'createdAt': FieldValue.serverTimestamp(),
      });
      print("Documento no Firestore criado com sucesso!");
    } catch (e) {
      _logError("Registro de Perfil no Firestore", e);
      // Garante que não existam contas no Auth sem documento correspondente no Firestore
      await userCredential.user?.delete(); // DESCOMENTE ESTA LINHA APÓS TESTAR AS REGRAS
      // Re-lança o erro para ser tratado pela camada de UI
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();

  User? get currentUser => _auth.currentUser;

  // --- BANCO DE DADOS (Firestore) ---

  // GET - Stream de agendamentos filtrado por barbearia
  Stream<QuerySnapshot> getAgendamentos(String barberShopName) {
    return _db.collection('agendamentos')
        .where('barberShopName', isEqualTo: barberShopName)
        .orderBy('data', descending: false)
        .snapshots()
        .handleError((e) {
          _logError("Leitura de Agendamentos (Stream)", e);
        });
  }

  // POST - Adicionar com vínculo à barbearia
  Future<void> addAgendamento(String cliente, List<String> servicos, String barberShopName, DateTime dataHora) async {
    try {
      await _db.collection('agendamentos').add({
        'cliente': cliente,
        'servico': servicos,
        'data': dataHora,
        'userId': currentUser?.uid,
        'barberShopName': barberShopName,
        'finalizado': false, // Novo campo para controle de status
      });

      // Agenda a notificação local para o dispositivo
      await NotificationService.scheduleNotification(
        id: dataHora.millisecondsSinceEpoch ~/ 1000,
        title: "Próximo Cliente: $cliente",
        body: "O atendimento de ${servicos.join(', ')} começará em 30 minutos.",
        scheduledDate: dataHora,
      );
    } catch (e) {
      _logError("Criação de Agendamento", e);
      rethrow;
    }
  }

  // PUSH/UPDATE - Editar
  Future<void> updateAgendamento(String id, List<String> novosServicos, DateTime novaDataHora) async {
    try {
      await _db.collection('agendamentos').doc(id).update({
        'servico': novosServicos,
        'data': novaDataHora,
      });
    } catch (e) {
      _logError("Atualização de Agendamento", e);
      rethrow;
    }
  }

  // Verifica se já existe um agendamento para a mesma barbearia na mesma data e hora
  Future<bool> checkAppointmentConflict(String barberShopName, DateTime dataHora, {String? excludeDocId}) async {
    Query query = _db.collection('agendamentos')
        .where('barberShopName', isEqualTo: barberShopName)
        .where('data', isEqualTo: dataHora);
    if (excludeDocId != null) { // Exclui o próprio agendamento ao editar
      query = query.where(FieldPath.documentId, isNotEqualTo: excludeDocId);
    }
    final snapshot = await query.get();
    return snapshot.docs.isNotEmpty;
  }

  // Finalizar agendamento (retirar da tela principal)
  Future<void> finalizarAgendamento(String id) async {
    try {
      await _db.collection('agendamentos').doc(id).update({'finalizado': true});
    } catch (e) {
      _logError("Finalização de Agendamento", e);
      rethrow;
    }
  }

  Future<DocumentSnapshot> getUserData(String uid) {
    return _db.collection('users').doc(uid).get();
  }

  // DELETE - Excluir
  Future<void> deleteAgendamento(String id) {
    return _db.collection('agendamentos').doc(id).delete();
  }

  // Exclusão de Conta Permanente
  Future<void> deleteUserAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _db.collection('users').doc(user.uid).delete();
        await user.delete();
      }
    } catch (e) {
      _logError("Exclusão de Conta", e);
      rethrow;
    }
  }

  // GET - Contagem de agendamentos para hoje
  Future<int> getTodayAppointmentsCount(String barberShopName) async {
    try {
      final now = DateTime.now();
      // Define o início e o fim do dia atual para a consulta
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      final snapshot = await _db.collection('agendamentos')
          .where('barberShopName', isEqualTo: barberShopName)
          .where('data', isGreaterThanOrEqualTo: startOfDay)
          .where('data', isLessThanOrEqualTo: endOfDay)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      _logError("Contagem de Agendamentos para Hoje", e);
      return 0;
    }
  }

  // GET - Contagem total de clientes
  Future<int> getClientsCount(String barberShopName) async {
    try {
      final snapshot = await _db.collection('clientes')
          .where('barberShopName', isEqualTo: barberShopName)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      _logError("Contagem de Clientes", e);
      return 0;
    }
  }

  // GET - Contagem total de serviços
  Future<int> getServicesCount(String barberShopName) async {
    try {
      final snapshot = await _db.collection('servicos')
          .where('barberShopName', isEqualTo: barberShopName)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      _logError("Contagem de Serviços", e);
      return 0;
    }
  }

  // --- CLIENTES ---
  // GET - Stream de clientes filtrado por barbearia
  Stream<QuerySnapshot> getClientes(String barberShopName) {
    return _db.collection('clientes')
        .where('barberShopName', isEqualTo: barberShopName)
        .orderBy('nome')
        .snapshots()
        .handleError((e) {
          _logError("Leitura de Clientes (Stream)", e);
        });
  }

  // POST - Adicionar cliente
  Future<void> addCliente(String nome, String email, String telefone, bool isWhatsapp, String barberShopName) async {
    try {
      await _db.collection('clientes').add({
        'nome': nome,
        'email': email,
        'telefone': telefone,
        'isWhatsapp': isWhatsapp,
        'barberShopName': barberShopName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logError("Criação de Cliente", e);
      rethrow;
    }
  }

  // UPDATE - Editar cliente
  Future<void> updateCliente(String id, String nome, String email, String telefone, bool isWhatsapp) async {
    try {
      await _db.collection('clientes').doc(id).update({
        'nome': nome,
        'email': email,
        'telefone': telefone,
        'isWhatsapp': isWhatsapp,
      });
    } catch (e) {
      _logError("Atualização de Cliente", e);
      rethrow;
    }
  }

  // DELETE - Excluir cliente
  Future<void> deleteCliente(String id) {
    return _db.collection('clientes').doc(id).delete();
  }

  // --- SERVIÇOS ---
  // GET - Stream de serviços filtrado por barbearia
  Stream<QuerySnapshot> getServicos(String barberShopName) {
    return _db.collection('servicos')
        .where('barberShopName', isEqualTo: barberShopName)
        .orderBy('nome')
        .snapshots()
        .handleError((e) {
          _logError("Leitura de Serviços (Stream)", e);
        });
  }

  // POST - Adicionar novo serviço
  Future<void> addServico(String nome, double preco, String duracao, String produtos, String adicionais, bool isAtivo, String barberShopName) async {
    try {
      await _db.collection('servicos').add({
        'nome': nome,
        'preco': preco,
        'duracao': duracao,
        'produtos': produtos,
        'adicionais': adicionais,
        'isAtivo': isAtivo,
        'barberShopName': barberShopName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logError("Criação de Serviço", e);
      rethrow;
    }
  }

  // UPDATE - Editar serviço
  Future<void> updateServico(String id, String nome, double preco, String duracao, String produtos, String adicionais, bool isAtivo) async {
    try {
      await _db.collection('servicos').doc(id).update({
        'nome': nome,
        'preco': preco,
        'duracao': duracao,
        'produtos': produtos,
        'adicionais': adicionais,
        'isAtivo': isAtivo,
      });
    } catch (e) {
      _logError("Atualização de Serviço", e);
      rethrow;
    }
  }

  // DELETE - Excluir serviço
  Future<void> deleteServico(String id) {
    return _db.collection('servicos').doc(id).delete();
  }

  // --- RELATÓRIOS E GANHOS ---
  Future<List<Map<String, dynamic>>> getEarningsStats(String shopName, DateTime start, DateTime end) async {
    try {
      final snapshot = await _db.collection('agendamentos')
          .where('barberShopName', isEqualTo: shopName)
          .where('data', isGreaterThanOrEqualTo: start)
          .where('data', isLessThanOrEqualTo: end)
          .get();

      // Mapa para agrupar dados por serviço: { "Corte": { "ganho": 0.0, "total": 0.0, "clientes": 0 } }
      Map<String, Map<String, dynamic>> stats = {};

      // Precisamos buscar os preços dos serviços para calcular os valores, 
      // já que o agendamento guarda apenas o nome do serviço.
      final servicosSnapshot = await _db.collection('servicos')
          .where('barberShopName', isEqualTo: shopName)
          .get();
      
      Map<String, double> precos = {
        for (var doc in servicosSnapshot.docs) doc['nome'] as String: (doc['preco'] as num).toDouble()
      };

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final bool finalizado = data['finalizado'] ?? false;
        final dynamic servicosRealizados = data['servico'];
        List<String> listaServicos = servicosRealizados is List 
            ? List<String>.from(servicosRealizados) 
            : [servicosRealizados.toString()];

        for (String s in listaServicos) {
          double preco = precos[s] ?? 0.0;
          if (!stats.containsKey(s)) {
            stats[s] = {'servico': s, 'ganho': 0.0, 'total': 0.0, 'clientes': 0};
          }
          
          stats[s]!['total'] += preco;
          stats[s]!['clientes'] += 1;
          if (finalizado) {
            stats[s]!['ganho'] += preco;
          }
        }
      }

      return stats.values.toList();
    } catch (e) {
      _logError("Geração de Estatísticas", e);
      return [];
    }
  }
}