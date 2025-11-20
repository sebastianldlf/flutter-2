import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';

class StakingScreen extends StatefulWidget {
  const StakingScreen({super.key});

  @override
  State<StakingScreen> createState() => _StakingScreenState();
}

class _StakingScreenState extends State<StakingScreen> {
  List<dynamic> _stakes = [];
  Map<String, dynamic>? _balance;
  bool _isLoading = true;
  bool _showCreateForm = false;
  final _amountController = TextEditingController();
  final _rateController = TextEditingController(text: '25');

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final [stakesResponse, balanceResponse] = await Future.wait([
        ApiService().getStakes(),
        ApiService().getBalance(),
      ]);
      
      if (mounted) {
        setState(() {
          _stakes = List.from(stakesResponse.data);
          _balance = balanceResponse.data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createStake() async {
    final amount = double.tryParse(_amountController.text);
    final rate = int.tryParse(_rateController.text);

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

    try {
      await ApiService().createStake(amount, rate ?? 25);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stake creado correctamente')),
        );
        setState(() {
          _showCreateForm = false;
          _amountController.clear();
        });
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _claimStake(String stakeId) async {
    try {
      await ApiService().claimStake(stakeId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intereses reclamados')),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _closeStake(String stakeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Stake'),
        content: const Text('¿Estás seguro de cerrar este stake?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ApiService().closeStake(stakeId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stake cerrado correctamente')),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staking estratégico'),
        actions: [
          IconButton(
            icon: Icon(_showCreateForm ? Icons.close : Icons.add_circle_outline),
            onPressed: () => setState(() => _showCreateForm = !_showCreateForm),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_balance != null) _StakingHeroCard(balance: _balance!),
                    if (_showCreateForm) ...[
                      const SizedBox(height: 24),
                      _CreateStakeForm(
                        amountController: _amountController,
                        rateController: _rateController,
                        onCreate: _createStake,
                        onCancel: () => setState(() => _showCreateForm = false),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      title: 'Portafolio bloqueado',
                      subtitle: 'Monitorea el rendimiento de cada posición',
                    ),
                    const SizedBox(height: 16),
                    if (_stakes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: theme.colorScheme.surface,
                          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.layers_outlined, size: 48, color: theme.colorScheme.primary),
                            const SizedBox(height: 12),
                            Text(
                              'Aún no tienes posiciones activas',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Crea tu primer stake y comienza a generar rendimiento diario.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: _stakes
                            .map((stake) => _StakeCard(
                                  stake: stake,
                                  onClaim: () => _claimStake(stake['id']),
                                  onClose: () => _closeStake(stake['id']),
                                ))
                            .toList(),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StakingHeroCard extends StatelessWidget {
  final Map<String, dynamic> balance;

  const _StakingHeroCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final available = (balance['available'] as num?)?.toDouble() ?? 0;
    final locked = (balance['locked_in_staking'] as num?)?.toDouble() ?? 0;
    final total = (balance['usdt'] as num?)?.toDouble() ?? 0;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(32),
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
          Text(
            'Capital disponible',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${available.toStringAsFixed(2)} USDT',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white.withValues(alpha: 0.15),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Total portafolio',
                    value: '${total.toStringAsFixed(2)} USDT',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroStat(
                    label: 'En rendimiento',
                    value: '${locked.toStringAsFixed(2)} USDT',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Optimiza tu tesorería combinando liquidez inmediata y estrategias de staking con control diario.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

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

class _CreateStakeForm extends StatelessWidget {
  final TextEditingController amountController;
  final TextEditingController rateController;
  final VoidCallback onCreate;
  final VoidCallback onCancel;

  const _CreateStakeForm({
    required this.amountController,
    required this.rateController,
    required this.onCreate,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Crear nuevo stake',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Define el capital a inmovilizar y tu objetivo de rendimiento diario.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 18),
          CustomInput(
            label: 'Monto (USDT)',
            hint: 'Ej: 500.00',
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 16),
          CustomInput(
            label: 'Tasa diaria (basis points)',
            hint: '25',
            controller: rateController,
            keyboardType: TextInputType.number,
            helperText: '25 bp = 0.25% diario',
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  text: 'Activar staking',
                  onPressed: onCreate,
                  icon: Icons.bolt,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomButton(
                  text: 'Cancelar',
                  onPressed: onCancel,
                  backgroundColor: Colors.transparent,
                  textColor: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StakeCard extends StatelessWidget {
  final Map<String, dynamic> stake;
  final VoidCallback onClaim;
  final VoidCallback onClose;

  const _StakeCard({
    required this.stake,
    required this.onClaim,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final double principal = (stake['principal_usdt'] as num).toDouble();
    final bool isOpen = stake['status'] == 'open';
    final double rate = (stake['daily_rate_bp'] as num).toDouble() / 100;
    final DateTime createdAt = DateTime.tryParse(stake['created_at'] ?? '') ?? DateTime.now();
    final Color statusColor = isOpen ? Colors.greenAccent.shade400 : Colors.blueGrey.shade400;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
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
                    '${principal.toStringAsFixed(2)} USDT',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tasa diaria: ${rate.toStringAsFixed(2)}%',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: statusColor.withValues(alpha: 0.15),
                ),
                child: Text(
                  isOpen ? 'Activo' : 'Cerrado',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.schedule, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Creado el ${DateFormat('dd MMM yyyy').format(createdAt)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          if (isOpen) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Reclamar intereses',
                    onPressed: onClaim,
                    backgroundColor: Colors.transparent,
                    textColor: theme.colorScheme.primary,
                    icon: Icons.payments,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'Cerrar posición',
                    onPressed: onClose,
                    backgroundColor: Colors.redAccent,
                    icon: Icons.lock_open,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}


