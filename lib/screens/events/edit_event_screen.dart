import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/event.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';
import '../../services/event_time.dart';

class EditEventScreen extends StatefulWidget {
  const EditEventScreen({super.key});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> {
  final _formKey = GlobalKey<FormState>();

  final _eventNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _capacityController = TextEditingController();
  final _timezoneController = TextEditingController(text: 'Asia/Kolkata');

  DateTime? selectedDate;

  TimeOfDay startTime = const TimeOfDay(hour: 10, minute: 0);

  TimeOfDay endTime = const TimeOfDay(hour: 17, minute: 0);

  EventStatus eventStatus = EventStatus.draft;
  String? _eventId;
  String? _imagePath;
  String? _imageUrl;
  XFile? _newImage;
  bool _routeLoaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _eventNameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _capacityController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeLoaded) return;
    _routeLoaded = true;
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Map) return;
    final values = Map<Object?, Object?>.from(arguments);
    String text(String key) => values[key]?.toString() ?? '';
    _eventId = text('id').isEmpty ? null : text('id');
    _eventNameController.text = text('title');
    _locationController.text = text('location');
    _descriptionController.text = text('description');
    if (text('timezone').isNotEmpty) _timezoneController.text = text('timezone');
    _capacityController.text = text('capacity');
    _imagePath = text('image_path').isEmpty ? null : text('image_path');
    _imageUrl = text('image').isEmpty ? null : text('image');
    final startsAt = DateTime.tryParse(text('starts_at'));
    final endsAt = DateTime.tryParse(text('ends_at'));
    if (startsAt != null && endsAt != null) {
      try {
        final localStart = EventTime.inZone(startsAt, _timezoneController.text);
        final localEnd = EventTime.inZone(endsAt, _timezoneController.text);
        selectedDate = DateTime(localStart.year, localStart.month, localStart.day);
        startTime = TimeOfDay(hour: localStart.hour, minute: localStart.minute);
        endTime = TimeOfDay(hour: localEnd.hour, minute: localEnd.minute);
      } catch (_) {
        selectedDate = startsAt.toLocal();
        startTime = TimeOfDay.fromDateTime(startsAt.toLocal());
        endTime = TimeOfDay.fromDateTime(endsAt.toLocal());
      }
    }
    if (text('status').isNotEmpty) {
      eventStatus = EventStatus.fromDatabaseValue(text('status'));
    }
  }

  Future<void> _selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  Future<void> _selectStartTime() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: startTime,
    );

    if (pickedTime != null) {
      setState(() {
        startTime = pickedTime;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: endTime,
    );

    if (pickedTime != null) {
      setState(() {
        endTime = pickedTime;
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Select date';
    }

    return '${date.day.toString().padLeft(2, '0')} '
        '${_monthName(date.month)} '
        '${date.year}';
  }

  String _monthName(int month) {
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

    return months[month - 1];
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final minute = time.minute.toString().padLeft(2, '0');

    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  Widget _buildEventImage() {
    if (_newImage != null) {
      return Image.file(File(_newImage!.path), fit: BoxFit.cover);
    }
    final image = _imageUrl ?? _imagePath ?? '';

    if (image.startsWith('assets/')) {
      return Image.asset(
        image,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    }

    if (image.startsWith('http')) {
      return Image.network(
        image,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    }

    if (image.isNotEmpty) {
      return _buildImagePlaceholder();
    }

    return _buildImagePlaceholder();
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: context.tintSurface,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event, size: 44, color: context.accent),
          SizedBox(height: 8),
          Text(
            'Rx Events',
            style: TextStyle(
              color: context.accent,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );
      if (image != null && mounted) setState(() => _newImage = image);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    }
  }

  void _removeImage() {
    setState(() {
      _newImage = null;
      _imagePath = null;
      _imageUrl = null;
    });
  }

  Future<void> _saveChanges() async {
    if (_saving || _eventId == null || !_formKey.currentState!.validate()) return;
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select the event date.')),
      );
      return;
    }
    late DateTime startsAt;
    late DateTime endsAt;
    try {
      tz.getLocation(_timezoneController.text.trim());
      startsAt = EventTime.toUtc(
        date: selectedDate!,
        time: startTime,
        timezone: _timezoneController.text,
      );
      final endDate = endTime.hour * 60 + endTime.minute <=
              startTime.hour * 60 + startTime.minute
          ? selectedDate!.add(const Duration(days: 1))
          : selectedDate!;
      endsAt = EventTime.toUtc(
        date: endDate,
        time: endTime,
        timezone: _timezoneController.text,
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check the date, time and IANA time zone.')),
      );
      return;
    }
    if (!endsAt.isAfter(startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be later than start time.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final repository = EventRepository();
      var imagePath = _imagePath;
      if (_newImage != null) imagePath = await repository.uploadImage(_eventId!, _newImage!);
      final updated = await repository.update(
        id: _eventId!,
        title: _eventNameController.text,
        description: _descriptionController.text,
        startsAt: startsAt,
        endsAt: endsAt,
        timezone: _timezoneController.text.trim(),
        location: _locationController.text,
        capacity: int.tryParse(_capacityController.text.trim()),
        status: eventStatus,
        imagePath: imagePath,
      );
      if (mounted) Navigator.pop(context, updated.toJson());
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userFacingError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.tintSurface,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Edit Event'),
        actions: [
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
        padding: const EdgeInsets.all(16),

        child: Form(
          key: _formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 190,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: context.tintSurface,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(child: _buildEventImage()),

                    Positioned(
                      top: 12,
                      right: 12,
                      child: ElevatedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Change Image'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),

                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.card,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          onPressed: _removeImage,
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          tooltip: 'Remove image',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              _buildLabel('Event Name', required: true),

              const SizedBox(height: 8),

              TextFormField(
                controller: _eventNameController,
                decoration: _inputDecoration(
                  hintText: 'Enter event name',
                  icon: Icons.event_outlined,
                ),
                validator: (text) {
                  if (text == null || text.trim().isEmpty) {
                    return 'Please enter event name';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              _buildLabel('Date', required: true),

              const SizedBox(height: 8),

              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: _inputDecoration(
                    hintText: 'Select date',
                    icon: Icons.calendar_month_outlined,
                  ),
                  child: Text(
                    _formatDate(selectedDate),
                    style: TextStyle(fontSize: 15, color: context.textPrimary),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Start Time', required: true),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _selectStartTime,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: _inputDecoration(
                              hintText: 'Start time',
                              icon: Icons.access_time,
                            ),
                            child: Text(
                              _formatTime(startTime),
                              style: TextStyle(
                                fontSize: 14,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('End Time', required: true),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _selectEndTime,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: _inputDecoration(
                              hintText: 'End time',
                              icon: Icons.access_time,
                            ),
                            child: Text(
                              _formatTime(endTime),
                              style: TextStyle(
                                fontSize: 14,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _buildLabel('Time zone', required: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _timezoneController,
                decoration: _inputDecoration(
                  hintText: 'IANA name, e.g. Asia/Kolkata',
                  icon: Icons.public,
                ),
                validator: (value) {
                  try {
                    tz.getLocation(value?.trim() ?? '');
                    return null;
                  } catch (_) {
                    return 'Enter a valid IANA time zone.';
                  }
                },
              ),

              const SizedBox(height: 20),

              _buildLabel('Location'),

              const SizedBox(height: 8),

              TextFormField(
                controller: _locationController,
                decoration: _inputDecoration(
                  hintText: 'Enter event location',
                  icon: Icons.location_on_outlined,
                ),
                validator: (_) => null,
              ),

              const SizedBox(height: 20),

              _buildLabel('Description'),

              const SizedBox(height: 8),

              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: 500,
                decoration: _inputDecoration(
                  hintText: 'Tell people about your event...',
                  icon: Icons.description_outlined,
                ),
                validator: (_) => null,
              ),

              const SizedBox(height: 12),

              _buildLabel('Capacity (optional)'),

              const SizedBox(height: 8),

              TextFormField(
                controller: _capacityController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  hintText: 'Enter number of attendees',
                  icon: Icons.people_outline,
                ),
                validator: (text) {
                  if (text == null || text.trim().isEmpty) return null;

                  final capacity = int.tryParse(text);

                  if (capacity == null || capacity <= 0) {
                    return 'Please enter a valid capacity';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.tintSurface),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: context.tintSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.event_available, color: context.accent),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Event Status',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Make this event visible to attendees.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    DropdownButton<EventStatus>(
                      value: eventStatus,
                      items: EventStatus.values
                          .map(
                            (status) => DropdownMenuItem(
                              value: status,
                              child: Text(status.databaseValue),
                            ),
                          )
                          .toList(),
                      onChanged: (status) {
                        if (status != null) setState(() => eventStatus = status);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.accent,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving || _eventId == null ? null : _saveChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, {bool required = false}) {
    return RichText(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: context.textPrimary,
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(icon, color: context.accent),
      filled: true,
      fillColor: context.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: context.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    );
  }
}
