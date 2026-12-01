# Configuração da API — SOS Trabalho

O aplicativo e o site usam o mesmo backend Laravel e o mesmo banco de dados. O endereço da API no Flutter pode ser definido em tempo de execução/compilação, sem editar o código.

## Emulador Android

```bash
flutter run
```

O padrão é `http://10.0.2.2:8000/api/v1/`, endereço que aponta para o computador host a partir do emulador Android.

## Celular físico na mesma rede

Descubra o IP local do computador que está executando o Laravel e execute, por exemplo:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8000/api/v1/
```

Troque `192.168.0.10` pelo IP real do computador. O celular e o computador precisam estar na rede adequada, e a porta do servidor deve estar acessível.

## Produção

Use HTTPS e o domínio público real do backend:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://SEU-DOMINIO/api/v1/
```

Não publique o aplicativo apontando para `10.0.2.2` ou para um IP privado. O `local.properties` do Android é específico de cada computador e foi omitido do pacote; o Flutter/Android Studio deve gerá-lo para o ambiente local.
