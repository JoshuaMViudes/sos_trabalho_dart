import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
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
  bool _requiresAdminTotp = false;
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

  void _onCredentialsChanged(String _) {
    if (!_requiresAdminTotp) return;
    setState(() {
      _requiresAdminTotp = false;
      _totpCtrl.clear();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final data = _requiresAdminTotp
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
      Navigator.pushNamedAndRemoveUntil(context, '/main', (_) => false);
    } on DioException catch (error) {
      if (!mounted) return;
      final responseData = error.response?.data;
      if (!_requiresAdminTotp &&
          responseData is Map &&
          responseData['requires_admin_totp'] == true) {
        setState(() {
          _requiresAdminTotp = true;
          _totpCtrl.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Senha confirmada. Informe o código de 6 dígitos do Authenticator.',
            ),
          ),
        );
        return;
      }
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
    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PhoneProfileDialog(),
    );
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
      if (!mounted) return;
      debugPrint('SOS Firebase: enviando dados do novo perfil ao Laravel');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Criando sua conta com segurança…'),
          duration: Duration(seconds: 4),
        ),
      );
      try {
        data = await _api.firebaseExchange(
          idToken: idToken,
          provider: provider,
          profile: profile,
        );
        debugPrint('SOS Firebase: cadastro criado no Laravel');
      } on DioException catch (error) {
        debugPrint(
          'SOS Firebase: cadastro recusado pelo Laravel (HTTP ${error.response?.statusCode ?? 'sem resposta'})',
        );
        rethrow;
      }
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
    Navigator.pushNamedAndRemoveUntil(context, '/main', (_) => false);
  }

  Future<void> _loginGoogle() async {
    if (_loading || _requiresAdminTotp) return;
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
    if (_loading || _requiresAdminTotp) return;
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
    final phone = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PhoneNumberDialog(),
    );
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_phoneAuthErrorMessage(e))));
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

  String _phoneAuthErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'operation-not-allowed':
        return 'O login por telefone está desativado no Firebase. Ative Telefone em Authentication > Método de login.';
      case 'sms-region-not-allowed':
        return 'O Firebase bloqueou o envio para o Brasil. Em Authentication > Configurações, permita SMS para a região Brasil (+55).';
      case 'too-many-requests':
        return 'O Firebase limitou temporariamente as tentativas. Aguarde um pouco antes de tentar de novo.';
      case 'invalid-phone-number':
        return 'Confira o telefone com código do país e DDD, por exemplo +55 14 99999-9999.';
      case 'quota-exceeded':
        return 'A cota de SMS do Firebase foi atingida. Use um telefone de teste configurado no Console.';
      default:
        return error.message ??
            'Falha na autenticação por SMS (${error.code}).';
    }
  }

  Future<PhoneAuthCredential> _requestPhoneCredential(
    String phone,
    FirebaseAuth auth,
  ) async {
    final completer = Completer<PhoneAuthCredential>();
    var codeSentReceived = false;
    var verificationExpired = false;
    // Firebase permite desativar Play Integrity/reCAPTCHA em testes, mas apenas
    // para números fictícios cadastrados no Console. Nunca aplicar em release.
    if (kDebugMode) {
      debugPrint('SOS SMS: preparando modo de teste do Firebase');
      await auth.setSettings(appVerificationDisabledForTesting: true);
    }
    debugPrint('SOS SMS: iniciando verificação');
    await auth
        .verifyPhoneNumber(
          phoneNumber: phone,
          timeout: const Duration(seconds: 60),
          verificationCompleted: (credential) {
            debugPrint('SOS SMS: verificação automática concluída');
            if (!verificationExpired && !completer.isCompleted) {
              completer.complete(credential);
            }
          },
          verificationFailed: (error) {
            debugPrint('SOS SMS: Firebase recusou verificação (${error.code})');
            if (!verificationExpired && !completer.isCompleted) {
              completer.completeError(error);
            }
          },
          codeSent: (verificationId, _) async {
            codeSentReceived = true;
            debugPrint('SOS SMS: callback de código recebido');
            if (verificationExpired || completer.isCompleted || !mounted) {
              return;
            }
            final code = await showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (_) => const _PhoneVerificationCodeDialog(),
            );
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
            debugPrint('SOS SMS: tempo de leitura automática esgotado');
            // O timeout de leitura automática não invalida o SMS digitado manualmente.
            // Só encerra o fluxo se o Firebase nem sequer tiver enviado o callback codeSent.
            if (!verificationExpired &&
                !codeSentReceived &&
                !completer.isCompleted) {
              completer.completeError(
                FirebaseAuthException(
                  code: 'sms-timeout',
                  message:
                      'Não foi possível iniciar a verificação por SMS. Tente novamente.',
                ),
              );
            }
          },
        )
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            verificationExpired = true;
            debugPrint('SOS SMS: timeout ao iniciar solicitação');
            throw FirebaseAuthException(
              code: 'sms-request-timeout',
              message:
                  'O Firebase demorou para iniciar o SMS. Confira a conexão e a configuração de telefone no Firebase e tente novamente.',
            );
          },
        );
    return completer.future.timeout(
      const Duration(seconds: 75),
      onTimeout: () {
        verificationExpired = true;
        debugPrint('SOS SMS: timeout aguardando código ou verificação');
        throw FirebaseAuthException(
          code: 'sms-timeout',
          message:
              'A verificação por SMS demorou demais. Confira a conexão e use um telefone de teste configurado no Firebase durante a apresentação.',
        );
      },
    );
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
                  onChanged: _onCredentialsChanged,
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
                  onChanged: _onCredentialsChanged,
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
                if (_requiresAdminTotp) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _totpCtrl,
                    autofocus: _requiresAdminTotp,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    validator: (value) =>
                        _requiresAdminTotp &&
                            (value == null ||
                                !RegExp(r'^\d{6}$').hasMatch(value))
                        ? 'Informe o código de 6 dígitos.'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Código do Authenticator',
                      hintText: '000000',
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
                  onPressed: _loading || _requiresAdminTotp
                      ? null
                      : _loginGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  label: const Text('Continuar com Google'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _loading || _requiresAdminTotp
                      ? null
                      : _loginPhone,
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

class _PhoneProfileDialog extends StatefulWidget {
  const _PhoneProfileDialog();

  @override
  State<_PhoneProfileDialog> createState() => _PhoneProfileDialogState();
}

class _PhoneProfileDialogState extends State<_PhoneProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Finalize seu cadastro'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Não encontramos uma conta vinculada a este telefone. Informe seus dados para criar sua conta SOS Trabalho.',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _nameController,
            maxLength: 255,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Nome completo'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Informe seu nome.'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _emailController,
            maxLength: 60,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'E-mail de contato'),
            validator: (value) =>
                value == null ||
                    !RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    ).hasMatch(value.trim())
                ? 'Informe um e-mail válido.'
                : null,
            onFieldSubmitted: (_) => _submit(),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Criar conta')),
    ],
  );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    Navigator.pop(context, {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
    });
  }
}

