import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme.dart';

import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/applications_screen.dart';
import 'screens/chat_list_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('SOS: main iniciou');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('SOS: Firebase inicializado');
  } on UnsupportedError catch (error) {
    // Plataformas ainda sem credenciais continuam podendo usar login Laravel.
    debugPrint(
      'SOS: autenticação Firebase indisponível nesta plataforma: $error',
    );
  }

  runApp(const SosTrabalhoApp());

  debugPrint('SOS: runApp executado');
}

class SosTrabalhoApp extends StatelessWidget {
  const SosTrabalhoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SOS Trabalho',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthGate(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/main': (_) => const MainScaffold(),
      },
    );
  }
}

/// Verifica a sessão salva ao abrir o aplicativo.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<bool> _sessionFuture = _restoreSession();

  Future<bool> _restoreSession() async {
    debugPrint('SOS: verificando sessão');

    final session = SessionService();

    try {
      final token = await session.getToken();

      debugPrint('SOS: consulta do token concluída');

      if (token == null || token.isEmpty) {
        debugPrint('SOS: nenhum token encontrado');
        return false;
      }

      debugPrint('SOS: consultando usuário no Laravel');

      final response = await ApiService(session: session).me();

      debugPrint('SOS: resposta do Laravel recebida');

      final user = response['user'];

      if (user is! Map) {
        debugPrint('SOS: usuário inválido');
        await session.clear();
        return false;
      }

      await session.updateUser(Map<String, dynamic>.from(user));

      debugPrint('SOS: sessão restaurada com sucesso');

      return true;
    } on DioException catch (error) {
      debugPrint('SOS: erro Dio: ${error.message}');
      debugPrint('SOS: status HTTP: ${error.response?.statusCode}');

      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        await session.clear();
        debugPrint('SOS: sessão inválida, credenciais apagadas');
      }

      return false;
    } catch (error) {
      debugPrint('SOS: erro inesperado: $error');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        debugPrint('SOS: verificação finalizada');

        return snapshot.data == true
            ? const MainScaffold()
            : const SplashScreen();
      },
    );
  }
}

/// Scaffold principal com navegação entre as abas.
class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _index = 0;
  int _previousIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late final _pages = <Widget>[
    HomeScreen(onOpenMenu: _openMenu),
    SearchScreen(),
    ApplicationsScreen(),
    ChatListScreen(),
    ChatbotScreen(onExit: _leaveChatbotTab),
    ProfileScreen(),
  ];

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();

  void _selectPage(int index) {
    if (index == _index) return;
    setState(() {
      _previousIndex = _index;
      _index = index;
    });
  }

  void _leaveChatbotTab() {
    _selectPage(_previousIndex == 4 ? 0 : _previousIndex);
  }

  Future<void> _selectPageFromDrawer(
    BuildContext drawerContext,
    int index,
  ) async {
    final openAssistantAsPage =
        index == 4 && MediaQuery.sizeOf(drawerContext).width < 900;
    Navigator.of(drawerContext).pop();
    if (openAssistantAsPage) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const ChatbotScreen()));
      return;
    }
    _selectPage(index);
  }

  Widget _drawerItem(
    BuildContext drawerContext,
    int index,
    IconData icon,
    String label,
  ) => ListTile(
    selected: _index == index,
    leading: Icon(icon),
    title: Text(label),
    onTap: () => _selectPageFromDrawer(drawerContext, index),
  );

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.brand, AppColors.navy],
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.work_outline_rounded, color: Colors.white),
                    SizedBox(height: 10),
                    Text(
                      'SOS Trabalho',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Navegue pela sua conta',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  children: [
                    _drawerItem(context, 0, Icons.home_outlined, 'Início'),
                    _drawerItem(
                      context,
                      1,
                      Icons.search_rounded,
                      'Buscar vagas',
                    ),
                    _drawerItem(
                      context,
                      2,
                      Icons.assignment_outlined,
                      'Candidaturas',
                    ),
                    _drawerItem(
                      context,
                      3,
                      Icons.chat_bubble_outline_rounded,
                      'Mensagens',
                    ),
                    _drawerItem(
                      context,
                      4,
                      Icons.smart_toy_outlined,
                      'Assistente SOS',
                    ),
                    _drawerItem(
                      context,
                      5,
                      Icons.person_outline_rounded,
                      'Meu perfil',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Row(
        children: [
          if (isDesktop)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _selectPage,
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: Text('Início'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.search),
                  selectedIcon: Icon(Icons.search),
                  label: Text('Buscar'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: Text('Candidaturas'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  selectedIcon: Icon(Icons.chat_bubble),
                  label: Text('Mensagens'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.smart_toy_outlined),
                  selectedIcon: Icon(Icons.smart_toy),
                  label: Text('Assistente'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: Text('Perfil'),
                ),
              ],
            ),
          if (isDesktop) const VerticalDivider(width: 1),
          Expanded(child: _pages[_index]),
        ],
      ),
      floatingActionButton: isDesktop
          ? null
          : FloatingActionButton.extended(
              heroTag: 'sos-assistant-global',
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ChatbotScreen())),
              icon: const Icon(Icons.smart_toy_outlined),
              label: const Text('Assistente'),
            ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _index == 5 ? 4 : _index,
              onDestinationSelected: (i) => _selectPage(i == 4 ? 5 : i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: 'Início',
                ),
                NavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'Buscar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  label: 'Candidaturas',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  label: 'Chat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  label: 'Perfil',
                ),
              ],
            ),
    );
  }
}
