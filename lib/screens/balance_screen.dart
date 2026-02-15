import 'dart:async';
import 'package:flutter/material.dart';
import 'package:balancaplugin/balance_plugin.dart';
import 'package:intl/intl.dart';

class BalanceScreen extends StatefulWidget {
  const BalanceScreen({super.key});

  @override
  State<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends State<BalanceScreen> {
  String _peso = '0.000';
  String _connectionType = 'Serial';
  bool _hasConfig = false;
  bool _isLoading = false;
  String _erro = '';
  bool _isContinuousReading = false;
  StreamSubscription<String>? _weightSubscription;
  late _AppLifecycleObserver _lifecycleObserver;

  bool _isLicenseActive = false;
  DateTime? _lastValidation;
  bool _isActivatingLicense = true;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _activateLicense();
    await _checkConfiguration();
    await _checkLicenseStatus();
    _setupWeightListener();
    _lifecycleObserver = _AppLifecycleObserver(_reloadConfiguration);
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
  }

  @override
  void dispose() {
    _weightSubscription?.cancel();
    BalancePlugin.dispose();
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  //Método para ativação do plugin - Em produção ative com o cnpj da loja que foi cadastrada
  //Realize a ativação sempre que seu app abrir, dentro das primeiras rotinas
  //Para ambiente de dev cnpj: 12345678000123
  Future<void> _activateLicense() async {
    setState(() => _isActivatingLicense = true);

    try {
      final result = await BalancePlugin.activateLicense('12345678000123');

      if (mounted) {
        setState(() => _isActivatingLicense = false);
        _showSnackBar('Licença ativada: ${result['razaoSocial']}');
        await _checkLicenseStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActivatingLicense = false);
        _showSnackBar('Erro ao ativar licença: $e', isError: true);
      }
    }
  }

  // Método para verificação de licensa e ativação do plugin (caso queira exibir em tela)
  Future<void> _checkLicenseStatus() async {
    try {
      final isActive = await BalancePlugin.isLicenseActivated();
      final lastValidationTimestamp =
          await BalancePlugin.getLastValidationTime();

      if (mounted) {
        setState(() {
          _isLicenseActive = isActive;
          _lastValidation = lastValidationTimestamp != null
              ? DateTime.fromMillisecondsSinceEpoch(lastValidationTimestamp)
              : null;
        });
      }
    } catch (e) {
      print('Erro ao verificar status da licença: $e');
    }
  }

  // Método para limpar a licensa do banco local - Na próxima abertura do app será recarregada novamente
  Future<void> _clearLicenseForTesting() async {
    try {
      final success = await BalancePlugin.clearLicense();
      if (success && mounted) {
        _showSnackBar('Licença removida com sucesso');
        await _checkLicenseStatus();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erro ao remover licença: $e', isError: true);
      }
    }
  }

