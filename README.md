# ⚖️ Flutter Android Balance Plugin

Um plugin Flutter elegante e poderoso para comunicação com balanças comerciais via **USB/Serial** e **Bluetooth**. Desenvolvido para facilitar a integração de sistemas de pesagem em aplicativos móveis com uma interface nativa de configuração e gerenciamento de licenças.

![Flutter](https://img.shields.io/badge/Flutter-3.13+-blue.svg)
![Android](https://img.shields.io/badge/Android-5.0+-green.svg)
![License](https://img.shields.io/badge/License-MIT-purple.svg)
![Version](https://img.shields.io/badge/version-1.0.0-orange.svg)

## 📋 Índice

- [✨ Características](#-características)
- [📱 Balanças Suportadas](#-balanças-suportadas)
- [🚀 Instalação](#-instalação)
- [🔧 Configuração Inicial](#-configuração-inicial)
  - [Ativação da Licença](#ativação-da-licença)
  - [Configuração da Balança](#configuração-da-balança)
- [📖 Uso](#-uso)
  - [Gerenciamento de Licença](#gerenciamento-de-licença)
  - [Leitura de Peso](#leitura-de-peso)
  - [Stream de Peso Contínuo](#stream-de-peso-contínuo)
  - [Verificando Configurações](#verificando-configurações)
- [🧩 API Completa](#-api-completa)
- [🎨 Aplicativo de Exemplo](#-aplicativo-de-exemplo)
- [⚠️ Solução de Problemas](#️-solução-de-problemas)
- [🤝 Contribuição](#-contribuição)
- [📄 Licença](#-licença)

---

## ✨ Características

- ✅ **Suporte a múltiplas balanças** comerciais (linha Urano e Prix)
- ✅ **Comunicação Serial** (USB/cabo original) e **Bluetooth**
- ✅ **Leitura contínua** via Stream e **leitura manual** pontual
- ✅ **Interface nativa de configuração** – o usuário configura uma vez e usa em todo o app
- ✅ **Gestão automática do ciclo de vida** (reconexão ao voltar para o app)
- ✅ **Sistema de licenciamento** por CNPJ – controle de acesso por loja
- ✅ **Tratamento robusto** de erros e reconexões
- ✅ **Design elegante** com tema escuro e componentes otimizados

---

## 📱 Balanças Suportadas

| Modelo          | Tipo de Conexão       | Status    |
|-----------------|-----------------------|-----------|
| **Urano Pop S**     | Serial / Bluetooth    | ✅ Testado |
| **Urano Pop Z**     | Serial / Bluetooth    | ✅ Testado |
| **Urano Pop Light** | Serial / Bluetooth    | ✅ Testado |
| **Prix 3 Plus**     | Serial / Bluetooth    | ✅ Testado |
| **Prix 3 Fit**      | Serial / Bluetooth    | ✅ Testado |
| **Prix 3**          | Serial / Bluetooth    | ✅ Testado |

> Outras balanças que utilizem protocolo similar podem funcionar, mas não foram validadas.Utilize sempre cabos originais da balança ou bons adaptadores bluetooth.

---

## 🚀 Instalação

### 1. Adicione o repositório JitPack ao seu projeto Flutter na camada Android

No arquivo **`android/build.gradle`** (nível do projeto):

```gradle
allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }  // ← ADICIONE ESTA LINHA
    }
}
```

### 2. Configure o Android Manifest

No arquivo **`android/app/src/main/AndroidManifest.xml`**:

```xml
<manifest 
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools"  <!-- ADICIONE ESTE ATRIBUTO -->
    package="com.seu.app">
    
    <application
        android:label="Seu App"
        tools:replace="android:label"  <!-- ADICIONE ESTA LINHA -->
        ...>
        
        <!-- Activities e serviços aqui -->
        
    </application>
</manifest>
```

### 3. Adicione a dependência do Material Design

No arquivo **`android/app/build.gradle`**:

```gradle
dependencies {
    implementation("com.google.android.material:material:1.9.0")  // ← ADICIONE ESTA LINHA
    // outras dependências...
}
```

### 4. Adicione o plugin ao `pubspec.yaml`

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  balancaplugin:
    git:
      url: https://TOKEN@github.com/santsmarco/balancaplugin.git
      ref: master   # ou develop, conforme necessidade
```

Solicite o TOKEN ao administrador.
Execute no terminal:

```bash
flutter pub get
```

> **Nota:** Se precisar atualizar para uma branch específica, use:
> ```bash
> flutter pub upgrade balancaplugin
> ```
> E altere a `ref` no `pubspec.yaml`.

---

## 🔧 Configuração Inicial

### Ativação da Licença

O plugin exige ativação por CNPJ. Para **desenvolvimento/testes**, utilize o CNPJ `12345678000123`. Em produção, você deve solicitar o cadastro de cada nova loja com o administrador, informando:

- CNPJ
- Razão Social
- Quantidade de dispositivos

**Ative a licença assim que o app iniciar:**

```dart
import 'package:balancaplugin/balance_plugin.dart';

Future<void> activateLicense() async {
  try {
    final result = await BalancePlugin.activateLicense('12345678000123');
    print('Licença ativada: ${result['razaoSocial']}');
  } catch (e) {
    print('Erro na ativação: $e');
  }
}
```

### Configuração da Balança

A interface de configuração é nativa e fácil de usar. Basta chamar:

```dart
await BalancePlugin.openConfigBalance();
```

O usuário poderá escolher o tipo de conexão (Serial ou Bluetooth), parear dispositivos e testar a comunicação. As configurações ficam salvas no dispositivo.

---

## 📖 Uso

### Gerenciamento de Licença

```dart
// Verificar se a licença está ativa
bool isActive = await BalancePlugin.isLicenseActivated();

// Obter timestamp da última validação
int? lastValidation = await BalancePlugin.getLastValidationTime();

// (Apenas para testes) Limpar licença local
await BalancePlugin.clearLicense();
```

### Leitura de Peso

#### Leitura manual (uma vez)

```dart
String peso = await BalancePlugin.readWeight();
print('Peso: $peso kg');
```

#### Leitura contínua via Stream

```dart
StreamSubscription<String> subscription = BalancePlugin.weightStream.listen(
  (peso) {
    print('Peso atualizado: $peso kg');
    // Atualize a UI
  },
  onError: (error) {
    print('Erro no stream: $error');
  },
);

// Para cancelar quando não precisar mais
subscription.cancel();
// Ou usar BalancePlugin.cancelJobBalance()
```

### Verificando Configurações

```dart
// Existe configuração salva?
bool hasConfig = await BalancePlugin.hasSavedConfigurations();

// Tipo de conexão (Serial ou Bluetooth)
String connectionType = await BalancePlugin.getConnectionType();

// Modo de leitura (contínua ou manual)
bool isContinuous = await BalancePlugin.isContinuousReadingEnabled();
```

### Observador do Ciclo de Vida

Para recarregar configurações quando o app retorna ao primeiro plano (útil se o usuário alterou configurações externamente), utilize um `WidgetsBindingObserver`:

```dart
class _AppLifecycleObserver extends WidgetsBindingObserver {
  final Future<void> Function() onResumed;

  _AppLifecycleObserver(this.onResumed);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResumed();
    }
  }
}

// No State:
@override
void initState() {
  super.initState();
  _lifecycleObserver = _AppLifecycleObserver(_reloadConfiguration);
  WidgetsBinding.instance.addObserver(_lifecycleObserver);
}

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(_lifecycleObserver);
  super.dispose();
}

Future<void> _reloadConfiguration() async {
  // Atualiza hasConfig, connectionType, etc.
}
```

---

## 🧩 API Completa

| Método                               | Descrição                                         | Retorno                  |
|--------------------------------------|---------------------------------------------------|--------------------------|
| `activateLicense(String cnpj)`       | Ativa a licença com o CNPJ fornecido              | `Future<Map>`            |
| `isLicenseActivated()`               | Verifica se a licença está ativa                  | `Future<bool>`           |
| `getLastValidationTime()`            | Retorna timestamp da última validação             | `Future<int?>`           |
| `clearLicense()`                      | Remove a licença local (testes)                   | `Future<bool>`           |
| `openConfigBalance()`                 | Abre a tela nativa de configuração da balança     | `Future<void>`           |
| `readWeight()`                        | Faz uma leitura manual do peso                     | `Future<String>`         |
| `cancelJobBalance()`                   | Cancela qualquer leitura em andamento              | `Future<void>`           |
| `hasSavedConfigurations()`            | Verifica se existe configuração salva              | `Future<bool>`           |
| `getConnectionType()`                  | Retorna o tipo de conexão ("Serial"/"Bluetooth")   | `Future<String>`         |
| `isContinuousReadingEnabled()`         | Informa se a leitura configurada é contínua        | `Future<bool>`           |
| `dispose()`                            | Libera recursos (streams, subscriptions)           | `void`                   |

### Streams

| Stream          | Descrição                              | Tipo            |
|-----------------|----------------------------------------|-----------------|
| `weightStream`  | Stream de atualizações de peso         | `Stream<String>`|

---

## 🎨 Aplicativo de Exemplo

O repositório inclui uma tela de exemplo completa que demonstra todas as funcionalidades do plugin. A tela possui:

- Display animado do peso
- Status de licença e configuração
- Botão para ler peso (manual)
- Botão para cancelar leitura
- Botão para abrir configuração
- Indicador de modo de leitura (contínuo/manual)
- Observador do ciclo de vida

### Principais características do exemplo

- **Ativação automática** da licença ao iniciar
- **Stream de peso** atualizando a UI em tempo real
- **Gerenciamento de estado** com `setState`
- **SnackBars** para feedback ao usuário
- **Tratamento de erros** robusto

Você pode usar esse exemplo como base para o seu próprio aplicativo. Basta copiar o arquivo `balance_screen.dart` e ajustar conforme necessário à sua regra de cálculos e layout.

---

## ⚠️ Solução de Problemas

### 1. Erro de compilação: `resource android:attr/lStar not found`
**Solução:** Atualize a dependência do Material Design para `1.9.0` ou superior no `android/app/build.gradle`.

### 2. Plugin não encontrado no `pub get`
**Solução:** Verifique se a URL do Git está correta e se o token (se houver) está incluído. O repositório é público, então não é necessário token.

### 3. Balança não conecta
- Verifique se a balança está ligada e no modo correto (Serial/Bluetooth).
- Para modo Usb/Serial certifique-se de saber a configuração definida na sua balança (Baude Rate - Data Bits - Paridade - Stop Bits - type Command e o value Command)
- No Bluetooth, certifique-se de que o pareamento foi feito nas configurações do Android e que type Command e o value command correspondem ao valores corretos aceitos pela balança.
- Após configurar na interface interna do plugin, realize um teste nesta mesma interface.

### 4. Permissões Bluetooth (Android)
Não há nenessidade de adicionar uses-permissions ao app principal. Todas as permissões serão mergeadas uma vez que o plugin faz toda a gestão de permissões no `AndroidManifest.xml` como: 

```xml
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

Para Android 12+ também faz:
```xml
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

### 5. Licença não ativa
- Certifique-se de que o CNPJ utilizado foi cadastrado (para produção) ou use o CNPJ de teste `12345678000123`. O cnpj teste possui limite de dispositivos usando o Plugin.
- Realize as ativações sempre nas primeiras rotinas do seu app flutter. Siga o app de exemplo.
- Verifique sempre a conectividade com a internet antes da ativação.

### 6. Stream não recebe dados em leitura contínua
- Confirme que a balança está configurada corretamente, conectada, com cab original.
- Verifique se o modo de leitura é contínuo (`isContinuousReadingEnabled()` retorna `true`).
- Caso contrário, use `readWeight()` para leituras manuais.

---

## 🤝 Contribuição

Contribuições são sempre bem-vindas! Siga os passos:

1. Relate problemas ou sugestões através das [issues](https://github.com/santsmarco/balancaplugin/issues).

---

## 📄 Licença

Este projeto está licenciado sob a Licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

---

<div align="center">
  <sub>Desenvolvido por <a href="https://github.com/santsmarco">santsmarco</a></sub>
  <br>
  <sub>⭐ Se este projeto te ajudou, considere dar uma estrela no GitHub!</sub>
</div>
