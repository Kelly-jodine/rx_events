import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime selectedDate;
  late DateTime displayedMonth;

  final List<Map<String, dynamic>> events = [
    {
      'id': '1',
      'title': 'Tech Conference',
      'date': DateTime(2026, 9, 23),
      'time': '10:00 AM - 4:00 PM',
      'location': 'Grand Conference Hall',
      'status': 'Upcoming',
      'capacity': 500,
      'attendees': 320,
      'color': AppColors.primary,
    },
    {
      'id': '2',
      'title': 'Music Festival',
      'date': DateTime(2026, 9, 28),
      'time': '5:00 PM - 11:00 PM',
      'location': 'City Stadium',
      'status': 'Upcoming',
      'capacity': 1000,
      'attendees': 780,
      'color': Colors.purple,
    },
    {
      'id': '3',
      'title': 'Business Summit',
      'date': DateTime(2026, 10, 5),
      'time': '9:00 AM - 3:00 PM',
      'location': 'Business Center',
      'status': 'Upcoming',
      'capacity': 300,
      'attendees': 210,
      'color': Colors.orange,
    },
    {
      'id': '4',
      'title': 'Art Exhibition',
      'date': DateTime(2026, 10, 10),
      'time': '11:00 AM - 7:00 PM',
      'location': 'Modern Art Gallery',
      'status': 'Upcoming',
      'capacity': 200,
      'attendees': 145,
      'color': Colors.pink,
    },
    {
      'id': '5',
      'title': 'Startup Meetup',
      'date': DateTime(2026, 9, 23),
      'time': '6:00 PM - 9:00 PM',
      'location': 'Innovation Hub',
      'status': 'Upcoming',
      'capacity': 150,
      'attendees': 98,
      'color': Colors.blue,
    },
  ];

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    selectedDate = DateTime(today.year, today.month, today.day);
    displayedMonth = DateTime(today.year, today.month);
  }

  @override
  Widget build(BuildContext context) {
    final monthEvents = events.where((event) {
      final date = event['date'] as DateTime;
      return date.year == displayedMonth.year &&
          date.month == displayedMonth.month;
    }).length;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: context.bg,
        foregroundColor: context.textPrimary,
        elevation: 0,
        title: const Text('Calendar',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: IconButton(
              tooltip: 'Jump to today',
              onPressed: _goToToday,
              style: IconButton.styleFrom(
                backgroundColor: context.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(Icons.today_rounded, color: context.accent),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOverview(monthEvents),
              const SizedBox(height: 18),
              _buildCalendarCard(),
              const SizedBox(height: 24),
              _buildSelectedDateHeader(),
              const SizedBox(height: 14),
              _buildEventsForSelectedDate(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildOverview(int monthEvents) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: .78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('YOUR SCHEDULE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 8),
                Text(_monthName(displayedMonth),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    )),
                const SizedBox(height: 6),
                Text('$monthEvents event${monthEvents == 1 ? '' : 's'} this month',
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.calendar_month_rounded,
                color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMonthHeader(),
          const SizedBox(height: 16),
          _buildWeekdayHeader(),
          const SizedBox(height: 8),
          _buildCalendar(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(AppColors.primary, 'Event'),
              const SizedBox(width: 18),
              _legendDot(context.textFaint, 'Today'),
              const SizedBox(width: 18),
              _legendDot(Colors.orange, 'Selected'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    return Row(
      children: [
        _monthButton(Icons.chevron_left_rounded, _previousMonth),
        Expanded(
          child: Column(
            children: [
              Text(_monthName(displayedMonth),
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  )),
              const SizedBox(height: 3),
              Text('Tap a date to view events',
                  style: TextStyle(color: context.textFaint, fontSize: 11)),
            ],
          ),
        ),
        _monthButton(Icons.chevron_right_rounded, _nextMonth),
      ],
    );
  }

  Widget _monthButton(IconData icon, VoidCallback onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: context.accent),
      style: IconButton.styleFrom(
        backgroundColor: context.tintSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    );
  }

  Widget _buildWeekdayHeader() {
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: weekdays.map((day) {
        return Expanded(
          child: Center(
            child: Text(day,
                style: TextStyle(
                  color: context.textFaint,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                )),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalendar() {
    final firstDay = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final daysInMonth =
        DateTime(displayedMonth.year, displayedMonth.month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalCells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 2,
        childAspectRatio: .83,
      ),
      itemBuilder: (context, index) {
        final day = index - leading + 1;
        if (day < 1 || day > daysInMonth) return const SizedBox.shrink();
        return _buildDayCell(day);
      },
    );
  }

  Widget _buildDayCell(int day) {
    final date = DateTime(displayedMonth.year, displayedMonth.month, day);
    final selected = _isSameDay(date, selectedDate);
    final today = _isSameDay(date, DateTime.now());
    final hasEvents = events.any((event) =>
        _isSameDay(event['date'] as DateTime, date));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => selectedDate = date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : today
                  ? context.tintSurface
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: today && !selected
              ? Border.all(color: AppColors.primary.withValues(alpha: .7))
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: TextStyle(
                  color: selected ? Colors.white : context.textPrimary,
                  fontSize: 13,
                  fontWeight:
                      selected || today ? FontWeight.w800 : FontWeight.w500,
                )),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: hasEvents
                    ? (selected ? Colors.white : AppColors.primary)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: context.textFaint, fontSize: 11)),
      ],
    );
  }

  Widget _buildSelectedDateHeader() {
    final count = _eventsForDate(selectedDate).length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('EVENTS ON',
                  style: TextStyle(
                    color: context.textFaint,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  )),
              const SizedBox(height: 5),
              Text(_fullDate(selectedDate),
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  )),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: context.tintSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$count ${count == 1 ? 'event' : 'events'}',
              style: TextStyle(
                color: context.accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              )),
        ),
      ],
    );
  }

  Widget _buildEventsForSelectedDate() {
    final selectedEvents = _eventsForDate(selectedDate);
    if (selectedEvents.isEmpty) return _buildEmptyState();

    return Column(
      children: selectedEvents
          .map((event) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildEventCard(event),
              ))
          .toList(),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final color = event['color'] as Color;
    final attendees = event['attendees'] as int;
    final capacity = event['capacity'] as int;
    final fill = capacity == 0 ? 0.0 : (attendees / capacity).clamp(0.0, 1.0);

    return InkWell(
      onTap: () => _openEventDetails(event),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event['title'] as String,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          )),
                      const SizedBox(height: 7),
                      _eventMeta(Icons.access_time_rounded,
                          event['time'] as String),
                      const SizedBox(height: 4),
                      _eventMeta(Icons.location_on_outlined,
                          event['location'] as String),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: context.textFaint),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Text('$attendees attendees',
                    style: TextStyle(
                        color: context.textFaint,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('$capacity capacity',
                    style: TextStyle(color: context.textFaint, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: fill,
                minHeight: 5,
                backgroundColor: context.tintSurface,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventMeta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: context.textFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.textFaint, fontSize: 11)),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.outline),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: context.tintSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.event_available_rounded,
                size: 27, color: context.accent),
          ),
          const SizedBox(height: 12),
          Text('Nothing planned yet',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              )),
          const SizedBox(height: 5),
          Text('Your events for this day will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textFaint, fontSize: 12)),
        ],
      ),
    );
  }

  void _openEventDetails(Map<String, dynamic> event) {
    Navigator.pushNamed(context, AppRoutes.eventDetails, arguments: event);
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
      backgroundColor: context.card,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: context.textFaint,
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
        } else if (index == 2) {
          Navigator.pushReplacementNamed(context, AppRoutes.events);
        } else if (index == 3) {
          Navigator.pushReplacementNamed(context, AppRoutes.profile);
        }
      },
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard'),
        BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar'),
        BottomNavigationBarItem(
            icon: Icon(Icons.event_outlined),
            activeIcon: Icon(Icons.event_rounded),
            label: 'Events'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile'),
      ],
    );
  }

  List<Map<String, dynamic>> _eventsForDate(DateTime date) {
    return events.where((event) {
      return _isSameDay(event['date'] as DateTime, date);
    }).toList();
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  String _monthName(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _fullDate(DateTime date) {
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${weekdays[date.weekday - 1]}, '
        '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
