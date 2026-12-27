import 'package:material_ui/material_ui.dart';

/// One dated, real record counted by [StatisticsPanel].
class StatisticEvent {
  final DateTime date;
  final String category;
  const StatisticEvent(this.date, this.category);
}

class StatisticCategory {
  final String label;
  final Color color;
  const StatisticCategory(this.label, this.color);
}

enum StatisticRange { day, week, month, year }

extension on StatisticRange {
  String get label => switch (this) {
    StatisticRange.day => 'Day',
    StatisticRange.week => 'Week',
    StatisticRange.month => 'Month',
    StatisticRange.year => 'Year',
  };
}

class _Bucket {
  final String label;
  final DateTime start;
  final DateTime end;
  final bool active;
  int count = 0;
  _Bucket(this.label, this.start, this.end, this.active);
}

/// Reference statistics composition, reusable on dashboards and the
/// full Statistics screen: Day/Week/Month/Year black-pill selector,
/// large white chart card with seven vertical bars (current bucket in
/// mint over a diagonal hatch), then a category card with horizontal
/// pastel progress bars. Counts only the [events] it is given — real
/// dated records; a period with none honestly shows zeroes.
class StatisticsPanel extends StatefulWidget {
  final List<StatisticEvent> events;
  final List<StatisticCategory> categories;

  /// Small caption above the headline value, e.g. 'Appointment activity'.
  final String activityLabel;

  /// Category card heading, e.g. "Today's Practice by Category".
  final String categoryTitle;
  final DateTime? nowOverride;
  final StatisticRange initialRange;

  const StatisticsPanel({
    super.key,
    required this.events,
    required this.categories,
    required this.activityLabel,
    required this.categoryTitle,
    this.nowOverride,
    this.initialRange = StatisticRange.week,
  });

  static const lavender = Color(0xFFDCD1ED);
  static const mint = Color(0xFFC8DFDC);
  static const yellow = Color(0xFFF8E5A5);
  static const blue = Color(0xFFB9C6E3);

  @override
  State<StatisticsPanel> createState() => _StatisticsPanelState();
}

class _StatisticsPanelState extends State<StatisticsPanel> {
  late StatisticRange _range = widget.initialRange;
  static const _charcoal = Color(0xFF282828);
  static const _black = Color(0xFF171717);
  static const _muted = Color(0xFF76716C);

  DateTime get _now => widget.nowOverride ?? DateTime.now();

  List<_Bucket> _buckets() {
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    switch (_range) {
      case StatisticRange.day:
        return [
          for (var i = 6; i >= 0; i--)
            _Bucket(
              weekdays[today.subtract(Duration(days: i)).weekday - 1],
              today.subtract(Duration(days: i)),
              today.subtract(Duration(days: i - 1)),
              i == 0,
            ),
        ];
      case StatisticRange.week:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return [
          for (var i = 0; i < 7; i++)
            _Bucket(
              weekdays[i],
              monday.add(Duration(days: i)),
              monday.add(Duration(days: i + 1)),
              monday.add(Duration(days: i)) == today,
            ),
        ];
      case StatisticRange.month:
        final first = DateTime(now.year, now.month, 1);
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        return [
          for (var i = 0; i < 7; i++)
            _Bucket(
              '${1 + i * 4}',
              first.add(Duration(days: i * 4)),
              i == 6 ? nextMonth : first.add(Duration(days: (i + 1) * 4)),
              !today.isBefore(first.add(Duration(days: i * 4))) &&
                  today.isBefore(
                    i == 6 ? nextMonth : first.add(Duration(days: (i + 1) * 4)),
                  ),
            ),
        ];
      case StatisticRange.year:
        return [
          for (var i = 6; i >= 0; i--)
            _Bucket(
              months[DateTime(now.year, now.month - i).month - 1],
              DateTime(now.year, now.month - i, 1),
              DateTime(now.year, now.month - i + 1, 1),
              i == 0,
            ),
        ];
    }
  }

  String get _windowLabel => switch (_range) {
    StatisticRange.day => 'records in the last 7 days',
    StatisticRange.week => 'records this week',
    StatisticRange.month => 'records this month',
    StatisticRange.year => 'records in the last 7 months',
  };

