import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../attendance/presentation/providers/attendance_provider.dart';
import '../../../attendance/presentation/providers/sync_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/talk_entity.dart';
import '../providers/talks_provider.dart';
import '../widgets/talk_card.dart';
import '../widgets/talk_filter_bar.dart';
import 'admin_qr_broadcast_page.dart';
import 'talk_detail_page.dart';
import 'talk_form_page.dart';

class TalkCatalogPage extends ConsumerStatefulWidget {
  const TalkCatalogPage({super.key});

  @override
  ConsumerState<TalkCatalogPage> createState() => _TalkCatalogPageState();
}

class _TalkCatalogPageState extends ConsumerState<TalkCatalogPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCsvImportOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Carga Masiva desde CSV',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Importa nuevas charlas o actualiza existentes usando formato CSV UTF-8.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF3E8EB),
                  child: Icon(
                    Icons.upload_file_rounded,
                    color: AppTheme.primaryCrimson,
                  ),
                ),
                title: const Text('Seleccionar archivo .csv del dispositivo'),
                subtitle: const Text(
                  'Columnas: id,titulo,ponente,area,fecha,hora_inicio,hora_fin,...',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickAndImportCsvFile();
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F2FC),
                  child: Icon(
                    Icons.dataset_linked_outlined,
                    color: AppTheme.infoBlue,
                  ),
                ),
                title: const Text('Recargar assets/charlas_cc_unsaac.csv'),
                subtitle: const Text(
                  'Restaura o actualiza las charlas oficiales incluidas en el proyecto.',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final raw = await rootBundle.loadString(
                    AppConfig.initialTalksCsvAsset,
                  );
                  await _processCsvContent(raw);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndImportCsvFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      String rawCsv;
      if (file.path != null) {
        rawCsv = await File(file.path!).readAsString();
      } else {
        rawCsv = await file.xFile.readAsString();
      }
      await _processCsvContent(rawCsv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al abrir CSV: $e'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    }
  }

  Future<void> _processCsvContent(String rawCsv) async {
    try {
      final summary =
          await ref.read(talksProvider.notifier).importFromCsv(rawCsv);
      await ref.read(syncProvider.notifier).refreshQueue();
      if (!mounted) return;
      final msg =
          'CSV procesado: ${summary.importedCount} nueva(s), ${summary.updatedCount} actualizada(s)'
          '${summary.errors.isNotEmpty ? ' (${summary.errors.length} fila(s) omitida(s))' : ''}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error procesando CSV: $e'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    }
  }

  Future<void> _syncFromRest() async {
    try {
      final merged =
          await ref.read(talksProvider.notifier).syncRemoteCatalog();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            merged > 0
                ? 'REST/JSON: se sincronizaron $merged charla(s) desde el servidor.'
                : 'Catálogo REST/JSON actualizado sin cambios nuevos.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo consultar REST: $e'),
          backgroundColor: AppTheme.warningAmber,
        ),
      );
    }
  }

  void _openTalkForm({TalkEntity? talk}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TalkFormPage(initialTalk: talk),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin ?? false;
    final talksState = ref.watch(talksProvider);
    final studentAttendance = isAdmin ? null : ref.watch(studentAttendanceProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(talksProvider.notifier).refreshTalks();
          if (!isAdmin && user != null) {
            await ref
                .read(studentAttendanceProvider.notifier)
                .loadStudentHistory(user.id);
          }
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isAdmin)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _showCsvImportOptions,
                              icon: const Icon(Icons.table_chart_outlined, size: 18),
                              label: const Text('Carga Masiva CSV'),
                            ),
                            OutlinedButton.icon(
                              onPressed: talksState.isSyncingRemote
                                  ? null
                                  : _syncFromRest,
                              icon: talksState.isSyncingRemote
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.cloud_download_outlined, size: 18),
                              label: const Text('Sincronizar REST'),
                            ),
                          ],
                        ),
                      ),
                    TalkFilterBar(
                      filter: talksState.filter,
                      areas: talksState.availableAreas,
                      speakers: talksState.availableSpeakers,
                      searchController: _searchController,
                      onQueryChanged: (q) {
                        ref.read(talksProvider.notifier).applyFilter(
                              talksState.filter.copyWith(query: q),
                            );
                      },
                      onFilterChanged: (f) {
                        ref.read(talksProvider.notifier).applyFilter(f);
                      },
                      onClear: () {
                        _searchController.clear();
                        ref.read(talksProvider.notifier).clearFilters();
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${talksState.talks.length} charla(s) programada(s)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (talksState.isLoading && talksState.talks.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (talksState.talks.isEmpty)
              SliverFillRemaining(
                child: EmptyStateView(
                  icon: Icons.event_busy_outlined,
                  title: 'No se encontraron charlas',
                  subtitle: talksState.filter.hasActiveFilters
                      ? 'Prueba limpiando los filtros de área, fecha o ponente.'
                      : 'Aún no hay charlas cargadas en el catálogo local.',
                  action: talksState.filter.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            ref.read(talksProvider.notifier).clearFilters();
                          },
                          child: const Text('Limpiar filtros'),
                        )
                      : null,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                sliver: SliverList.separated(
                  itemCount: talksState.talks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final talk = talksState.talks[index];
                    final att = studentAttendance?.findForTalk(talk.id);

                    return TalkCard(
                      talk: talk,
                      isAdmin: isAdmin,
                      studentAttendance: att,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TalkDetailPage(talkId: talk.id),
                          ),
                        );
                      },
                      onEdit: isAdmin ? () => _openTalkForm(talk: talk) : null,
                      onEmitQr: isAdmin
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AdminQrBroadcastPage(
                                    initialTalkId: talk.id,
                                  ),
                                ),
                              );
                            }
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openTalkForm(),
              backgroundColor: AppTheme.primaryCrimson,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva Charla'),
            )
          : null,
    );
  }
}
