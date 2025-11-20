import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/info_card.dart';
import '../../widgets/custom_button.dart';
import 'qr_scanner_screen.dart';
import 'send_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _balance;
  Map<String, dynamic>? _wallet;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final balanceResponse = await ApiService().getBalance();
      final walletResponse = await ApiService().getWallet();
      
      if (mounted) {
        setState(() {
          _balance = balanceResponse.data;
          _wallet = walletResponse.data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar datos: $e')),
        );
      }
    }
  }

  Future<void> _copyWalletAddress() async {
    final address = _wallet?['address']?.toString();
    if (address == null || address.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: address));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dirección copiada al portapapeles'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0.00';
    return double.tryParse(value.toString())?.toStringAsFixed(2) ?? '0.00';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String totalBalance = _formatNumber(_balance?['usdt']);
    final String available = _formatNumber(_balance?['available']);
    final String staking = _formatNumber(_balance?['locked_in_staking']);
    final String trx = _formatNumber(_balance?['trx']);
    final String walletAddress = _wallet?['address'] ?? 'Sin dirección asignada';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi portafolio'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar',
            icon: const Icon(Icons.sync),
            onPressed: _loadData,
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_horiz),
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Salir de la sesión'),
                  ],
                ),
                onTap: () async {
                  final router = GoRouter.of(context);
                  final authProvider = Provider.of<AuthProvider>(context, listen: false);
                  await authProvider.logout();
                  if (!mounted) return;
                  router.go('/login');
                },
              ),
            ],
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HeroWalletCard(
                        totalBalance: totalBalance,
                        available: available,
                        staking: staking,
                        walletAddress: walletAddress,
                        onCopy: _copyWalletAddress,
                        onSend: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SendScreen()),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _SectionHeader(
                        title: 'Atajos operativos',
                        subtitle: 'Gestiona tu tesorería en segundos',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _QuickAction(
                            icon: Icons.send_rounded,
                            label: 'Enviar USDT',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SendScreen()),
                            ),
                          ),
                          _QuickAction(
                            icon: Icons.qr_code_scanner,
                            label: 'Escanear QR',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                            ),
                          ),
                          _QuickAction(
                            icon: Icons.trending_up,
                            label: 'Ir a Staking',
                            onTap: () => GoRouter.of(context).go('/home/staking'),
                          ),
                          _QuickAction(
                            icon: Icons.history,
                            label: 'Historial',
                            onTap: () => GoRouter.of(context).go('/home/transactions'),
                          ),
                          _QuickAction(
                            icon: Icons.content_copy,
                            label: 'Copiar wallet',
                            onTap: _copyWalletAddress,
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const _SectionHeader(
                        title: 'Salud del portafolio',
                        subtitle: 'Distribución y liquidez actual',
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final bool isWide = constraints.maxWidth > 640;
                          final double itemWidth = isWide
                              ? (constraints.maxWidth - 16) / 2
                              : constraints.maxWidth;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              SizedBox(
                                width: itemWidth,
                                child: InfoCard(
                                  title: 'Balance Total (USDT)',
                                  value: '$totalBalance USDT',
                                  color: theme.colorScheme.primary,
                                  icon: Icons.account_balance_wallet_outlined,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: InfoCard(
                                  title: 'Liquidez Disponible',
                                  value: '$available USDT',
                                  icon: Icons.check_circle_outline,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: InfoCard(
                                  title: 'Capital en Staking',
                                  value: '$staking USDT',
                                  icon: Icons.ssid_chart_rounded,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: InfoCard(
                                  title: 'Reservas TRX',
                                  value: '$trx TRX',
                                  icon: Icons.currency_bitcoin_rounded,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                      const _SectionHeader(
                        title: 'Insights operativos',
                        subtitle: 'Seguimiento inteligente de movimientos',
                      ),
                      const SizedBox(height: 12),
                      _InsightsPanel(
                        available: available,
                        staking: staking,
                        trx: trx,
                      ),
                      const SizedBox(height: 24),
                      CustomButton(
                        text: 'Revisar últimas transacciones',
                        icon: Icons.arrow_outward_rounded,
                        onPressed: () => GoRouter.of(context).go('/home/transactions'),
                      ),
                      const SizedBox(height: 12),
                      CustomButton(
                        text: 'Estrategias de staking',
                        icon: Icons.auto_graph,
                        backgroundColor: Colors.transparent,
                        textColor: theme.colorScheme.primary,
                        onPressed: () => GoRouter.of(context).go('/home/staking'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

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

class _HeroWalletCard extends StatelessWidget {
  final String totalBalance;
  final String available;
  final String staking;
  final String walletAddress;
  final VoidCallback onCopy;
  final VoidCallback onSend;

  const _HeroWalletCard({
    required this.totalBalance,
    required this.available,
    required this.staking,
    required this.walletAddress,
    required this.onCopy,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: AppTheme.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 36,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance total',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$totalBalance USDT',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: onSend,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _BalanceChip(label: 'Disponible', value: '$available USDT'),
              const SizedBox(width: 12),
              _BalanceChip(label: 'En staking', value: '$staking USDT'),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Dirección TRON',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    walletAddress,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  final String label;
  final String value;

  const _BalanceChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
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
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: color.withValues(alpha: 0.08),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsPanel extends StatelessWidget {
  final String available;
  final String staking;
  final String trx;

  const _InsightsPanel({
    required this.available,
    required this.staking,
    required this.trx,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = [
      ('Liquidez inmediata', '$available USDT disponibles'),
      ('Rendimiento bloqueado', '$staking USDT generando yield'),
      ('Energía TRX', '$trx TRX para fees'),
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: List.generate(entries.length, (index) {
          final (title, value) = entries[index];
          return Column(
            children: [
              Row(
                children: [
                  Icon(Icons.radar_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          value,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward,
                    color: theme.colorScheme.primary.withValues(alpha: 0.8),
                  ),
                ],
              ),
              if (index != entries.length - 1)
                Divider(
                  height: 24,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                ),
            ],
          );
        }),
      ),
    );
  }
}


