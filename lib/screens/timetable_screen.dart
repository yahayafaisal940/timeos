// lib/screens/timetable_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<LectureSlot> _lectures = [];
  bool _loading = true;
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  @override
  void initState() {
    super.initState();
    final todayIdx = DateTime.now().weekday - 1;
    _tabCtrl = TabController(
        length: 5, vsync: this, initialIndex: todayIdx.clamp(0, 4));
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final l = await DatabaseHelper.instance.getLectures();
    if (mounted) {
      setState(() {
        _lectures = l;
        _loading = false;
      });
    }
  }

  Future<void> _setReminder(LectureSlot slot) async {
    final options = [5, 10, 15, 20, 30, 45, 60];
    int? chosen = slot.reminderMinutes;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reminder for ${slot.courseCode}',
            style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700) ??
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // None option
            RadioListTile<int?>(
              value: null,
              groupValue: chosen,
              title: const Text('No reminder'),
              activeColor: AppColors.accent,
              onChanged: (v) {
                chosen = v;
                Navigator.pop(ctx);
              },
            ),
            ...options.map((m) => RadioListTile<int?>(
                  value: m,
                  groupValue: chosen,
                  title: Text('$m min before'),
                  activeColor: AppColors.accent,
                  onChanged: (v) {
                    chosen = v;
                    Navigator.pop(ctx);
                  },
                )),
          ],
        ),
      ),
    );

    // Save & reschedule
    final updated = LectureSlot(
      id: slot.id,
      courseCode: slot.courseCode,
      courseName: slot.courseName,
      day: slot.day,
      startTime: slot.startTime,
      endTime: slot.endTime,
      room: slot.room,
      lecturer: slot.lecturer,
      reminderMinutes: chosen,
    );
    await DatabaseHelper.instance.updateLecture(updated);
    await NotificationService.instance.cancelLectureReminder(slot.id!);
    if (chosen != null) {
      await NotificationService.instance
          .scheduleLectureReminder(updated, chosen!);
    }
    _load();
  }

  Future<void> _setAllReminders() async {
    final options = [5, 10, 15, 20, 30, 45, 60];
    int? chosen;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remind before ALL lectures',
            style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700) ??
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map((m) => ListTile(
                    title: Text('$m minutes before'),
                    onTap: () {
                      chosen = m;
                      Navigator.pop(ctx);
                    },
                  ))
              .toList(),
        ),
      ),
    );

    if (chosen == null) return;
    for (final l in _lectures) {
      final updated = LectureSlot(
        id: l.id,
        courseCode: l.courseCode,
        courseName: l.courseName,
        day: l.day,
        startTime: l.startTime,
        endTime: l.endTime,
        room: l.room,
        lecturer: l.lecturer,
        reminderMinutes: chosen,
      );
      await DatabaseHelper.instance.updateLecture(updated);
      await NotificationService.instance.cancelLectureReminder(l.id!);
      await NotificationService.instance
          .scheduleLectureReminder(updated, chosen!);
    }
    _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Reminders set: $chosen min before all lectures'),
        backgroundColor: AppColors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Timetable'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_rounded),
            tooltip: 'Set reminder for all lectures',
            onPressed: _setAllReminders,
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showForm(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.accent,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600) ??
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: _days.map((d) {
            final isToday =
                d == _days[(DateTime.now().weekday - 1).clamp(0, 4)];
            return Tab(
                text: isToday ? '★ ${d.substring(0, 3)}' : d.substring(0, 3));
          }).toList(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabCtrl,
              children: _days.map((day) {
                final dayLecs = _lectures.where((l) => l.day == day).toList();
                if (dayLecs.isEmpty) {
                  return Center(
                      child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.coffee_rounded,
                          size: 44, color: AppColors.textMuted),
                      const SizedBox(height: 10),
                      Text('No lectures on $day',
                          style: const TextStyle(color: AppColors.textMuted)),
                    ],
                  ));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: dayLecs.length,
                  itemBuilder: (_, i) => _LectureCard(
                    lecture: dayLecs[i],
                    onEdit: () => _showForm(context, lecture: dayLecs[i]),
                    onDelete: () => _delete(dayLecs[i]),
                    onReminder: () => _setReminder(dayLecs[i]),
                  ),
                );
              }).toList(),
            ),
    );
  }

  Future<void> _delete(LectureSlot l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Lecture?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  const Text('Delete', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    if (ok == true) {
      await NotificationService.instance.cancelLectureReminder(l.id!);
      await DatabaseHelper.instance.deleteLecture(l.id!);
      _load();
    }
  }

  void _showForm(BuildContext ctx, {LectureSlot? lecture}) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LectureFormSheet(lecture: lecture, onSaved: _load),
    );
  }
}

class _LectureCard extends StatelessWidget {
  final LectureSlot lecture;
  final VoidCallback onEdit, onDelete, onReminder;
  const _LectureCard(
      {required this.lecture,
      required this.onEdit,
      required this.onDelete,
      required this.onReminder});

