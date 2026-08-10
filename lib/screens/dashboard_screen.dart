// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await DatabaseHelper.instance.getDashboardData();
    if (mounted) {
      setState(() {
        _data = d;
        _loading = false;
      });
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12
        ? 'Good morning'
        : h < 17
            ? 'Good afternoon'
            : 'Good evening';
  }

  String get _fullDate {
    final n = DateTime.now();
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
      'December'
    ];
    return '${months[n.month - 1]} ${n.day}, ${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showQuickAdd(context),
        backgroundColor: AppColors.accent,
        elevation: 2,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.accent,
        child: CustomScrollView(
          slivers: [
            _buildHeader(),
            if (_loading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _buildStats(),
                      if ((_data!['overdue_tasks'] as List).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _buildOverdueAlert(),
                        ),
                      const SizedBox(height: 24),
                      _buildDailyAgenda(),
                      const SizedBox(height: 24),
                      _buildActiveProjects(),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildHeader() {
    return SliverAppBar(
      expandedHeight: 110,
      floating: true,
      pinned: false,
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(_greeting,
                    style: Theme.of(context)
                            .textTheme
                            .headlineLarge
                            ?.copyWith(color: AppColors.textPrimary) ??
                        const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(_data != null ? '${_data!["day"]}, $_fullDate' : _fullDate,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted, fontSize: 11) ??
                        const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            letterSpacing: 0.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStats() {
    final lectures = (_data!['lectures_today'] as List).length;
    final tasks = (_data!['tasks_today'] as List).length;
    final overdue = (_data!['overdue_tasks'] as List).length;
    final owed =
        (_data!['total_agreed'] as double) - (_data!['total_paid'] as double);

    final width = MediaQuery.of(context).size.width;
    // 4 columns for desktop/large tablets, 2 columns for mobile
    final crossAxisCount = width > 900 ? 4 : 2;
    // Adjust ratio to keep cards from being too tall on desktop or too squished on mobile
    final aspectRatio = width > 900 ? 1.3 : 1.5;

    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: aspectRatio,
      children: [
        StatCard(
            label: "Today's Lectures",
            value: '$lectures',
            color: AppColors.accent,
            icon: Icons.school_rounded),
        StatCard(
            label: 'Due Today',
            value: '$tasks',
            color: AppColors.amber,
            icon: Icons.assignment_rounded),
        StatCard(
            label: 'Overdue',
            value: '$overdue',
            color: AppColors.red,
            icon: Icons.warning_rounded),
        StatCard(
            label: 'Outstanding',
            value: 'GHS ${owed.toStringAsFixed(0)}',
            color: AppColors.blue,
            icon: Icons.account_balance_wallet_rounded),
      ],
    );
  }

  Widget _buildOverdueAlert() {
    final tasks = _data!['overdue_tasks'] as List<Task>;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.redLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.red, size: 18),
        const SizedBox(width: 10),
        Expanded(
            child: Text(
          '${tasks.length} overdue: ${tasks.take(2).map((t) => t.title).join(', ')}${tasks.length > 2 ? '…' : ''}',
          style: const TextStyle(
              color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w500),
        )),
      ]),
    );
  }

  Widget _buildDailyAgenda() {
    final lectures = _data!['lectures_today'] as List<LectureSlot>;
    final tasks = _data!['tasks_today'] as List<Task>;
    final isTablet = MediaQuery.of(context).size.width > 700;

    if (isTablet) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lectures
          Expanded(
            child: _DashSection(
              title: "Lectures",
              icon: Icons.school_rounded,
              color: AppColors.accent,
              child: lectures.isEmpty
                  ? _emptyChip('Free today')
                  : Column(
                      children: lectures.map((l) => _LectureChip(l)).toList()),
            ),
          ),
          const SizedBox(width: 10),
          // Tasks due
          Expanded(
            child: _DashSection(
              title: "Due Today",
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.amber,
              child: tasks.isEmpty
                  ? _emptyChip('All clear!')
                  : Column(
                      children: tasks
                          .map((t) => _TaskChip(t, onToggle: _load))
                          .toList()),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _DashSection(
          title: "Lectures",
          icon: Icons.school_rounded,
          color: AppColors.accent,
          child: lectures.isEmpty
              ? _emptyChip('Free today')
              : Column(children: lectures.map((l) => _LectureChip(l)).toList()),
        ),
        const SizedBox(height: 12),
        _DashSection(
          title: "Due Today",
          icon: Icons.check_circle_outline_rounded,
          color: AppColors.amber,
          child: tasks.isEmpty
              ? _emptyChip('All clear!')
              : Column(
                  children:
                      tasks.map((t) => _TaskChip(t, onToggle: _load)).toList()),
        ),
      ],
    );
  }

  Widget _emptyChip(String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      );

  Widget _buildActiveProjects() {
    final projects = _data!['active_projects'] as List<Map<String, dynamic>>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Active Projects'),
        if (projects.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border)),
            child: const Center(
                child: Text('No active projects',
                    style:
                        TextStyle(color: AppColors.textMuted, fontSize: 13))),
          )
        else
          ...projects.map((p) => _ProjectSummaryCard(p)),
      ],
    );
  }

  // ── Quick-add todo from dashboard ─────────────────────────────────────────

  void _showQuickAdd(BuildContext context) {
    final titleCtrl = TextEditingController();
    DateTime? dueDate;
    TimeOfDay? dueTime;
    String priority = 'medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(
              0, 0, 0, MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Quick Add Task',
                          style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700) ??
                              const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                      TextButton(
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          String? timeStr;
                          if (dueTime != null) {
                            timeStr =
                                '${dueTime!.hour.toString().padLeft(2, '0')}:${dueTime!.minute.toString().padLeft(2, '0')}';
                          }
                          final task = Task(
                            title: titleCtrl.text.trim(),
                            priority: priority,
                            dueDate: dueDate?.toIso8601String().split('T')[0],
                            dueTime: timeStr,
                            taskType: 'daily',
                            status: 'pending',
                          );
                          final id =
                              await DatabaseHelper.instance.insertTask(task);
                          // Schedule alarm if date+time set
                          if (dueDate != null) {
                            final withId = Task(
                              id: id,
                              title: task.title,
                              priority: task.priority,
                              dueDate: task.dueDate,
                              dueTime: task.dueTime,
                              taskType: task.taskType,
                              status: task.status,
                            );
                            await NotificationService.instance
                                .scheduleTaskAlarm(withId);
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                        },
                        child: const Text('Add',
                            style: TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    children: [
                      TextField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'What needs to be done?',
                          hintText: 'e.g. Review Chapter 3',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        // Date
                        Expanded(
                            child: GestureDetector(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) setSt(() => dueDate = d);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: dueDate != null
                                  ? AppColors.accentLight
                                  : AppColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: dueDate != null
                                      ? AppColors.accent
                                      : AppColors.border),
                            ),
                            child: Row(children: [
                              Icon(Icons.calendar_today_rounded,
                                  size: 14,
                                  color: dueDate != null
                                      ? AppColors.accent
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Text(
                                dueDate != null
                                    ? fmtDate(dueDate!.toIso8601String())
                                    : 'Due date',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: dueDate != null
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                    fontWeight: FontWeight.w500),
                              ),
                            ]),
                          ),
                        )),
                        const SizedBox(width: 8),
                        // Time
                        Expanded(
                            child: GestureDetector(
                          onTap: () async {
                            final t = await showTimePicker(
                                context: ctx, initialTime: TimeOfDay.now());
                            if (t != null) setSt(() => dueTime = t);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: dueTime != null
                                  ? AppColors.accentLight
                                  : AppColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: dueTime != null
                                      ? AppColors.accent
                                      : AppColors.border),
                            ),
                            child: Row(children: [
                              Icon(Icons.access_time_rounded,
                                  size: 14,
                                  color: dueTime != null
                                      ? AppColors.accent
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Text(
                                dueTime != null ? dueTime!.format(ctx) : 'Time',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: dueTime != null
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                    fontWeight: FontWeight.w500),
                              ),
                            ]),
                          ),
                        )),
                        const SizedBox(width: 8),
                        // Priority
                        GestureDetector(
                          onTap: () {
                            final opts = ['high', 'medium', 'low'];
                            setSt(() => priority =
                                opts[(opts.indexOf(priority) + 1) % 3]);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.priorityLight(priority),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.priorityColor(priority)
                                      .withValues(alpha: 0.4)),
                            ),
                            child: Text(priority[0].toUpperCase(),
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.priorityColor(priority))),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────

