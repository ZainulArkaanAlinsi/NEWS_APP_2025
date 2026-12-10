import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/capabilities.dart';
import '../models/news_filters.dart';
import '../theme/glass_surface.dart';
import '../theme/tokens.dart';
import '../utils/formatting.dart';
import '../utils/haptics.dart';
import 'segmented_control.dart';

const String globalProviderNote = 'Butuh provider global — belum dikonfigurasi';

/// Opens the filter sheet and returns the chosen filters, or null if
/// dismissed. Options the backend cannot serve are shown disabled with the
/// reason.
Future<NewsFilters?> showSearchFilterSheet(
  BuildContext context, {
  required NewsFilters initial,
  required Capabilities? capabilities,
  required bool capabilitiesFailed,
  required bool isSearch,
  required Future<void> Function() onRetryCapabilities,
}) {
  return showModalBottomSheet<NewsFilters>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black45,
    builder: (_) => SearchFilterSheet(
      initial: initial,
      capabilities: capabilities,
      capabilitiesFailed: capabilitiesFailed,
      isSearch: isSearch,
      onRetryCapabilities: onRetryCapabilities,
    ),
  );
}

class SearchFilterSheet extends StatefulWidget {
  const SearchFilterSheet({
    super.key,
    required this.initial,
    required this.capabilities,
    required this.capabilitiesFailed,
    required this.isSearch,
    required this.onRetryCapabilities,
  });

  final NewsFilters initial;
  final Capabilities? capabilities;
  final bool capabilitiesFailed;
  final bool isSearch;
  final Future<void> Function() onRetryCapabilities;

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late NewsFilters _draft = widget.initial;

  static const double _headerHeight = 78;

