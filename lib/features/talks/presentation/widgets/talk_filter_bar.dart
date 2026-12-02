import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/talk_filter.dart';

class TalkFilterBar extends StatelessWidget {
  const TalkFilterBar({
    super.key,
    required this.filter,
    required this.areas,
    required this.speakers,
    required this.searchController,
    required this.onQueryChanged,
    required this.onFilterChanged,
    required this.onClear,
  });

  final TalkFilter filter;
  final List<String> areas;
  final List<String> speakers;
  final TextEditingController searchController;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<TalkFilter> onFilterChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: searchController,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: 'Buscar charla, ponente, área o auditorio...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      searchController.clear();
                      onQueryChanged('');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(
                    filter.date != null
                        ? DateFormatter.toShortDate(filter.date!)
                        : 'Fecha',
                  ),
                  avatar: const Icon(Icons.event_outlined, size: 16),
                  selected: filter.date != null,
                  onSelected: (_) async {
                    if (filter.date != null) {
                      onFilterChanged(filter.copyWith(clearDate: true));
                      return;
                    }
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 12, 2),
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2028),
                    );
                    if (picked != null) {
                      onFilterChanged(filter.copyWith(date: picked));
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: PopupMenuButton<String?>(
                  tooltip: 'Filtrar por ponente',
                  onSelected: (speaker) {
                    if (speaker == null || speaker.isEmpty) {
                      onFilterChanged(filter.copyWith(clearSpeaker: true));
                    } else {
                      onFilterChanged(filter.copyWith(speaker: speaker));
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem<String?>(
                      value: '',
                      child: Text('Todos los ponentes'),
                    ),
                    ...speakers.map(
                      (s) => PopupMenuItem<String?>(value: s, child: Text(s)),
                    ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.record_voice_over_outlined, size: 16),
                    label: Text(
                      filter.speaker ?? 'Ponente',
                      overflow: TextOverflow.ellipsis,
                    ),
                    backgroundColor: filter.speaker != null
                        ? AppTheme.primaryCrimson.withValues(alpha: 0.14)
                        : null,
                  ),
                ),
              ),
              ...areas.map((area) {
                final selected = filter.area == area;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(area),
                    selected: selected,
                    onSelected: (val) {
                      onFilterChanged(
                        val
                            ? filter.copyWith(area: area)
                            : filter.copyWith(clearArea: true),
                      );
                    },
                  ),
                );
              }),
              if (filter.hasActiveFilters)
                TextButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                  label: const Text('Limpiar'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
