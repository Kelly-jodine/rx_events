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

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();

  final _eventNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _capacityController = TextEditingController();
  final _timezoneController = TextEditingController(text: 'Asia/Kolkata');

  DateTime? selectedDate;

  TimeOfDay? startTime;

  TimeOfDay? endTime;
  XFile? _selectedImage;
  bool _published = false;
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

  Future<void> _selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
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
      initialTime: TimeOfDay.now(),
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
      initialTime: TimeOfDay.now(),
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

  String _formatTime(TimeOfDay? time) {
    if (time == null) {
      return 'Select time';
    }

    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final minute = time.minute.toString().padLeft(2, '0');

    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  Future<void> _createEvent() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an event date')),
      );
      return;
    }

    if (startTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a start time')),
      );
      return;
    }

    if (endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an end time')),
      );
      return;
    }

    DateTime startsAt;
    DateTime endsAt;
    try {
      tz.getLocation(_timezoneController.text.trim());
      startsAt = EventTime.toUtc(
        date: selectedDate!,
        time: startTime!,
        timezone: _timezoneController.text,
      );
      final endDate = endTime!.hour * 60 + endTime!.minute <=
              startTime!.hour * 60 + startTime!.minute
          ? selectedDate!.add(const Duration(days: 1))
          : selectedDate!;
      endsAt = EventTime.toUtc(
        date: endDate,
        time: endTime!,
        timezone: _timezoneController.text,
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid IANA time zone and local time.')),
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
      var event = await repository.create(
        title: _eventNameController.text,
        description: _descriptionController.text,
        startsAt: startsAt,
        endsAt: endsAt,
        timezone: _timezoneController.text.trim(),
        location: _locationController.text,
        capacity: int.tryParse(_capacityController.text.trim()),
        status: _published ? EventStatus.published : EventStatus.draft,
      );
      if (_selectedImage != null) {
        try {
          final path = await repository.uploadImage(event.id, _selectedImage!);
          event = await repository.update(
            id: event.id,
            title: event.title,
            description: event.description,
            startsAt: event.startsAt,
            endsAt: event.endsAt,
            timezone: event.timezone,
            location: event.location,
            capacity: event.capacity,
            status: event.status,
            imagePath: path,
          );
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Event saved, but its image could not be uploaded: ${userFacingError(error)}'),
            ));
            Navigator.pop(context, event.toJson());
          }
          return;
        }
      }
      if (!mounted) return;
      Navigator.pop(context, event.toJson());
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

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );
      if (image != null && mounted) setState(() => _selectedImage = image);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.tintSurface,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Create Event'),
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
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Let’s Create Something Amazing',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Fill in the details to create '
                            'your event.',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textFaint,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: context.tintSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.event_available,
                        color: context.accent,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Container(
                width: double.infinity,
                height: 170,
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: InkWell(
                  onTap: _pickImage,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    margin: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.tintSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primary, width: 1.2),
                    ),
                    child: _selectedImage == null
                        ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 42,
                          color: context.accent,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Add Event Image',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Tap to upload an image',
                          style: TextStyle(color: Colors.blueGrey),
                        ),
                      ],
                    )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(_selectedImage!.path),
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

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
                    style: TextStyle(
                      fontSize: 15,
                      color: selectedDate == null
                          ? Colors.grey
                          : context.textPrimary,
                    ),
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
                                color: startTime == null
                                    ? Colors.grey
                                    : context.textPrimary,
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
                                color: endTime == null
                                    ? Colors.grey
                                    : context.textPrimary,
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

              const SizedBox(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Publish event'),
                subtitle: const Text('Published events are visible to your team.'),
                value: _published,
                onChanged: (value) => setState(() => _published = value),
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
                      onPressed: _saving ? null : _createEvent,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create Event'),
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