  //Método para checar as configurações existentes da balança (caso queira mostrar em tela)
  Future<void> _checkConfiguration() async {
    try {
      final hasConfig =
          await BalancePlugin.hasSavedConfigurations(); // retorna se existe configuração feita para balança
      final connectionType =
          await BalancePlugin.getConnectionType(); // retorna o tipo de conexão, Serial ou Bluetooth
      final isContinuous =
          await BalancePlugin.isContinuousReadingEnabled(); // retorna se a leitura de peso configurada é contínua ou manual

      if (mounted) {
        setState(() {
          _hasConfig = hasConfig;
          _connectionType = connectionType;
          _isContinuousReading = isContinuous;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erro ao verificar configuração: $e', isError: true);
      }
    }
  }

  // Método para recarregar a tela todas as vezes em que há mudança nas tela da configuração da balança
  // Use sempre com um observador, como o exemplo neste código
  Future<void> _reloadConfiguration() async {
    try {
      final hasConfig = await BalancePlugin.hasSavedConfigurations();
      final connectionType = await BalancePlugin.getConnectionType();
      final isContinuous = await BalancePlugin.isContinuousReadingEnabled();

      if (mounted) {
        setState(() {
          _hasConfig = hasConfig;
          _connectionType = connectionType;
          _isContinuousReading = isContinuous;
          _erro = '';
        });

        if (hasConfig) {
          _showSnackBar('Configurações recarregadas!');
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erro ao recarregar configurações: $e', isError: true);
      }
    }
  }

  // Método para recepcionar o peso lido da balança via stream - Funciona muito bem com a leitura contínua
  void _setupWeightListener() {
    _weightSubscription = BalancePlugin.weightStream.listen(
      (weight) {
        print("🔵 Peso recebido do stream: $weight");
        if (mounted) {
          setState(() {
            _peso = weight;
            _isLoading = false;
            _erro = '';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _peso = '0.000';
            _isLoading = false;
            _erro = 'Erro na leitura: $error';
          });
        }
      },
    );
  }

  // Método para abrir a tela da configuração da balança que está dentro do plugin
  Future<void> _abrirConfigBalance() async {
    try {
      await BalancePlugin.openConfigBalance();
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erro ao abrir configurações: $e', isError: true);
      }
    }
  }

  // Método para ler peso manualmente, via button. Lê apenas uma vez
  Future<void> _lerPeso() async {
    if (!_hasConfig) {
      _showSnackBar('Configure a balança primeiro!', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _peso = '0.000';
      _erro = '';
    });

    try {
      await BalancePlugin.readWeight();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _erro = e.toString();
        });
        _showSnackBar('Erro ao ler peso: $e', isError: true);
      }
    }
  }

  // Método para cancelar/parar leituras de peso da balança.
  // Use sempre que terminar de fazer uma leitura de peso (Para leituras manuais (1 vez) ou contínua via stream)
  Future<void> _cancelarLeitura() async {
    try {
      await BalancePlugin.cancelJobBalance();
      if (mounted) {
        setState(() {
          _peso = '0.000';
          _isLoading = false;
          _erro = '';
        });
        _showSnackBar('Leitura cancelada');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erro ao cancelar: $e', isError: true);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[800] : Colors.green[800],
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[900]!, Colors.black],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildLicenseStatus(),
                    const SizedBox(height: 16),
                    _buildConfigurationStatus(),
                    const SizedBox(height: 12),
                    _buildContinuousReadingStatus(),
                    const SizedBox(height: 32),
                    _buildWeightDisplay(),
                    if (_erro.isNotEmpty) _buildErrorMessage(),
                    const SizedBox(height: 24),
                    _buildActionButtons(),
                    const SizedBox(height: 12),
                    _buildStatusInfo(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Icon(Icons.scale_outlined, size: 64, color: Colors.blue[300]),
        const SizedBox(height: 16),
        Text(
          'Sistema de Pesagem Flutter',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [
              Shadow(color: Colors.blue[400]!.withOpacity(0.3), blurRadius: 10),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Leitura de Balança Inteligente',
          style: TextStyle(fontSize: 16, color: Colors.grey[400]),
        ),
      ],
    );
  }

  Widget _buildLicenseStatus() {
    if (_isActivatingLicense) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.blue[900]!.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue[400]!, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.blue[400],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Ativando licença...',
              style: TextStyle(
                color: Colors.blue[400],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _isLicenseActive
                ? Colors.green[900]!.withOpacity(0.2)
                : Colors.red[900]!.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _isLicenseActive ? Colors.green[400]! : Colors.red[400]!,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isLicenseActive ? Icons.verified : Icons.lock,
                size: 14,
                color: _isLicenseActive ? Colors.green[400] : Colors.red[400],
              ),
              const SizedBox(width: 6),
              Text(
                _isLicenseActive ? 'Licenciado' : 'Sem Licença',
                style: TextStyle(
                  color: _isLicenseActive ? Colors.green[400] : Colors.red[400],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (_lastValidation != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[800]!.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule, size: 12, color: Colors.grey[400]),
                const SizedBox(width: 4),
                Text(
                  DateFormat('dd/MM HH:mm').format(_lastValidation!),
                  style: TextStyle(color: Colors.grey[400], fontSize: 11),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(width: 8),
        // Botão temporário para limpar licença
        IconButton(
          onPressed: _clearLicenseForTesting,
          icon: Icon(Icons.delete_outline, size: 18, color: Colors.grey[600]),
          tooltip: 'Limpar licença (teste)',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }

  Widget _buildConfigurationStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _hasConfig
            ? Colors.green[900]!.withOpacity(0.2)
            : Colors.orange[900]!.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _hasConfig ? Colors.green[400]! : Colors.orange[400]!,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _hasConfig ? Icons.check_circle : Icons.warning,
            size: 20,
            color: _hasConfig ? Colors.green[400] : Colors.orange[400],
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _hasConfig
                  ? 'Balança Configurada ($_connectionType)'
                  : 'Balança Desconectada ou não Configurada',
              style: TextStyle(
                color: _hasConfig ? Colors.green[400] : Colors.orange[400],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightDisplay() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.blue[900]!.withOpacity(0.2),
            blurRadius: 30,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.blue[800]!.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Text(
            'Peso Atual',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.blue[300],
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _isLoading
                ? const SizedBox(
                    height: 80,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    ),
                  )
                : Column(
                    key: ValueKey(_peso),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            _peso,
                            style: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.blue[400]!.withOpacity(0.4),
                                  blurRadius: 15,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'kg',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              color: Colors.blue[200],
                            ),
                          ),
                        ],
                      ),
                      if (_peso != '0.000')
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            'Última atualização: ${_formatTime()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[900]!.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[700]!, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red[400], size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _erro,
              style: TextStyle(
                color: Colors.red[300],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isLoading ? null : _lerPeso,
            icon: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(Icons.refresh, size: 24, color: Colors.white),
            label: Text(
              _isLoading ? 'LENDO PESO...' : 'LER PESO',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: Colors.white,
              ),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: Colors.blue[700],
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _cancelarLeitura,
          icon: Icon(Icons.close, size: 18, color: Colors.grey[400]),
          label: Text(
            'Cancelar Leitura',
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isLoading ? null : _abrirConfigBalance,
            icon: Icon(
              Icons.settings_outlined,
              size: 24,
              color: Colors.blue[300],
            ),
            label: Text(
              'CONFIGURAR BALANÇA',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: Colors.blue[300],
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide(color: Colors.blue[400]!),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContinuousReadingStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _isContinuousReading
            ? Colors.blue[900]!.withOpacity(0.2)
            : Colors.grey[800]!.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isContinuousReading ? Colors.blue[400]! : Colors.grey[600]!,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isContinuousReading ? Icons.loop : Icons.touch_app,
            size: 20,
            color: _isContinuousReading ? Colors.blue[400] : Colors.grey[400],
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _isContinuousReading
                  ? 'Modo Leitura Contínua Ativado'
                  : 'Modo Leitura Manual',
              style: TextStyle(
                color: _isContinuousReading
                    ? Colors.blue[400]
                    : Colors.grey[400],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[900]!.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[800]!.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 20, color: Colors.blue[300]),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Conecte-se à balança via $_connectionType para leituras em tempo real',
              style: TextStyle(color: Colors.blue[300], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }
}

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
