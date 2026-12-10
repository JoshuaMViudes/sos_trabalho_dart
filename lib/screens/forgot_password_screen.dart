import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'reset_password_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _api = ApiService();
  final _email = TextEditingController();
  bool _loading = false, _sent = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Informe um e-mail válido.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _api.post('auth/forgot-password', data: {'email': email});
      if (mounted) setState(() => _sent = true);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (mounted) {
        setState(
          () => _error = data is Map
              ? '${data['message'] ?? 'Não foi possível solicitar a recuperação.'}'
              : 'Falha de conexão com o servidor.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recuperar senha')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_reset, size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                _sent ? 'Confira seu e-mail' : 'Esqueceu sua senha?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _sent
                    ? 'Se o endereço estiver cadastrado, o Laravel enviará um link para redefinir sua senha. Abra o link recebido para concluir a alteração.'
                    : 'Informe o e-mail da sua conta. Vamos solicitar ao Laravel o envio de um link seguro para redefinir a senha.',
                textAlign: TextAlign.center,
                style: const TextStyle(height: 1.5),
              ),
              if (!_sent) ...[
                const SizedBox(height: 22),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: Text(_loading ? 'Enviando...' : 'Enviar link'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ResetPasswordScreen(),
                  ),
                ),
                child: Text(
                  _sent
                      ? 'Já recebi o link: criar nova senha'
                      : 'Já tenho um link de recuperação',
                ),
              ),
              if (!_sent)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Voltar ao login'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