class _PhoneNumberDialog extends StatefulWidget {
  const _PhoneNumberDialog();

  @override
  State<_PhoneNumberDialog> createState() => _PhoneNumberDialogState();
}

class _PhoneNumberDialogState extends State<_PhoneNumberDialog> {
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: '+55');
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Entrar por SMS'),
    content: TextField(
      controller: _phoneController,
      autofocus: true,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      decoration: const InputDecoration(
        labelText: 'Telefone com DDD',
        hintText: '+5511999999999',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Enviar código')),
    ],
  );

  void _submit() {
    Navigator.of(context).pop(_phoneController.text.trim());
  }
}

class _PhoneVerificationCodeDialog extends StatefulWidget {
  const _PhoneVerificationCodeDialog();

  @override
  State<_PhoneVerificationCodeDialog> createState() =>
      _PhoneVerificationCodeDialogState();
}

class _PhoneVerificationCodeDialogState
    extends State<_PhoneVerificationCodeDialog> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Código de verificação'),
    content: TextField(
      controller: _codeController,
      autofocus: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      maxLength: 6,
      onSubmitted: (_) => _confirm(),
      decoration: const InputDecoration(
        labelText: 'Código recebido por SMS',
        hintText: '000000',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirm, child: const Text('Confirmar')),
    ],
  );

  void _confirm() {
    Navigator.of(context).pop(_codeController.text.trim());
  }
}