class _DashSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;
  const _DashSection(
      {required this.title,
      required this.icon,
      required this.color,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary) ??
                    const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
          ]),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _LectureChip extends StatelessWidget {
  final LectureSlot l;
  const _LectureChip(this.l);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Vertical Time Indicator
          SizedBox(
            width: 55,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  fmtTime(l.startTime).split(' ')[0],
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
                Text(
                  fmtTime(l.startTime).split(' ')[1],
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          // Middle: Divider
          Container(
            height: 32,
            width: 1.5,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Right: Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.courseCode,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(l.courseName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          // Far Right: Room badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              l.room,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskChip extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle;
  const _TaskChip(this.task, {required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.priorityLight(task.priority),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () async {
            await DatabaseHelper.instance
                .updateTaskStatus(task.id!, task.isDone ? 'pending' : 'done');
            onToggle();
          },
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: task.isDone ? AppColors.green : Colors.transparent,
              border: Border.all(
                  color: task.isDone ? AppColors.green : AppColors.borderDark,
                  width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: task.isDone
                ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
                : null,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
            child: Text(
          task.title,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              decoration: task.isDone ? TextDecoration.lineThrough : null,
              color: task.isDone ? AppColors.textMuted : AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        )),
        if (task.dueTime != null)
          Text(task.dueTime!,
              style: GoogleFonts.poppins(
                  fontSize: 9, color: AppColors.textSecondary)),
      ]),
    );
  }
}

class _ProjectSummaryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ProjectSummaryCard(this.data);

  @override
  Widget build(BuildContext context) {
    final days = daysUntil(data['deadline']);
    final urgency = days < 0
        ? AppColors.red
        : days <= 3
            ? AppColors.amber
            : AppColors.green;
    final progress = (data['progress'] as double).clamp(0.0, 1.0);
    final type = data['project_type'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(data['client_name'],
                    style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: AppColors.textMuted,
                        letterSpacing: 0.5)),
                const SizedBox(height: 1),
                Text(data['title'],
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                    overflow: TextOverflow.ellipsis),
              ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: urgency.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20)),
            child: Text(
              days < 0
                  ? 'Overdue'
                  : days == 0
                      ? 'Today'
                      : '${days}d',
              style: TextStyle(
                  color: urgency, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: AppColors.surfaceAlt,
              color: AppColors.accent),
        ),
        const SizedBox(height: 6),
        Row(children: [
          AppBadge(
              label: projectTypeLabel(type),
              color: AppColors.projectTypeColor(type),
              bgColor: AppColors.projectTypeLight(type)),
          const Spacer(),
          Text(
              '${(progress * 100).toInt()}% · ${data['done_tasks']}/${data['total_tasks']} tasks',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ]),
      ]),
    );
  }
}
