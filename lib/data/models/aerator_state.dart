enum AeratorMode {
  auto,
  manual;

  String get wireValue => name;
  String get labelAr => this == auto ? 'تلقائي' : 'يدوي';

  static AeratorMode fromString(String? value) =>
      value == 'manual' ? AeratorMode.manual : AeratorMode.auto;
}

class AeratorLogEntry {
  const AeratorLogEntry({
    required this.id,
    required this.ts,
    required this.on,
    required this.reason,
    required this.doValue,
  });

  final String id;
  final DateTime ts;
  final bool on;
  final AeratorMode reason;
  final double doValue;

  String get descriptionAr {
    final action = on ? 'اشتغل' : 'وقف';
    final modeText = reason == AeratorMode.auto ? 'تلقائي' : 'يدوي';
    final doText = on
        ? 'الأكسجين المتوقع ${doValue.toStringAsFixed(1)}'
        : 'الأكسجين رجع ${doValue.toStringAsFixed(1)}';
    return '$action $modeText · $doText';
  }

  factory AeratorLogEntry.fromMap(String id, Map<dynamic, dynamic> map) {
    final tsSec = (map['ts'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return AeratorLogEntry(
      id: id,
      ts: DateTime.fromMillisecondsSinceEpoch(tsSec * 1000),
      on: (map['on'] as bool?) ?? false,
      reason: AeratorMode.fromString(map['reason'] as String?),
      doValue: (map['do'] as num?)?.toDouble() ?? 5.0,
    );
  }
}

/// Aerator control state & thresholds (`/ponds/{pondId}/aerator`).
class AeratorState {
  const AeratorState({
    required this.mode,
    required this.manualOn,
    required this.state,
    required this.startBelow,
    required this.stopAt,
    required this.log,
    required this.todayRunDuration,
  });

  final AeratorMode mode;
  final bool manualOn;
  final bool state;
  final double startBelow;
  final double stopAt;
  final List<AeratorLogEntry> log;
  final Duration todayRunDuration;

  bool get isAuto => mode == AeratorMode.auto;

  AeratorState copyWith({
    AeratorMode? mode,
    bool? manualOn,
    bool? state,
    double? startBelow,
    double? stopAt,
    List<AeratorLogEntry>? log,
    Duration? todayRunDuration,
  }) {
    return AeratorState(
      mode: mode ?? this.mode,
      manualOn: manualOn ?? this.manualOn,
      state: state ?? this.state,
      startBelow: startBelow ?? this.startBelow,
      stopAt: stopAt ?? this.stopAt,
      log: log ?? this.log,
      todayRunDuration: todayRunDuration ?? this.todayRunDuration,
    );
  }

  factory AeratorState.fromMap(Map<dynamic, dynamic> map) {
    final rawLog = map['log'] as Map<dynamic, dynamic>? ?? const {};
    final entries = rawLog.entries
        .where((e) => e.value is Map)
        .map((e) => AeratorLogEntry.fromMap(
              e.key.toString(),
              e.value as Map<dynamic, dynamic>,
            ))
        .toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    return AeratorState(
      mode: AeratorMode.fromString(map['mode'] as String?),
      manualOn: (map['manual_on'] as bool?) ?? false,
      state: (map['state'] as bool?) ?? false,
      startBelow: (map['start_below'] as num?)?.toDouble() ?? 4.5,
      stopAt: (map['stop_at'] as num?)?.toDouble() ?? 5.5,
      log: entries,
      todayRunDuration: _computeTodayDuration(entries),
    );
  }

  static Duration _computeTodayDuration(List<AeratorLogEntry> entries) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final sorted = entries
        .where((e) => !e.ts.isBefore(startOfDay))
        .toList()
      ..sort((a, b) => a.ts.compareTo(b.ts));

    var total = Duration.zero;
    DateTime? activeStart;
    for (final entry in sorted) {
      if (entry.on && activeStart == null) {
        activeStart = entry.ts;
      } else if (!entry.on && activeStart != null) {
        total += entry.ts.difference(activeStart);
        activeStart = null;
      }
    }
    if (activeStart != null) {
      total += now.difference(activeStart);
    }
    return total;
  }
}