  @override
  Widget build(BuildContext context) {
    final buckets = _buckets();
    final inWindow = <StatisticEvent>[];
    for (final e in widget.events) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (day.isBefore(buckets.first.start) ||
          !day.isBefore(buckets.last.end)) {
        continue;
      }
      inWindow.add(e);
      for (final b in buckets) {
        if (!day.isBefore(b.start) && day.isBefore(b.end)) {
          b.count++;
          break;
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _segmented(),
        const SizedBox(height: 14),
        _chartCard(buckets, inWindow.length),
        const SizedBox(height: 16),
        _categoryCard(inWindow),
      ],
    );
  }

  Widget _segmented() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final range in StatisticRange.values)
            Expanded(
              child: Material(
                color: range == _range ? _black : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _range = range),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      range.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: range == _range ? Colors.white : _muted,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chartCard(List<_Bucket> buckets, int total) {
    final maxCount = buckets.fold<int>(0, (m, b) => b.count > m ? b.count : m);
    final active = buckets.where((b) => b.active).firstOrNull;
    // Real share of the window in the current bucket (reference black
    // pill) — no invented target.
    final activeShare = (active == null || total == 0)
        ? 0
        : (active.count / total * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.activityLabel,
                  style: const TextStyle(color: _muted, fontSize: 11.5),
                ),
              ),
              Text(
                'Window: ${_range.label}',
                style: const TextStyle(color: _muted, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '$total ${total == 1 ? 'record' : 'records'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _charcoal,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _black,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$activeShare%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              if (active != null)
                Text(
                  '${active.label}: ${active.count}',
                  style: const TextStyle(
                    color: _charcoal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          Text(
            _windowLabel,
            style: const TextStyle(color: _muted, fontSize: 11.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 240,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _HatchPainter())),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final bucket in buckets)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${bucket.count}',
                              style: TextStyle(
                                color: bucket.active ? _charcoal : _muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              width: 40,
                              height: maxCount == 0
                                  ? 16
                                  : 16 + 150 * (bucket.count / maxCount),
                              decoration: BoxDecoration(
                                gradient: bucket.active
                                    ? const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFD9E9E6),
                                          Color(0xFF8FB8B2),
                                        ],
                                      )
                                    : null,
                                color: bucket.active
                                    ? null
                                    : const Color(0xFFEFEDEA),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              bucket.label,
                              style: TextStyle(
                                color: bucket.active ? _charcoal : _muted,
                                fontSize: 11.5,
                                fontWeight: bucket.active
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (total == 0) ...[
            const SizedBox(height: 10),
            const Text(
              'No records in this period yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _categoryCard(List<StatisticEvent> inWindow) {
    final total = inWindow.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.categoryTitle,
            style: const TextStyle(
              color: _charcoal,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < widget.categories.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _categoryRow(
              widget.categories[i],
              inWindow
                  .where((e) => e.category == widget.categories[i].label)
                  .length,
              total,
            ),
          ],
        ],
      ),
    );
  }

  Widget _categoryRow(StatisticCategory category, int count, int total) {
    final fraction = total == 0 ? 0.0 : count / total;
    final percent = (fraction * 100).round();
    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            category.label,
            style: const TextStyle(color: _charcoal, fontSize: 13),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = count == 0
                  ? 0.0
                  : (fraction * constraints.maxWidth).clamp(
                      64.0,
                      constraints.maxWidth,
                    );
              return Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  width: width,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: category.color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: count == 0
                      ? null
                      : Text(
                          '$count · $percent%',
                          style: const TextStyle(
                            color: _charcoal,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              );
            },
          ),
        ),
        if (count == 0)
          const Text('0 · 0%', style: TextStyle(color: _muted, fontSize: 11.5)),
      ],
    );
  }
}

/// Light diagonal hatch behind the chart bars (reference texture).
class _HatchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF0EEE9)
      ..strokeWidth = 7;
    const step = 26.0;
    for (var x = -size.height; x < size.width; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
