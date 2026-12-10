# SOS Trabalho — aplicativo Flutter

Aplicativo móvel integrado ao backend Laravel do SOS Trabalho. O Laravel é a fonte única dos dados: contas, vagas, candidaturas, mensagens, favoritos, notificações e avaliações usam a API e o banco do site.

## Rodar para desenvolvimento

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1/
```

O endereço `10.0.2.2` funciona apenas no emulador Android para acessar o computador. Em um celular físico, use o IP local do computador e mantenha o celular e o computador na mesma rede:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.18.167:8000/api/v1/
```

O endereço atual desta máquina é `192.168.18.167`; ele pode mudar conforme a rede. Substitua-o pelo endereço LAN atual do computador. O firewall precisa permitir a porta usada pelo Laravel.

Este projeto é acadêmico e pode ser apresentado totalmente local, sem domínio público. Inicie o Laravel antes de abrir o app:

```powershell
cd C:\xampp\htdocs\sostrabalho
php artisan serve --host 0.0.0.0 --port 8000
```

Use o APK de emulador ou de celular conforme o dispositivo. O APK de celular aponta para o IP local atual do computador e requer que ambos estejam na mesma Wi-Fi.

## Builds

Para apresentação em um celular na mesma rede durante o desenvolvimento:

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.18.167:8000/api/v1/
```

Para uma apresentação mais fluida, sem o modo de depuração:

```powershell
flutter build apk --profile --dart-define=API_BASE_URL=http://192.168.18.167:8000/api/v1/
```

Para distribuição, use domínio real com HTTPS e chave de assinatura de produção:

```powershell
flutter build appbundle --release --dart-define=API_BASE_URL=https://SEU-DOMINIO/api/v1/
```

O APK release gerado pela configuração padrão é assinado com chave de debug e serve apenas para validação; não publique esse arquivo em loja. Para o projeto local do curso, HTTP fica habilitado apenas nos manifests de debug/profile. O manifest release exige HTTPS.

## Autenticação e sessão

- O login por e-mail/senha usa diretamente a API Laravel.
- Google e SMS usam Firebase para verificar a identidade; o token Firebase é trocado por um token de API Laravel.
- Tokens da API ficam no armazenamento seguro do dispositivo. Sessões legadas são migradas automaticamente sem desconectar quem já usa o app.
- A recuperação usa o mesmo broker do Laravel e pode ser concluída no app colando o link recebido ou no site.
- Android é a plataforma Firebase configurada no repositório. Outras plataformas iniciam com login Laravel; configure o Firebase delas antes de habilitar login Google/SMS.

## Verificações

```powershell
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1/
```

## Configuração Firebase

Confirme que `android/app/google-services.json` e `lib/firebase_options.dart` pertencem ao mesmo projeto Firebase e que o pacote Android é `br.com.sostrabalho.app`. Ative Google e telefone no Firebase Authentication e configure SHA-1/SHA-256 para builds Android assinados.