  @override
  Widget build(BuildContext context) {
    final hasReminder = lecture.reminderMinutes != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(children: [
          Container(
            width: 4,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14)),
            ),
          ),
          Expanded(
              child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(fmtTime(lecture.startTime),
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w500)),
                Container(
                    height: 1,
                    width: 26,
                    color: AppColors.border,
                    margin: const EdgeInsets.symmetric(vertical: 3)),
                Text(fmtTime(lecture.endTime),
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: AppColors.textMuted)),
              ]),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(lecture.courseCode,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w500) ??
                            const TextStyle(
                                fontSize: 11,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w500)),
                    const SizedBox(height: 1),
                    Text(lecture.courseName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.location_on_rounded,
                          size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Flexible(
                          child: Text(lecture.room,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      const Icon(Icons.person_rounded,
                          size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Flexible(
                          child: Text(lecture.lecturer,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                              overflow: TextOverflow.ellipsis)),
                    ]),
                    if (hasReminder) ...[
                      const SizedBox(height: 5),
                      Row(children: [
                        const Icon(Icons.notifications_active_rounded,
                            size: 11, color: AppColors.green),
                        const SizedBox(width: 3),
                        Text('${lecture.reminderMinutes}min reminder',
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.green,
                                fontWeight: FontWeight.w500)),
                      ]),
                    ],
                  ])),
              PopupMenuButton(
                icon: const Icon(Icons.more_vert_rounded,
                    size: 18, color: AppColors.textMuted),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'reminder',
                      child: Row(children: [
                        Icon(Icons.notifications_rounded, size: 16),
                        SizedBox(width: 8),
                        Text('Set Reminder'),
                      ])),
                  const PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit_rounded, size: 16),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ])),
                  const PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_rounded,
                            size: 16, color: AppColors.red),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: AppColors.red)),
                      ])),
                ],
                onSelected: (v) {
                  if (v == 'edit') {
                    onEdit();
                  } else if (v == 'delete') {
                    onDelete();
                  } else if (v == 'reminder') {
                    onReminder();
                  }
                },
              ),
            ]),
          )),
        ]),
      ),
    );
  }
}

class _LectureFormSheet extends StatefulWidget {
  final LectureSlot? lecture;
  final VoidCallback onSaved;
  const _LectureFormSheet({this.lecture, required this.onSaved});
  @override
  State<_LectureFormSheet> createState() => _LectureFormSheetState();
}

class _LectureFormSheetState extends State<_LectureFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _code, _name, _room, _lecturer;
  String _day = 'Monday';
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 10, minute: 0);
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  @override
  void initState() {
    super.initState();
    final l = widget.lecture;
    _code = TextEditingController(text: l?.courseCode ?? '');
    _name = TextEditingController(text: l?.courseName ?? '');
    _room = TextEditingController(text: l?.room ?? '');
    _lecturer = TextEditingController(text: l?.lecturer ?? '');
    _day = l?.day ?? 'Monday';
    if (l != null) {
      _start = _parse(l.startTime);
      _end = _parse(l.endTime);
    }
  }

  TimeOfDay _parse(String t) {
    final p = t.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final slot = LectureSlot(
      id: widget.lecture?.id,
      courseCode: _code.text.trim(),
      courseName: _name.text.trim(),
      day: _day,
      startTime: _fmt(_start),
      endTime: _fmt(_end),
      room: _room.text.trim(),
      lecturer: _lecturer.text.trim(),
      reminderMinutes: widget.lecture?.reminderMinutes,
    );
    if (slot.id != null) {
      await DatabaseHelper.instance.updateLecture(slot);
    } else {
      await DatabaseHelper.instance.insertLecture(slot);
    }
    if (mounted) Navigator.pop(context);
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.lecture != null ? 'Edit Lecture' : 'Add Lecture',
                    style: GoogleFonts.poppins(
                        fontSize: 17, fontWeight: FontWeight.w700)),
                TextButton(
                    onPressed: _save,
                    child: const Text('Save',
                        style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700))),
              ],
            ),
          ),
          const Divider(),
          Expanded(
              child: SingleChildScrollView(
            controller: ctrl,
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
            child: Form(
              key: _formKey,
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: _code,
                          decoration:
                              const InputDecoration(labelText: 'Course Code'),
                          validator: (v) => v!.isEmpty ? 'Required' : null)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: DropdownButtonFormField<String>(
                    value: _day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: _days
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setState(() => _day = v!),
                  )),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Course Name'),
                    validator: (v) => v!.isEmpty ? 'Required' : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: GestureDetector(
                    onTap: () async {
                      final t = await showTimePicker(
                          context: context, initialTime: _start);
                      if (t != null) setState(() => _start = t);
                    },
                    child: InputDecorator(
                      decoration:
                          const InputDecoration(labelText: 'Start Time'),
                      child: Text(_start.format(context)),
                    ),
                  )),
                  const SizedBox(width: 12),
                  Expanded(
                      child: GestureDetector(
                    onTap: () async {
                      final t = await showTimePicker(
                          context: context, initialTime: _end);
                      if (t != null) setState(() => _end = t);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'End Time'),
                      child: Text(_end.format(context)),
                    ),
                  )),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _room,
                    decoration: const InputDecoration(labelText: 'Room'),
                    validator: (v) => v!.isEmpty ? 'Required' : null),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _lecturer,
                    decoration: const InputDecoration(labelText: 'Lecturer')),
              ]),
            ),
          )),
        ]),
      ),
    );
  }
}
