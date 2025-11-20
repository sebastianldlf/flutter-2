import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  List<dynamic> _transactions = [];
  bool _isLoading = true;
  String _source = 'db';
  final _dateFormat = DateFormat('dd MMM, HH:mm');

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService().getTransactions(source: _source, limit: 50);
      
      if (mounted) {
        setState(() {
          if (_source == 'db') {
            _transactions = List.from(response.data['items'] ?? []);
          } else {
            _transactions = List.from(response.data['items'] ?? []);
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Color _statusColor(String status, ThemeData theme) {
    switch (status) {
      case 'confirmed':
        return Colors.greenAccent.shade400;
      case 'broadcasted':
        return theme.colorScheme.secondary;
      case 'pending':
        return const Color(0xFFFAB238);
      case 'failed':
        return Colors.redAccent.shade200;
      default:
        return theme.colorScheme.primary.withValues(alpha: 0.5);
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmada';
      case 'broadcasted':
        return 'Enviada';
      case 'pending':
        return 'Pendiente';
      case 'failed':
        return 'Fallida';
      default:
        return status;
    }
  }

  String _formatAmount(dynamic value) {
    final amount = (value is num)
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transacciones'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTransactions,
          ),
        ],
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: theme.colorScheme.surface,
                  border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    _SourceChip(
                      label: 'Base de datos',
                      isActive: _source == 'db',
                      onTap: () {
                        if (_source != 'db') {
                          setState(() => _source = 'db');
                          _loadTransactions();
                        }
                      },
                    ),
                    _SourceChip(
                      label: 'On-chain',
                      isActive: _source == 'onchain',
                      onTap: () {
                        if (_source != 'onchain') {
                          setState(() => _source = 'onchain');
                          _loadTransactions();
                        }
                      },
                    ),
                    const Spacer(),
                    Icon(Icons.shield_moon, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Monitoreo 24/7',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _loadTransactions,
                      child: _transactions.isEmpty
                          ? const Center(child: Text('No hay transacciones registradas'))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                              itemCount: _transactions.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final tx = _transactions[index];
                                final status = tx['status'] ?? (tx['confirmed'] == true ? 'confirmed' : 'pending');
                                return _TransactionCard(
                                  data: tx,
                                  amountLabel:
                                      '${tx['direction'] == 'in' ? '+' : '-'}${_formatAmount(tx['amount_usdt'] ?? tx['amountUsdt'] ?? 0)} USDT',
                                  statusText: _statusText(status),
                                  statusColor: _statusColor(status, theme),
                                  dateText: _dateFormat.format(
                                    DateTime.parse(tx['timestamp'] ?? tx['created_at'] ?? DateTime.now().toIso8601String()),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SourceChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isActive ? color.withValues(alpha: 0.15) : Colors.transparent,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isActive ? color : Colors.grey[600],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String amountLabel;
  final String statusText;
  final Color statusColor;
  final String dateText;

  const _TransactionCard({
    required this.data,
    required this.amountLabel,
    required this.statusText,
    required this.statusColor,
    required this.dateText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final destination = data['to'] ?? data['toAddress'];
    final txId = data['txid']?.toString();
    final isInbound = data['direction'] == 'in';

    final Color accentColor = isInbound ? Colors.greenAccent.shade400 : Colors.redAccent.shade200;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: accentColor.withValues(alpha: 0.12),
                ),
                child: Icon(
                  isInbound ? Icons.call_received : Icons.call_made,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      amountLabel,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      dateText,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: statusColor.withValues(alpha: 0.15),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (destination != null) ...[
            const SizedBox(height: 12),
            Text(
              'Destino: $destination',
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (txId != null && txId.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'TXID: $txId',
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}


