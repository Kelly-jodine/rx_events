import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/event.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime selectedDate;
  late DateTime displayedMonth;

  List<Event> events = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();

    selectedDate = DateTime(today.year, today.month, today.day);

    displayedMonth = DateTime(today.year, today.month);
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await EventRepository().list();
      if (mounted) setState(() => events = rows);
    } catch (error) {
      if (mounted) setState(() => _error = userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Calendar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'Today',
            onPressed: _goToToday,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: _loadEvents, child: const Text('Retry'))])))
              : RefreshIndicator(onRefresh: _loadEvents, child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCalendarCard(),
            const SizedBox(height: 20),
            _buildSelectedDateHeader(),
            const SizedBox(height: 12),
            _buildEventsForSelectedDate(),
          ],
        ),
      )),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMonthHeader(),
          const SizedBox(height: 18),
          _buildWeekdayHeader(),
          const SizedBox(height: 8),
          _buildCalendar(),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: _previousMonth,
          icon: const Icon(Icons.chevron_left),
          color: context.accent,
        ),
        Text(
          _monthName(displayedMonth),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        IconButton(
          onPressed: _nextMonth,
          icon: const Icon(Icons.chevron_right),
          color: context.accent,
        ),
      ],
    );
  }

  Widget _buildWeekdayHeader() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Table(
      children: [
        TableRow(
          children: weekdays.map((day) {
            return Center(
              child: Text(
                day,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textFaint,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCalendar() {
    final firstDayOfMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month,
      1,
    );

    final daysInMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      0,
    ).day;

    final leadingEmptyCells = firstDayOfMonth.weekday - 1;

    final List<Widget> cells = [];

    for (int i = 0; i < leadingEmptyCells; i++) {
      cells.add(const SizedBox(height: 46));
    }

    for (int day = 1; day <= daysInMonth; day++) {
      cells.add(_buildDayCell(day));
    }

    while (cells.length % 7 != 0) {
      cells.add(const SizedBox(height: 46));
    }

    final List<TableRow> rows = [];

    for (int i = 0; i < cells.length; i += 7) {
      rows.add(TableRow(children: cells.sublist(i, i + 7)));
    }

    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  Widget _buildDayCell(int day) {
    final date = DateTime(displayedMonth.year, displayedMonth.month, day);

    final isSelected = _isSameDay(date, selectedDate);
    final isToday = _isSameDay(date, DateTime.now());

    final hasEvents = events.any((event) => _isSameDay(event.startsAt.toLocal(), date));

    return SizedBox(
      height: 46,
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedDate = date;
          });
        },
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary
                  : isToday
                  ? context.tintSurface
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !isSelected
                  ? Border.all(color: AppColors.primary, width: 1.5)
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected || isToday
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: isSelected ? Colors.white : context.textPrimary,
                  ),
                ),
                if (hasEvents)
                  Positioned(
                    bottom: 3,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isSelected ? context.card : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedDateHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selected Date',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 3),
            Text(
              _fullDate(selectedDate),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
          ],
        ),
        Text(
          '${_eventsForDate(selectedDate).length} event${_eventsForDate(selectedDate).length == 1 ? '' : 's'}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.accent,
          ),
        ),
      ],
    );
  }

  Widget _buildEventsForSelectedDate() {
    final selectedEvents = _eventsForDate(selectedDate);

    if (selectedEvents.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: selectedEvents.map((event) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildEventCard(event),
        );
      }).toList(),
    );
  }

  Widget _buildEventCard(Event event) {
    final color = event.status == EventStatus.published
        ? AppColors.primary
        : event.status == EventStatus.cancelled ? Colors.red : Colors.orange;
    final start = event.startsAt.toLocal();
    final end = event.endsAt.toLocal();

    return GestureDetector(
      onTap: () => _openEventDetails(event),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.outline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 5,
              height: 75,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_outlined,
                        size: 15,
                        color: context.textFaint,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${_clockTime(start)} – ${_clockTime(end)} · ${event.status.databaseValue}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textFaint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: context.textFaint,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          event.location?.isNotEmpty == true ? event.location! : 'Location not specified',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textFaint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.outline),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 45,
            color: context.textFaint,
          ),
          const SizedBox(height: 10),
          Text(
            'No events scheduled',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'There are no events on this date.',
            style: TextStyle(fontSize: 12, color: context.textFaint),
          ),
        ],
      ),
    );
  }

  void _openEventDetails(Event event) {
    Navigator.pushNamed(context, AppRoutes.eventDetails, arguments: event.toJson());
  }

  String _clockTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    return '$hour:${value.minute.toString().padLeft(2, '0')} ${value.hour < 12 ? 'AM' : 'PM'}';
  }

  void _goToToday() {
    final today = DateTime.now();

    setState(() {
      selectedDate = DateTime(today.year, today.month, today.day);

      displayedMonth = DateTime(today.year, today.month);
    });
  }

  void _previousMonth() {
    setState(() {
      displayedMonth = DateTime(displayedMonth.year, displayedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      displayedMonth = DateTime(displayedMonth.year, displayedMonth.month + 1);
    });
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 1,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: Colors.grey,
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
        }

        if (index == 1) {
          return;
        }

        if (index == 2) {
          Navigator.pushReplacementNamed(context, AppRoutes.events);
        }

        if (index == 3) {
          Navigator.pushReplacementNamed(context, AppRoutes.profile);
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_month_outlined),
          activeIcon: Icon(Icons.calendar_month),
          label: 'Calendar',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.event_outlined),
          activeIcon: Icon(Icons.event),
          label: 'Events',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  List<Event> _eventsForDate(DateTime date) {
    return events.where((event) {
      return _isSameDay(event.startsAt.toLocal(), date);
    }).toList();
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  String _monthName(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  String _fullDate(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[date.weekday - 1]}, '
        '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
