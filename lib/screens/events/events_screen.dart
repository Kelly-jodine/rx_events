import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/event.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String selectedFilter = 'All';
  String searchQuery = '';
  List<Map<String, String>> events = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = EventRepository();
      final result = await repository.list(search: searchQuery);
      final cards = await Future.wait(result.map((event) async {
        final start = event.startsAt.toLocal();
        final image = await repository.signedImageUrl(event.imagePath);
        return <String, String>{
          'id': event.id,
          'title': event.title,
          'date': '${start.day.toString().padLeft(2, '0')}/'
              '${start.month.toString().padLeft(2, '0')}/${start.year}',
          'location': event.location ?? 'Location not set',
          'status': event.status.databaseValue,
          'description': event.description ?? '',
          'organization_id': event.organizationId,
          'created_by': event.createdBy,
          'starts_at': event.startsAt.toIso8601String(),
          'ends_at': event.endsAt.toIso8601String(),
          'timezone': event.timezone,
          'capacity': event.capacity?.toString() ?? '',
          'image_path': event.imagePath ?? '',
          'image': image ?? '',
        };
      }));
      if (mounted) setState(() => events = cards);
    } catch (error) {
      if (mounted) setState(() => _error = userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, String>> get filteredEvents {
    final now = DateTime.now();
    return events.where((event) {
      final status = event['status'];
      final end = DateTime.tryParse(event['ends_at'] ?? '');
      return switch (selectedFilter) {
        'All' => true,
        'Published' => status == EventStatus.published.databaseValue,
        'Upcoming' => status == EventStatus.published.databaseValue &&
            (end?.isAfter(now) ?? false),
        'Draft' => status == EventStatus.draft.databaseValue,
        'Cancelled' => status == EventStatus.cancelled.databaseValue,
        'Completed' => status == EventStatus.published.databaseValue &&
            (end?.isBefore(now) ?? false),
        _ => true,
      };
    }).toList();
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filter Events',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 15),
                _buildFilterOption('All'),
                _buildFilterOption('Upcoming'),
                _buildFilterOption('Published'),
                _buildFilterOption('Draft'),
                _buildFilterOption('Cancelled'),
                _buildFilterOption('Completed'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterOption(String filter) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selectedFilter == filter
            ? Icons.radio_button_checked
            : Icons.radio_button_unchecked,
        color: context.accent,
      ),
      title: Text(filter),
      onTap: () {
        setState(() {
          selectedFilter = filter;
        });

        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: const Text('Events'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Events',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              onChanged: (value) {
                searchQuery = value;
                _load();
              },
              decoration: InputDecoration(
                hintText: 'Search events...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showFilterOptions,
                    icon: const Icon(Icons.filter_list),
                    label: Text(
                      selectedFilter == 'All' ? 'Filter' : selectedFilter,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.accent,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final createdEvent = await Navigator.pushNamed<Object?>(
                        context,
                        AppRoutes.createEvent,
                      );

                      if (mounted && createdEvent != null) await _load();
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Create'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _load, child: const Text('Retry')),
                        ],
                      ),
                    )
                  : filteredEvents.isEmpty
                  ? const Center(
                      child: Text(
                        'No events found.',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: filteredEvents.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final event = filteredEvents[index];

                        return _buildEventCard(event: event);
                      },
                    )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventCard({required Map<String, String> event}) {
    final title = event['title'] ?? '';
    final date = event['date'] ?? '';
    final location = event['location'] ?? '';
    final image = event['image'] ?? '';
    final rawStatus = event['status'] ?? '';
    final status = switch (rawStatus) {
      'published' => 'Published',
      'cancelled' => 'Cancelled',
      _ => 'Draft',
    };

    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            AppRoutes.eventDetails,
            arguments: event,
          );
        },
        child: SizedBox(
          height: 145,
          child: Row(
            children: [
              SizedBox(
                width: 125,
                height: double.infinity,
                child: image.isEmpty
                    ? _buildImageFallback()
                    : image.startsWith('http')
                    ? Image.network(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildImageFallback(),
                      )
                    : Image.asset(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildImageFallback();
                        },
                      ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: status == 'Draft'
                                  ? context.warningSurface
                                  : context.tintSurface,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                color: status == 'Draft'
                                    ? context.warningText
                                    : context.accentStrong,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: context.accent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              date,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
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
                            color: context.accent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),

                      const Spacer(),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.eventDetails,
                              arguments: event,
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'View Details →',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: context.tintSurface,
      width: double.infinity,
      height: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event, size: 34, color: context.accent),
          SizedBox(height: 6),
          Text(
            'Rx Events',
            style: TextStyle(
              color: context.accent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
