import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../services/formatters.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';

void showSettingsSheet(BuildContext context, AppController controller) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _SettingsSheet(controller: controller),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                const Text(
                  'Ajustes e Backup (v2.2)',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Aparência',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Sistema'),
                      icon: Icon(Icons.brightness_auto_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Claro'),
                      icon: Icon(Icons.light_mode_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Escuro'),
                      icon: Icon(Icons.dark_mode_rounded, size: 18),
                    ),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (sel) {
                    controller.updateSettings(
                      s.copyWith(themeMode: sel.first),
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Alertas de Prêmio e Notificações',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'Notificações de prêmios e sorteios',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Verifica em segundo plano e envia alerta prioritário com som e vibração toda vez que você ganhar prêmio.',
                        ),
                        value: s.notificationsEnabled,
                        onChanged: (val) => controller.updateSettings(
                          s.copyWith(notificationsEnabled: val),
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Avisar somente quando ganhar prêmio',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Silencia sorteios sem prêmio e toca apenas se algum jogo ou bolão for premiado.',
                        ),
                        value: s.notifyOnlyOnPrize,
                        onChanged: s.notificationsEnabled
                            ? (val) => controller.updateSettings(
                                s.copyWith(notifyOnlyOnPrize: val),
                              )
                            : null,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Incluir Bolões nas notificações',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Avisa quando um bolão ganhar prêmio e já mostra o valor por cota.',
                        ),
                        value: s.notifyCheckBoloes,
                        onChanged: s.notificationsEnabled
                            ? (val) => controller.updateSettings(
                                s.copyWith(notifyCheckBoloes: val),
                              )
                            : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.emoji_events_outlined,
                          color: MegaColors.goldDark,
                        ),
                        title: const Text(
                          'Simular notificação de prêmio',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Veja como o alerta prioritário de prêmio aparece no celular.',
                        ),
                        onTap: () async {
                          await PlatformBridge.requestNotificationPermission();
                          final ok = await PlatformBridge.showNotification(
                            id: 9998,
                            title: '🎉 Você ganhou na Mega-Sena! (Exemplo)',
                            body:
                                '• Meu Jogo: QUADRA! (4 acertos) — R\$ 1.085,40\n'
                                '• Bolão da Família: QUINA! (5 acertos) — R\$ 42.150,00 (R\$ 10.537,50/cota)',
                            isPrize: true,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Alerta de prêmio de exemplo enviado!'
                                      : 'Autorize as notificações do MegaCheck no Android.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Atualizar ao abrir o app',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Busca novos sorteios automaticamente quando houver internet.',
                        ),
                        value: s.autoUpdateOnOpen,
                        onChanged: (val) => controller.updateSettings(
                          s.copyWith(autoUpdateOnOpen: val),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Valores das apostas simples',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.payments_outlined),
                        title: const Text(
                          'Mega-Sena (6 números)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(formatCurrency(s.singleBetPrice)),
                        trailing: const Icon(Icons.edit_outlined, size: 20),
                        onTap: () => _editBetPrice(context, LotteryType.megasena),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.payments_outlined),
                        title: const Text(
                          'Lotofácil (15 números)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(formatCurrency(s.lotofacilBetPrice)),
                        trailing: const Icon(Icons.edit_outlined, size: 20),
                        onTap: () => _editBetPrice(context, LotteryType.lotofacil),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Banco de sorteios',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.sync_rounded),
                        title: const Text(
                          'Sincronizar Mega-Sena e Lotofácil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Mega: ${formatInt(controller.drawsFor(LotteryType.megasena).length)} conc. • Lotofácil: ${formatInt(controller.drawsFor(LotteryType.lotofacil).length)} conc.',
                        ),
                        trailing: controller.isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: controller.isSyncing
                            ? null
                            : () => controller.syncNow(syncAll: true),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.cloud_download_outlined),
                        title: const Text(
                          'Rebaixar histórico completo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Lote atual: ${controller.activeLottery.displayName}',
                        ),
                        onTap: controller.isSyncing
                            ? null
                            : () => controller.syncNow(forceFull: true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Backup de jogos e bolões',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.upload_file_rounded),
                        title: const Text(
                          'Exportar / Compartilhar backup',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${controller.allGames.length} jogo(s) • ${controller.allBoloes.length} bolão(ões)',
                        ),
                        onTap: controller.allGames.isEmpty &&
                                controller.allBoloes.isEmpty
                            ? null
                            : () async {
                                final json = controller.exportGamesJson();
                                final ok = await PlatformBridge.shareText(
                                  json,
                                  subject: 'Backup MegaCheck v2.0',
                                );
                                if (!ok && context.mounted) {
                                  await Clipboard.setData(
                                    ClipboardData(text: json),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Backup copiado!'),
                                      ),
                                    );
                                  }
                                }
                              },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.save_alt_rounded),
                        title: const Text(
                          'Salvar backup em arquivo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: controller.allGames.isEmpty &&
                                controller.allBoloes.isEmpty
                            ? null
                            : () => _saveBackupFile(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.folder_open_rounded),
                        title: const Text(
                          'Restaurar backup de arquivo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () => _openBackupFile(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.download_rounded),
                        title: const Text(
                          'Importar backup JSON',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () => _showImportDialog(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MegaColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: MegaColors.primary,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'MegaCheck 2.0 é independente e não possui vínculo oficial com a Caixa Econômica Federal. Os resultados são obtidos de fontes públicas de loterias. Jogue com responsabilidade.',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editBetPrice(BuildContext context, LotteryType lottery) async {
    final current = controller.settings.betPriceFor(lottery);
    final textCtrl = TextEditingController(
      text: current.toStringAsFixed(2).replaceAll('.', ','),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Aposta simples (${lottery.displayName})'),
        content: TextField(
          controller: textCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: 'R\$ '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                textCtrl.text.trim().replaceAll('.', '').replaceAll(',', '.'),
              );
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed);
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (result != null) {
      await controller.updateSettings(
        lottery == LotteryType.megasena
            ? controller.settings.copyWith(singleBetPrice: result)
            : controller.settings.copyWith(lotofacilBetPrice: result),
      );
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final textCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar backup'),
        content: TextField(
          controller: textCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Cole aqui o texto JSON do backup...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _importBackup(context, textCtrl.text);
    }
  }

  Future<void> _saveBackupFile(BuildContext context) async {
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final ok = await PlatformBridge.saveFile(
      controller.exportGamesJson(),
      'megacheck-backup-$date.json',
    );
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup salvo!')),
      );
    }
  }

  Future<void> _openBackupFile(BuildContext context) async {
    try {
      final raw = await PlatformBridge.openFile();
      if (raw != null && context.mounted) await _importBackup(context, raw);
    } on PlatformException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Erro ao abrir o arquivo.')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context, String raw) async {
      try {
        final res = await controller.importBackupJson(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Importados: ${res.gamesAdded} jogo(s) e ${res.boloesAdded} bolão(ões)!',
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível importar: $e')),
          );
        }
      }
  }
}
