import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';
import '../utils/validators.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _totpCtrl = TextEditingController();
  final _api = ApiService();
  final _session = SessionService();

  bool _loading = false;
  bool _obscure = true;
  bool _adminMode = false;
  FirebaseAuth? get _firebaseAuth =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _totpCtrl.dispose();
    super.dispose();
  }

  String _errorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) return message;

      final errors = data['errors'];
      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
        }
      }
    }

    if (error.response == null) {
      return 'Não foi possível conectar ao servidor. Confira se o Laravel está aberto.';
    }

    return 'Não foi possível entrar. Tente novamente.';
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final data = _adminMode
          ? await _api.adminLogin(
              email: _emailCtrl.text,
              password: _passCtrl.text,
              code: _totpCtrl.text,
            )
          : await _api.login(email: _emailCtrl.text, password: _passCtrl.text);

      final token = data['token'];
      final user = data['user'];

      if (token is! String || user is! Map) {
        throw Exception('Resposta inválida recebida do servidor.');
      }

      await _session.save(token: token, user: Map<String, dynamic>.from(user));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bem-vindo, ${user['name'] ?? 'usuário'}!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacementNamed(context, '/main');
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_errorMessage(error)),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao processar o login: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Map<String, String>?> _collectPhoneProfile() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final profile = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Finalize seu cadastro'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Não encontramos uma conta vinculada a este telefone. Informe seus dados para criar sua conta SOS Trabalho.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: nameController,
                maxLength: 1000,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome completo'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe seu nome.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: emailController,
                maxLength: 60,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-mail de contato',
                ),
                validator: (value) =>
                    value == null ||
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value.trim())
                    ? 'Informe um e-mail válido.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, {
                  'name': nameController.text.trim(),
                  'email': emailController.text.trim(),
                });
              }
            },
            child: const Text('Criar conta'),
          ),
        ],
      ),
    );
    nameController.dispose();
    emailController.dispose();
    return profile;
  }

  Future<void> _finishFirebaseLogin(User firebaseUser, String provider) async {
    final idToken = await firebaseUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('O Firebase não forneceu um token de acesso.');
    }
    Map<String, dynamic> data;
    try {
      data = await _api.firebaseExchange(idToken: idToken, provider: provider);
    } on DioException catch (error) {
      final responseData = error.response?.data;
      if (provider != 'phone' ||
          error.response?.statusCode != 409 ||
          responseData is! Map ||
          responseData['requires_profile'] != true) {
        rethrow;
      }
      final profile = await _collectPhoneProfile();
      if (profile == null) {
        await _firebaseAuth?.signOut();
        throw Exception(
          'Cadastro cancelado. Nenhuma conta SOS Trabalho foi criada.',
        );
      }
      data = await _api.firebaseExchange(
        idToken: idToken,
        provider: provider,
        profile: profile,
      );
    }
    final token = data['token'];
    final user = data['user'];
    if (token is! String || user is! Map) {
      throw Exception('Resposta inválida do servidor Laravel.');
    }
    await _session.save(token: token, user: Map<String, dynamic>.from(user));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Bem-vindo, ${user['name'] ?? 'usuário'}!')),
    );
    Navigator.pushReplacementNamed(context, '/main');
  }

  Future<void> _loginGoogle() async {
    if (_loading || _adminMode) return;
    final auth = _firebaseAuth;
    if (auth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login Google não está configurado nesta plataforma.'),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final credential = await auth.signInWithProvider(GoogleAuthProvider());
      final user = credential.user;
      if (user == null) throw Exception('O Google não retornou um usuário.');
      await _finishFirebaseLogin(user, 'google');
    } on FirebaseAuthException catch (e) {
      try {
        await auth.signOut();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Falha no login com Google.')),
        );
      }
    } on DioException catch (e) {
      try {
        await auth.signOut();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(e))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginPhone() async {
    if (_loading || _adminMode) return;
    final auth = _firebaseAuth;
    if (auth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Login por telefone não está configurado nesta plataforma.',
          ),
        ),
      );
      return;
    }
    final phoneController = TextEditingController(text: '+55');
    final phone = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Entrar por SMS'),
        content: TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Telefone com DDD',
            hintText: '+5511999999999',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, phoneController.text.trim()),
            child: const Text('Enviar código'),
          ),
        ],
      ),
    );
    phoneController.dispose();
    if (phone == null || phone.replaceAll(RegExp(r'\D'), '').length < 12) {
      return;
    }

    setState(() => _loading = true);
    try {
      final credential = await _requestPhoneCredential(phone, auth);
      final result = await auth.signInWithCredential(credential);
      if (result.user == null) {
        throw Exception('Não foi possível confirmar o telefone.');
      }
      await _finishFirebaseLogin(result.user!, 'phone');
    } on FirebaseAuthException catch (e) {
      try {
        await auth.signOut();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Falha na autenticação por SMS.'),
          ),
        );
      }
    } on DioException catch (e) {
      try {
        await auth.signOut();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(e))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<PhoneAuthCredential> _requestPhoneCredential(
    String phone,
    FirebaseAuth auth,
  ) async {
    final completer = Completer<PhoneAuthCredential>();
    var codeSentReceived = false;
    await auth.verifyPhoneNumber(
      phoneNumber: phone,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) {
        if (!completer.isCompleted) completer.complete(credential);
      },
      verificationFailed: (error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
      codeSent: (verificationId, _) async {
        codeSentReceived = true;
        if (completer.isCompleted || !mounted) return;
        final controller = TextEditingController();
        final code = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Código de verificação'),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Código recebido por SMS',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, controller.text.trim()),
                child: const Text('Confirmar'),
              ),
            ],
          ),
        );
        controller.dispose();
        if (completer.isCompleted) return;
        if (code == null || code.length != 6) {
          completer.completeError(
            FirebaseAuthException(
              code: 'sms-code-cancelled',
              message: 'Verificação por SMS cancelada.',
            ),
          );
        } else {
          completer.complete(
            PhoneAuthProvider.credential(
              verificationId: verificationId,
              smsCode: code,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        // O timeout de leitura automática não invalida o SMS digitado manualmente.
        // Só encerra o fluxo se o Firebase nem sequer tiver enviado o callback codeSent.
        if (!codeSentReceived && !completer.isCompleted) {
          completer.completeError(
            FirebaseAuthException(
              code: 'sms-timeout',
              message:
                  'Não foi possível iniciar a verificação por SMS. Tente novamente.',
            ),
          );
        }
      },
    );
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entrar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Bem-vindo de volta!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Acesse sua conta para continuar',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  decoration: InputDecoration(
                    hintText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  validator: Validators.password,
                  decoration: InputDecoration(
                    hintText: 'Senha',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _adminMode,
                  onChanged: _loading
                      ? null
                      : (value) => setState(() => _adminMode = value),
                  title: const Text('Acesso administrativo'),
                  subtitle: const Text('Exige senha e código do Authenticator'),
                ),
                if (_adminMode) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _totpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    validator: (value) =>
                        _adminMode &&
                            (value == null ||
                                !RegExp(r'^\d{6}$').hasMatch(value))
                        ? 'Informe o código de 6 dígitos.'
                        : null,
                    decoration: const InputDecoration(
                      hintText: 'Código autenticador',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: const Text('Esqueci minha senha'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Entrar',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: const [
                    Expanded(child: Divider()),
                    Padding(padding: EdgeInsets.all(8), child: Text('ou')),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _loading || _adminMode ? null : _loginGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  label: const Text('Continuar com Google'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _loading || _adminMode ? null : _loginPhone,
                  icon: const Icon(Icons.sms_outlined),
                  label: const Text('Entrar com telefone (SMS)'),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Não tem conta?'),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, '/signup'),
                      child: const Text('Cadastre-se'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