  void _set(NewsFilters next) {
    tick();
    setState(() => _draft = next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) => ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Z.rSheet),
        ),
        child: ColoredBox(
          color: t.sheetBackground,
          child: Stack(
            children: [
              ListView(
                controller: scroll,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: EdgeInsets.only(
                  top: _headerHeight,
                  bottom: bottom + 96,
                ),
                children: _sections(context),
              ),
              // Glass grabber + title area: lists scroll under it.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _headerHeight,
                child: GlassSurface(
                  border: false,
                  child: Column(
                    children: [
                      const SizedBox(height: Z.sm),
                      Container(
                        width: 36,
                        height: 5,
                        decoration: BoxDecoration(
                          color: t.tertiaryLabel,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Z.sm,
                          ),
                          child: Row(
                            children: [
                              CupertinoButton(
                                minimumSize: const Size(
                                  Z.minTouch,
                                  Z.minTouch,
                                ),
                                onPressed: () =>
                                    _set(NewsFilters.none),
                                child: Text(
                                  'Atur ulang',
                                  style: t.callout.copyWith(color: t.accent),
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: Text('Filter', style: t.headline),
                                ),
                              ),
                              CupertinoButton(
                                minimumSize: const Size(
                                  Z.minTouch,
                                  Z.minTouch,
                                ),
                                onPressed: () => Navigator.pop(context),
                                child: Text(
                                  'Batal',
                                  style: t.callout.copyWith(color: t.accent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(Z.xl, Z.md, Z.xl, bottom + Z.md),
                  decoration: BoxDecoration(
                    color: t.sheetBackground,
                    border: Border(
                      top: BorderSide(color: t.separator, width: Z.hairline),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      color: t.accentFill,
                      minimumSize: const Size.fromHeight(Z.minTouch),
                      borderRadius: BorderRadius.circular(Z.rField),
                      onPressed: () => Navigator.pop(context, _draft),
                      child: Text(
                        'Terapkan',
                        style: t.callout.copyWith(
                          color: t.onAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context) {
    final t = context.zer;
    final caps = widget.capabilities;
    if (caps == null) {
      return [
        Padding(
          padding: const EdgeInsets.all(Z.xxxl),
          child: widget.capabilitiesFailed
              ? Column(
                  children: [
                    Text(
                      'Daftar filter belum bisa dimuat dari server.',
                      textAlign: TextAlign.center,
                      style: t.subhead,
                    ),
                    const SizedBox(height: Z.md),
                    CupertinoButton.filled(
                      color: t.accent,
                      onPressed: () async {
                        await widget.onRetryCapabilities();
                        if (mounted) Navigator.pop(context, _draft);
                      },
                      child: const Text('Coba lagi'),
                    ),
                  ],
                )
              : const Center(child: CupertinoActivityIndicator()),
        ),
      ];
    }

    return [
      _section(
        'Lokasi',
        [
          _row('Semua', _draft.country == null,
              () => _set(_draft.copyWith(country: null))),
          ..._codeRows(
            caps.countries,
            caps.countryEnabled,
            countryName,
            _draft.country,
            (c) => _set(_draft.copyWith(country: c)),
          ),
        ],
        footer: _note(caps.countries.any((c) => !caps.countryEnabled(c))),
      ),
      _section(
        'Bahasa',
        [
          _row('Semua', _draft.language == null,
              () => _set(_draft.copyWith(language: null))),
          ..._codeRows(
            caps.languages,
            caps.languageEnabled,
            languageName,
            _draft.language,
            (c) => _set(_draft.copyWith(language: c)),
          ),
        ],
        footer: _note(caps.languages.any((c) => !caps.languageEnabled(c))),
      ),
      _section(
        'Kategori',
        [
          _row('Semua', _draft.category == null,
              () => _set(_draft.copyWith(category: null))),
          for (final c in caps.categories)
            _row(
              c.label,
              _draft.category == c.key,
              c.enabled ? () => _set(_draft.copyWith(category: c.key)) : null,
              reason: c.enabled ? null : 'Butuh provider global',
            ),
        ],
        footer: _note(caps.categories.any((c) => !c.enabled)),
      ),
      _section('Tanggal', [
        for (final entry in const {
          DateRangeFilter.any: 'Terbaru',
          DateRangeFilter.last24h: '24 jam',
          DateRangeFilter.last7d: '7 hari',
          DateRangeFilter.last30d: '30 hari',
          DateRangeFilter.custom: 'Pilih tanggal',
        }.entries)
          _row(
            entry.key == DateRangeFilter.custom && _draft.from != null
                ? '${_shortDate(_draft.from!)} - ${_shortDate(_draft.to ?? _draft.from!)}'
                : entry.value,
            _draft.date == entry.key,
            () => entry.key == DateRangeFilter.custom
                ? _pickRange(context)
                : _set(
                    _draft.copyWith(date: entry.key, from: null, to: null),
                  ),
          ),
      ]),
      if (widget.isSearch)
        _section(
          'Urutkan',
          [
            _row('Terbaru', _draft.sort == SortMode.latest,
                () => _set(_draft.copyWith(sort: SortMode.latest))),
            _row(
              'Paling relevan',
              _draft.sort == SortMode.relevance,
              caps.relevanceSortEnabled
                  ? () => _set(_draft.copyWith(sort: SortMode.relevance))
                  : null,
              reason:
                  caps.relevanceSortEnabled ? null : 'Butuh provider global',
            ),
          ],
          footer: _note(!caps.relevanceSortEnabled),
        ),
      if (caps.publishers.isNotEmpty)
        _section('Sumber (maks. ${NewsFilters.maxDomains})', [
          for (final p in caps.publishers)
            _row(
              p.name,
              _draft.domains.contains(p.domain),
              _draft.domains.contains(p.domain) ||
                      _draft.domains.length < NewsFilters.maxDomains
                  ? () {
                      final list = [..._draft.domains];
                      list.contains(p.domain)
                          ? list.remove(p.domain)
                          : list.add(p.domain);
                      _set(_draft.copyWith(domains: list));
                    }
                  : null,
              reason: _draft.domains.contains(p.domain) ||
                      _draft.domains.length < NewsFilters.maxDomains
                  ? null
                  : 'Maksimal ${NewsFilters.maxDomains} sumber',
            ),
        ]),
    ];
  }

  String? _note(bool anyDisabled) => anyDisabled ? globalProviderNote : null;

  /// Enabled codes first, then disabled ones (dimmed, not selectable).
  List<Widget> _codeRows(
    List<String> codes,
    bool Function(String) enabled,
    String Function(String) label,
    String? selected,
    void Function(String) assign,
  ) {
    return [
      for (final c in codes.where(enabled))
        _row(label(c), selected == c, () => assign(c)),
      for (final c in codes.where((c) => !enabled(c)))
        _row(label(c), false, null, reason: 'Butuh provider global'),
    ];
  }

  Widget _section(String title, List<Widget> rows, {String? footer}) {
    final t = context.zer;
    return CupertinoListSection.insetGrouped(
      backgroundColor: Colors.transparent,
      separatorColor: t.separator,
      header: Text(title, style: t.footnote),
      footer: footer == null
          ? null
          : Row(
              children: [
                Icon(CupertinoIcons.info, size: 14, color: t.secondaryLabel),
                const SizedBox(width: Z.xs),
                Expanded(child: Text(footer, style: t.caption)),
              ],
            ),
      children: rows,
    );
  }

  /// A null [onTap] renders the row disabled with its [reason].
  Widget _row(
    String label,
    bool selected,
    VoidCallback? onTap, {
    String? reason,
  }) {
    final t = context.zer;
    final enabled = onTap != null;
    return Semantics(
      selected: selected,
      enabled: enabled,
      child: CupertinoListTile(
        backgroundColor: t.sheetGroup,
        onTap: onTap,
        title: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Text(label, style: t.callout.copyWith(color: t.label)),
        ),
        subtitle: reason == null
            ? null
            : Opacity(
                opacity: 0.7,
                child: Text(reason, style: t.caption),
              ),
        trailing: selected
            ? Icon(CupertinoIcons.checkmark_alt, size: 20, color: t.accent)
            : null,
      ),
    );
  }

  String _shortDate(DateTime d) => '${d.day}/${d.month}/${d.year % 100}';

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showCupertinoModalPopup<DateTimeRange>(
      context: context,
      builder: (_) => _RangePicker(
        first: DateTime(now.year - 2),
        last: now,
        initial: _draft.from != null && _draft.to != null
            ? DateTimeRange(start: _draft.from!, end: _draft.to!)
            : DateTimeRange(
                start: now.subtract(const Duration(days: 7)),
                end: now,
              ),
      ),
    );
    if (picked == null || !mounted) return;
    _set(
      _draft.copyWith(
        date: DateRangeFilter.custom,
        from: picked.start,
        to: picked.end,
      ),
    );
  }
}

/// Two wheel date pickers (from / to) in an iOS popup.
class _RangePicker extends StatefulWidget {
  const _RangePicker({
    required this.first,
    required this.last,
    required this.initial,
  });

  final DateTime first;
  final DateTime last;
  final DateTimeRange initial;

  @override
  State<_RangePicker> createState() => _RangePickerState();
}

class _RangePickerState extends State<_RangePicker> {
  late DateTime _from = widget.initial.start;
  late DateTime _to = widget.initial.end;
  bool _editingFrom = true;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Material(
      color: t.surface,
      child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(Z.md),
            child: Row(
              children: [
                CupertinoButton(
                  minimumSize: const Size(Z.minTouch, Z.minTouch),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                Expanded(
                  child: SegmentedControl<bool>(
                    value: _editingFrom,
                    options: {
                      true: 'Dari ${_shortDate(_from)}',
                      false: 'Sampai ${_shortDate(_to)}',
                    },
                    onChanged: (v) => setState(() => _editingFrom = v),
                  ),
                ),
                CupertinoButton(
                  minimumSize: const Size(Z.minTouch, Z.minTouch),
                  onPressed: () {
                    final start = _from.isBefore(_to) ? _from : _to;
                    final end = _from.isBefore(_to) ? _to : _from;
                    Navigator.pop(
                      context,
                      DateTimeRange(start: start, end: end),
                    );
                  },
                  child: const Text('Selesai'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 200,
            child: CupertinoDatePicker(
              key: ValueKey(_editingFrom),
              mode: CupertinoDatePickerMode.date,
              initialDateTime: _editingFrom ? _from : _to,
              minimumDate: widget.first,
              maximumDate: widget.last,
              onDateTimeChanged: (d) => setState(() =>
                  _editingFrom ? _from = d : _to = d),
            ),
          ),
        ],
      ),
      ),
    );
  }

  String _shortDate(DateTime d) => '${d.day}/${d.month}/${d.year % 100}';
}
