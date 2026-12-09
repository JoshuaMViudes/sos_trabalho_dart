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
import 'screens/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('SOS: main iniciou');

  final firebaseOptions = DefaultFirebaseOptions.currentPlatform;

  debugPrint('FIREBASE PROJECT: ${firebaseOptions.projectId}');
  debugPrint('FIREBASE APP: ${firebaseOptions.appId}');
  debugPrint('FIREBASE API KEY LENGTH: ${firebaseOptions.apiKey.length}');

  await Firebase.initializeApp(options: firebaseOptions);

  debugPrint('SOS: Firebase inicializado');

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

  final _pages = const [
    HomeScreen(),
    SearchScreen(),
    ApplicationsScreen(),
    ChatListScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      body: Row(
        children: [
          if (isDesktop)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) {
                setState(() => _index = i);
              },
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
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) {
                setState(() => _index = i);
              },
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
