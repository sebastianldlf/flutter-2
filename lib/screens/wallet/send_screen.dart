import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';
import 'qr_scanner_screen.dart';

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _formKey = GlobalKey<FormState>();
  final _toController = TextEditingController();
  final _amountController = TextEditingController();
  Map<String, dynamic>? _balance;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  @override
  void dispose() {
    _toController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadBalance() async {
    try {
      final response = await ApiService().getBalance();
      if (mounted) {
        setState(() {
          _balance = response.data;
        });
      }
    } catch (e) {
      // Error handling
    }
  }

  Future<void> _handleSend() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Monto inválido')),
      );
      return;
    }

    if (_balance != null && amount > (_balance!['available'] as num)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fondos insuficientes')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Envío'),
        content: Text('¿Enviar ${_amountController.text} USDT a ${_toController.text}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSending = true);
    try {
      final response = await ApiService().sendUSDT(
        _toController.text.trim(),
        _amountController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Transacción enviada: ${response.data['txid']}'),
            backgroundColor: Colors.green,
          ),
        );
        _toController.clear();
        _amountController.clear();
        _loadBalance();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _openQrScanner() async {
    final scannedAddress = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(),
      ),
    );

    if (scannedAddress != null && mounted) {
      setState(() {
        _toController.text = scannedAddress;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final double? available = (_balance?['available'] as num?)?.toDouble();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Enviar USDT'),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.08),
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (available != null)
                  _SendHeroCard(
                    available: available,
                    onScan: _openQrScanner,
                  ),
                const SizedBox(height: 24),
                const _SendSectionHeader(
                  title: 'Detalles de la operación',
                  subtitle: 'Verifica con precisión los datos del destinatario',
                ),
                const SizedBox(height: 16),
                CustomInput(
                  label: 'Dirección TRON (TRC-20)',
                  hint: 'Ejemplo: TXX4...ABCD',
                  controller: _toController,
                  prefixIcon: Icons.account_balance_wallet_outlined,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: _openQrScanner,
                    tooltip: 'Escanear QR',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La dirección es requerida';
                    }
                    if (!value.startsWith('T') || value.length != 34) {
                      return 'Dirección TRON inválida';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomInput(
                  label: 'Monto (USDT)',
                  hint: '0.00',
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  prefixIcon: Icons.attach_money,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'El monto es requerido';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Monto inválido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const _TransferTips(),
                const SizedBox(height: 24),
                CustomButton(
                  text: 'Confirmar y enviar',
                  onPressed: _handleSend,
                  isLoading: _isSending,
                  icon: Icons.send,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SendHeroCard extends StatelessWidget {
  final double available;
  final VoidCallback onScan;

  const _SendHeroCard({required this.available, required this.onScan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: AppTheme.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saldo disponible',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${available.toStringAsFixed(2)} USDT',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                onPressed: onScan,
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Envía fondos de forma segura en la red TRON con confirmaciones casi instantáneas.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _SendSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SendSectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _TransferTips extends StatelessWidget {
  const _TransferTips();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tips = [
      ('Confirma la red', 'Solo direcciones TRC-20 (comienzan con T).'),
      ('Valida el monto', 'La transferencia no puede revertirse.'),
      ('Gas fees', 'Asegura TRX suficiente para cubrir comisiones.'),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(tips.length, (index) {
          final (title, message) = tips[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              if (index != tips.length - 1)
                Divider(
                  height: 20,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                ),
            ],
          );
        }),
      ),
    );
  }
}


