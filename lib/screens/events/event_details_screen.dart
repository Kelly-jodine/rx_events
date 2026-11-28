import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../services/active_organization.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';
import '../../services/event_time.dart';
import '../../services/reservation_repository.dart';

class EventDetailsScreen extends StatefulWidget {
  const EventDetailsScreen({super.key});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Map<Object?, Object?> _sessionEdits = const {};

  bool _isDescriptionExpanded = false;
  bool _routeLoaded = false;
  bool _isCancelling = false;
  ReservationSummary? _reservationSummary;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeLoaded) return;
    _routeLoaded = true;
    final id = _readText(_currentEvent(), 'id');
    if (id.isNotEmpty) _loadEvent(id);
  }

  Future<void> _loadEvent(String id) async {
    try {
      final repository = EventRepository();
      final event = await repository.getById(id);
      final imageUrl = await repository.signedImageUrl(event.imagePath);
      final start = EventTime.inZone(event.startsAt, event.timezone);
      final end = EventTime.inZone(event.endsAt, event.timezone);
      final eventMap = <String, Object?>{
        ...event.toJson(),
        'image': imageUrl ?? '',
        'date': '${start.day} ${_monthName(start.month)} ${start.year}',
        'time': '${_clockTime(start)} - ${_clockTime(end)}',
        'timeZone': event.timezone,
      };
      ReservationSummary? summary;
      if (ActiveOrganization.isOwner) {
        summary = await ReservationRepository().summaryForEvent(id);
      }
      if (mounted) {
        setState(() {
          _sessionEdits = eventMap;
          _reservationSummary = summary;
        });
      }
    } catch (_) {
      // Keep route data visible if the refresh is temporarily unavailable.
    }
  }

  static String _clockTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${value.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _openEditEvent() async {
    final updatedEvent = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.editEvent,
      arguments: _currentEvent(),
    );

    if (!mounted || updatedEvent is! Map) {
      return;
    }
    final id = updatedEvent['id']?.toString() ?? _readText(_currentEvent(), 'id');
    if (id.isNotEmpty) await _loadEvent(id);
  }

  Future<void> _cancelEvent() async {
    final id = _readText(_currentEvent(), 'id');
    if (id.isEmpty || _isCancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel event?'),
        content: const Text('The event will remain saved with cancelled status.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep event'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel event'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isCancelling = true);
    try {
      await EventRepository().cancel(id);
      if (!mounted) return;
      setState(() => _sessionEdits = {..._sessionEdits, 'status': 'cancelled'});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event cancelled.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userFacingError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  Map<Object?, Object?> _currentEvent() {
    final arguments = ModalRoute.of(context)?.settings.arguments;

    final routeEvent = arguments is Map<Object?, Object?>
        ? arguments
        : const <Object?, Object?>{};

    return <Object?, Object?>{...routeEvent, ..._sessionEdits};
  }

  @override
  Widget build(BuildContext context) {
    final event = _currentEvent();

    final title = _readText(
      event,
      'title',
      fallback: _readText(event, 'name', fallback: 'Event Details'),
    );

    final rawStatus = _readText(event, 'status');
    final status = switch (rawStatus) {
      'published' => 'Published',
      'draft' => 'Draft',
      'cancelled' => 'Cancelled',
      _ => rawStatus,
    };

    final imagePath = _readText(
      event,
      'image',
      fallback: _readText(event, 'imageUrl'),
    );

    final parsedDate = _parseDate(event['date']);

    final dateLabel = parsedDate != null
        ? '${parsedDate.day} '
              '${_monthName(parsedDate.month)} '
              '${parsedDate.year}'
        : _readText(event, 'date');

    final weekdayLabel = parsedDate != null
        ? _weekdayName(parsedDate.weekday)
        : 'Event date';

    final timeLabel = _readTimeRange(event);

    final timeZoneLabel = _readText(event, 'timeZone', fallback: 'UTC');

    final location = _readText(
      event,
      'location',
      fallback: _readText(event, 'venue', fallback: 'Location to be announced'),
    );

    final address = location.isEmpty ? 'Location not specified' : location;

    final attendees = _reservationSummary?.seatCount;

    final capacity =
        _readInt(event, 'capacity') ?? _readInt(event, 'maxAttendees');

    final String attendeesTitle;
    final String attendeesSubtitle;

    if (attendees != null && capacity != null) {
      attendeesTitle = '$attendees seats reserved';
      attendeesSubtitle = 'of $capacity capacity';
    } else if (attendees != null) {
      attendeesTitle = '$attendees seats reserved';
      attendeesSubtitle = 'Pending + confirmed reservations';
    } else if (capacity != null) {
      attendeesTitle = '$capacity Capacity';
      attendeesSubtitle = 'Capacity';
    } else {
      attendeesTitle = 'Unavailable';
      attendeesSubtitle = 'Reservation counts';
    }

    final description = _readText(event, 'description');

    final summary = _readText(event, 'summary', fallback: description);

    final blurb = summary.isEmpty
        ? 'No description provided for this event.'
        : summary;

    final details = description.isEmpty ? blurb : description;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Event Details'),
        actions: [
          if (ActiveOrganization.isOwner)
            IconButton(
              onPressed: _openEditEvent,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Event',
            ),
          if (ActiveOrganization.isOwner && rawStatus != 'cancelled')
            IconButton(
              onPressed: _isCancelling ? null : _cancelEvent,
              icon: const Icon(Icons.event_busy_outlined),
              tooltip: 'Cancel Event',
            ),
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
            icon: const Icon(Icons.notifications_none),
            tooltip: 'Notifications',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 230,
                  child: imagePath.isEmpty
                      ? _buildImagePlaceholder()
                      : imagePath.startsWith('assets/')
                      ? Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildImagePlaceholder();
                          },
                        )
                      : Image.network(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildImagePlaceholder();
                          },
                        ),
                ),

                if (status.isNotEmpty)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.image_outlined,
                          color: Colors.white,
                          size: 16,
                        ),
                        SizedBox(width: 5),
                        Text(
                          '1/1',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.card,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    blurb,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.blueGrey,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          icon: Icons.calendar_month_outlined,
                          title: dateLabel.isEmpty
                              ? 'Date to be announced'
                              : dateLabel,
                          subtitle: weekdayLabel,
                        ),
                      ),
                      Expanded(
                        child: _buildInfoItem(
                          icon: Icons.access_time_outlined,
                          title: timeLabel.isEmpty
                              ? 'Time to be announced'
                              : timeLabel,
                          subtitle: timeZoneLabel,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          icon: Icons.location_on_outlined,
                          title: location,
                          subtitle: address,
                        ),
                      ),
                      Expanded(
                        child: _buildInfoItem(
                          icon: Icons.people_outline,
                          title: attendeesTitle,
                          subtitle: attendeesSubtitle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.card,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isDescriptionExpanded = !_isDescriptionExpanded;
                          });
                        },
                        child: Text(
                          _isDescriptionExpanded ? 'Read less' : 'Read more',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    details,
                    maxLines: _isDescriptionExpanded ? null : 4,
                    overflow: _isDescriptionExpanded
                        ? null
                        : TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.blueGrey,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Organizer',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: context.tintSurface,
                        child: Icon(
                          Icons.event,
                          size: 30,
                          color: context.accent,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ActiveOrganization.organization?.name ?? 'Organization',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Event organizer',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blueGrey,
                              ),
                            ),
                          ],
                        ),
                      ),

                      OutlinedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.profile);
                        },
                        child: const Text('View Profile'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.calendar);
                      },
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: const Text('View Calendar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.accent,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: ActiveOrganization.isOwner ? _openEditEvent : null,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Event'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (ActiveOrganization.isOwner && rawStatus != 'cancelled')
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isCancelling ? null : _cancelEvent,
                    icon: const Icon(Icons.event_busy_outlined),
                    label: const Text('Cancel event'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.dangerText,
                      side: BorderSide(color: context.dangerText),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: context.tintSurface,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: context.accent, size: 21),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _readText(
    Map<Object?, Object?> event,
    String key, {
    String fallback = '',
  }) {
    final value = event[key];

    if (value == null) {
      return fallback;
    }

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  static int? _readInt(Map<Object?, Object?> event, String key) {
    final value = event[key];

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString().trim() ?? '');
  }

  static String _readTimeRange(Map<Object?, Object?> event) {
    final range = _readText(event, 'time');

    if (range.isNotEmpty) {
      return range;
    }

    final start = _readText(event, 'start');
    final end = _readText(event, 'end');

    if (start.isNotEmpty && end.isNotEmpty) {
      return '$start - $end';
    }

    return start.isNotEmpty ? start : end;
  }

  static DateTime? _parseDate(Object? value) {
    if (value is DateTime) {
      return value;
    }

    final text = value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final parsed = DateTime.tryParse(text);

    if (parsed != null) {
      return parsed;
    }

    final parts = text.split(RegExp(r'\s+'));

    if (parts.length != 3) {
      return null;
    }

    final day = int.tryParse(parts[0]);
    final month = _monthFromName(parts[1]);
    final year = int.tryParse(parts[2]);

    if (day == null || month == null || year == null) {
      return null;
    }

    return DateTime(year, month, day);
  }

  static int? _monthFromName(String name) {
    const months = [
      'january',
      'february',
      'march',
      'april',
      'may',
      'june',
      'july',
      'august',
      'september',
      'october',
      'november',
      'december',
    ];

    final index = months.indexOf(name.toLowerCase());

    return index == -1 ? null : index + 1;
  }

  static String _monthName(int month) {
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

    if (month < 1 || month > 12) {
      return '';
    }

    return months[month - 1];
  }

  static String _weekdayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    if (weekday < 1 || weekday > 7) {
      return '';
    }

    return days[weekday - 1];
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: context.tintSurface,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event, size: 50, color: context.accent),
          SizedBox(height: 10),
          Text(
            'Rx Events',
            style: TextStyle(
              color: context.accent,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Event image unavailable',
            style: TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
