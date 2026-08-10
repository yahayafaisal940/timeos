// lib/screens/projects_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  List<Project> _projects = [];
  String _filter = 'all';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final p = await DatabaseHelper.instance.getProjects();
    if (mounted) {
      setState(() {
        _projects = p;
        _loading = false;
      });
    }
  }

  List<Project> get _filtered => _filter == 'all'
      ? _projects
      : _projects.where((p) => p.status == _filter).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _showProjectSheet(context)),
        ],
      ),
      body: Column(children: [
        _filterBar(),
        Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.accent,
                    child: _filtered.isEmpty
                        ? const Center(
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                Icon(Icons.folder_open_rounded,
                                    size: 44, color: AppColors.textMuted),
                                SizedBox(height: 10),
                                Text('No projects here',
                                    style:
                                        TextStyle(color: AppColors.textMuted)),
                              ]))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) => _ProjectCard(
                              project: _filtered[i],
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => ProjectDetailScreen(
                                          project: _filtered[i],
                                          onRefresh: _load))),
                            ),
                          ),
                  )),
      ]),
    );
  }

  Widget _filterBar() => Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
            children: ['all', 'active', 'done', 'paused'].map((f) {
          final active = _filter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: active ? AppColors.accent : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(f[0].toUpperCase() + f.substring(1),
                    style: TextStyle(
                        color: active ? Colors.white : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          );
        }).toList()),
      );

  void _showProjectSheet(BuildContext ctx, {Project? project}) =>
      showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ProjectFormSheet(project: project, onSaved: _load),
      );
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  const _ProjectCard({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final days = daysUntil(project.deadline);
    final urgency = days < 0
        ? AppColors.red
        : days <= 3
            ? AppColors.amber
            : AppColors.green;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
                  Text(project.clientName,
                      style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: AppColors.textMuted,
                          letterSpacing: 0.5)),
                  Text(project.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: urgency.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(
                  days < 0
                      ? 'Overdue'
                      : days == 0
                          ? 'Today'
                          : '${days}d',
                  style: TextStyle(
                      color: urgency,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            AppBadge(
                label: projectTypeLabel(project.projectType),
                color: AppColors.projectTypeColor(project.projectType),
                bgColor: AppColors.projectTypeLight(project.projectType)),
            const SizedBox(width: 8),
            AppBadge(
              label: project.status,
              color: project.status == 'active'
                  ? AppColors.green
                  : project.status == 'done'
                      ? AppColors.blue
                      : AppColors.amber,
              bgColor: project.status == 'active'
                  ? AppColors.greenLight
                  : project.status == 'done'
                      ? AppColors.blueLight
                      : AppColors.amberLight,
            ),
            const Spacer(),
            Text(fmtDate(project.deadline),
                style:
                    const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            const Icon(Icons.chevron_right_rounded,
                size: 16, color: AppColors.textMuted),
          ]),
        ]),
      ),
    );
  }
}

// ── PROJECT DETAIL ─────────────────────────────────────────────────────────

class ProjectDetailScreen extends StatefulWidget {
  final Project project;
  final VoidCallback onRefresh;
  const ProjectDetailScreen(
      {super.key, required this.project, required this.onRefresh});
  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  late Project _project;
  List<Milestone> _milestones = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final ms =
        await DatabaseHelper.instance.getMilestonesForProject(_project.id!);
    final all = await DatabaseHelper.instance.getProjects();
    final p =
        all.firstWhere((x) => x.id == _project.id, orElse: () => _project);
    if (mounted) {
      setState(() {
        _milestones = ms;
        _project = p;
        _loading = false;
      });
    }
  }

  int get _totalTasks => _milestones.fold(0, (s, m) => s + m.totalTasks);
  int get _doneTasks => _milestones.fold(0, (s, m) => s + m.doneTasks);
  double get _progress => _totalTasks > 0 ? _doneTasks / _totalTasks : 0;

  @override
  Widget build(BuildContext context) {
    final days = daysUntil(_project.deadline);
    final urgency = days < 0
        ? AppColors.red
        : days <= 3
            ? AppColors.amber
            : AppColors.green;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(_project.title, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton(
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit Project')),
              const PopupMenuItem(
                  value: 'delete',
                  child:
                      Text('Delete', style: TextStyle(color: AppColors.red))),
            ],
            onSelected: (v) async {
              if (v == 'edit') {
                await showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) =>
                      ProjectFormSheet(project: _project, onSaved: _load),
                );
              } else {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Project?'),
                    content:
                        const Text('Deletes all milestones and tasks too.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete',
                              style: TextStyle(color: AppColors.red))),
                    ],
                  ),
                );
                if (ok == true) {
                  await DatabaseHelper.instance.deleteProject(_project.id!);
                  widget.onRefresh();
                  if (!mounted) return;
                  Navigator.pop(context);
                }
              }
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  // Mini stats
                  Row(children: [
                    Expanded(
                        child: _mini(
                            'Deadline', fmtDate(_project.deadline), urgency)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _mini('Progress',
                            '${(_progress * 100).toInt()}%', AppColors.accent)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _mini(
                            'Balance',
                            fmtGHS(_project.balance),
                            _project.balance > 0
                                ? AppColors.amber
                                : AppColors.green)),
                  ]),
                  const SizedBox(height: 12),
                  // Progress bar
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border)),
                    child: Column(children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('$_doneTasks / $_totalTasks tasks done',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                            Text('${(_progress * 100).toInt()}%',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent)),
                          ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                              value: _progress,
                              minHeight: 7,
                              backgroundColor: AppColors.surfaceAlt,
                              color: AppColors.accent)),
                    ]),
                  ),
                  if (_project.notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border)),
                      child: Text(_project.notes,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.6)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: 'Milestones',
                    trailing: TextButton.icon(
                      onPressed: () => _showMilestoneForm(context),
                      icon: const Icon(Icons.add_rounded,
                          size: 16, color: AppColors.accent),
                      label: const Text('Add',
                          style:
                              TextStyle(color: AppColors.accent, fontSize: 13)),
                    ),
                  ),
                  if (_milestones.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border)),
                      child: const Center(
                          child: Text(
                        'No milestones yet.\nTap "Add" to create your first milestone.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            height: 1.6),
                      )),
                    )
                  else
                    ..._milestones.map((m) => _MilestoneTile(
                          milestone: m,
                          onStatusChange: (s) async {
                            await DatabaseHelper.instance
                                .updateMilestoneStatus(m.id!, s);
                            _load();
                          },
                          onEdit: () =>
                              _showMilestoneForm(context, milestone: m),
                          onDelete: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete Milestone?'),
                                content: const Text(
                                    'All tasks in this milestone will also be deleted.'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancel')),
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Delete',
                                          style:
                                              TextStyle(color: AppColors.red))),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await DatabaseHelper.instance
                                  .deleteMilestone(m.id!);
                              _load();
                            }
                          },
                          onAddTask: () => _showTaskForm(context, m.id!),
                          onToggleTask: (t) async {
                            await DatabaseHelper.instance.updateTaskStatus(
                                t.id!, t.isDone ? 'pending' : 'done');
                            _load();
                          },
                          onDeleteTask: (t) async {
                            await DatabaseHelper.instance.deleteTask(t.id!);
                            _load();
                          },
                        )),
                ],
              ),
            ),
    );
  }

  Widget _mini(String label, String value, Color color) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 9, color: AppColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 3),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 12, color: color),
              overflow: TextOverflow.ellipsis),
        ]),
      );

  void _showMilestoneForm(BuildContext ctx, {Milestone? milestone}) {
    final ctrl = TextEditingController(text: milestone?.title ?? '');
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding:
            EdgeInsets.fromLTRB(0, 0, 0, MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(milestone != null ? 'Edit Milestone' : 'New Milestone',
                        style: GoogleFonts.poppins(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    TextButton(
                      onPressed: () async {
                        if (ctrl.text.trim().isEmpty) return;
                        if (milestone != null) {
                          await DatabaseHelper.instance
                              .updateMilestone(Milestone(
                            id: milestone.id,
                            projectId: milestone.projectId,
                            title: ctrl.text.trim(),
                            orderNum: milestone.orderNum,
                            status: milestone.status,
                          ));
                        } else {
                          final nextOrder = _milestones.length + 1;
                          await DatabaseHelper.instance
                              .insertMilestone(Milestone(
                            projectId: _project.id!,
                            title: ctrl.text.trim(),
                            orderNum: nextOrder,
                          ));
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      },
                      child: const Text('Save',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                    labelText: 'Milestone Title',
                    hintText: 'e.g. Chapter 1 – Introduction'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _showTaskForm(BuildContext ctx, int milestoneId) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormSheet(
        projectId: _project.id,
        milestoneId: milestoneId,
        taskType: 'project',
        onSaved: _load,
      ),
    );
  }
}

// ── Milestone tile ─────────────────────────────────────────────────────────

class _MilestoneTile extends StatefulWidget {
  final Milestone milestone;
  final Function(String) onStatusChange;
  final VoidCallback onEdit, onDelete, onAddTask;
  final Function(Task) onToggleTask, onDeleteTask;
  const _MilestoneTile({
    required this.milestone,
    required this.onStatusChange,
    required this.onEdit,
    required this.onDelete,
    required this.onAddTask,
    required this.onToggleTask,
    required this.onDeleteTask,
  });
  @override
  State<_MilestoneTile> createState() => _MilestoneTileState();
}

class _MilestoneTileState extends State<_MilestoneTile> {
  bool _expanded = false;

  Color get _dot => widget.milestone.status == 'done'
      ? AppColors.green
      : widget.milestone.status == 'in_progress'
          ? AppColors.amber
          : AppColors.borderDark;

  @override
  Widget build(BuildContext context) {
    final m = widget.milestone;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border)),
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration:
                      BoxDecoration(color: _dot, shape: BoxShape.circle)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(m.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    Text(
                        '${m.doneTasks}/${m.totalTasks} tasks · ${(m.progress * 100).toInt()}%',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ])),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded,
                    size: 18, color: AppColors.textMuted),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'pending', child: Text('Mark Pending')),
                  const PopupMenuItem(
                      value: 'in_progress', child: Text('In Progress')),
                  const PopupMenuItem(value: 'done', child: Text('Mark Done')),
                  const PopupMenuItem(value: 'edit', child: Text('Edit Name')),
                  const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete',
                          style: TextStyle(color: AppColors.red))),
                ],
                onSelected: (v) {
                  if (v == 'edit')
                    widget.onEdit();
                  else if (v == 'delete')
                    widget.onDelete();
                  else
                    widget.onStatusChange(v);
                },
              ),
              Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: AppColors.textMuted,
                  size: 18),
            ]),
          ),
        ),
        if (m.totalTasks > 0)
          ClipRRect(
            child: LinearProgressIndicator(
                value: m.progress,
                minHeight: 3,
                backgroundColor: AppColors.surfaceAlt,
                color: AppColors.accent),
          ),
        if (_expanded) ...[
          const Divider(height: 1),
          ...m.tasks.map((t) => _MilestoneTaskRow(
                task: t,
                onToggle: () => widget.onToggleTask(t),
                onDelete: () => widget.onDeleteTask(t),
              )),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            child: GestureDetector(
              onTap: widget.onAddTask,
              child: Row(children: [
                const Icon(Icons.add_circle_outline_rounded,
                    size: 15, color: AppColors.accent),
                const SizedBox(width: 6),
                const Text('Add task',
                    style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

class _MilestoneTaskRow extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle, onDelete;
  const _MilestoneTaskRow(
      {required this.task, required this.onToggle, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(children: [
        GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: task.isDone ? AppColors.green : Colors.transparent,
              border: Border.all(
                  color: task.isDone ? AppColors.green : AppColors.borderDark,
                  width: 1.5),
              borderRadius: BorderRadius.circular(5),
            ),
            child: task.isDone
                ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(task.title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                decoration: task.isDone ? TextDecoration.lineThrough : null,
                color:
                    task.isDone ? AppColors.textMuted : AppColors.textPrimary,
              )),
          if (task.estimatedMinutes != null)
            Text(
                '⏱ ${fmtMins(task.estimatedMinutes)} · 🍅 ×${(task.estimatedMinutes! / 25).ceil()}',
                style: const TextStyle(fontSize: 10, color: AppColors.accent)),
        ])),
        AppBadge(
            label: task.priority,
            color: AppColors.priorityColor(task.priority),
            bgColor: AppColors.priorityLight(task.priority)),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: onDelete,
            child: const Icon(Icons.close_rounded,
                size: 15, color: AppColors.textMuted)),
      ]),
    );
  }
}

// ── Shared forms ───────────────────────────────────────────────────────────

class ProjectFormSheet extends StatefulWidget {
  final Project? project;
  final VoidCallback onSaved;
  const ProjectFormSheet({super.key, this.project, required this.onSaved});
  @override
  State<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<ProjectFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _client, _title, _amount, _notes;
  String _type = 'thesis', _status = 'active';
  DateTime _deadline = DateTime.now().add(const Duration(days: 30));

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _client = TextEditingController(text: p?.clientName ?? '');
    _title = TextEditingController(text: p?.title ?? '');
    _amount = TextEditingController(
        text: p != null ? p.agreedAmount.toStringAsFixed(2) : '');
    _notes = TextEditingController(text: p?.notes ?? '');
    _type = p?.projectType ?? 'thesis';
    _status = p?.status ?? 'active';
    if (p != null) _deadline = DateTime.tryParse(p.deadline) ?? _deadline;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final proj = Project(
      id: widget.project?.id,
      clientName: _client.text.trim(),
      title: _title.text.trim(),
      projectType: _type,
      deadline: _deadline.toIso8601String().split('T')[0],
      status: _status,
      agreedAmount: double.tryParse(_amount.text) ?? 0,
      amountPaid: widget.project?.amountPaid ?? 0,
      notes: _notes.text.trim(),
    );
    if (proj.id != null) {
      await DatabaseHelper.instance.updateProject(proj);
    } else {
      await DatabaseHelper.instance.insertProject(proj);
    }
    if (mounted) Navigator.pop(context);
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.project != null ? 'Edit Project' : 'New Project',
                      style: GoogleFonts.poppins(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  TextButton(
                      onPressed: _save,
                      child: const Text('Save',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700))),
                ]),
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
                  TextFormField(
                      controller: _client,
                      decoration:
                          const InputDecoration(labelText: 'Client Name'),
                      validator: (v) => v!.isEmpty ? 'Required' : null),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: _title,
                      decoration:
                          const InputDecoration(labelText: 'Project Title'),
                      validator: (v) => v!.isEmpty ? 'Required' : null),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration:
                        const InputDecoration(labelText: 'Project Type'),
                    items: const [
                      DropdownMenuItem(
                          value: 'thesis', child: Text('Thesis Only')),
                      DropdownMenuItem(
                          value: 'system', child: Text('System Development')),
                      DropdownMenuItem(
                          value: 'both', child: Text('Thesis + System')),
                      DropdownMenuItem(
                          value: 'graphics', child: Text('Graphics Design')),
                    ],
                    onChanged: (v) => setState(() {
                      if (v != null) _type = v;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'paused', child: Text('Paused')),
                      DropdownMenuItem(value: 'done', child: Text('Completed')),
                      DropdownMenuItem(
                          value: 'cancelled', child: Text('Cancelled')),
                    ],
                    onChanged: (v) => setState(() {
                      if (v != null) _status = v;
                    }),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _deadline,
                        firstDate:
                            DateTime.now().subtract(const Duration(days: 365)),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365 * 2)),
                      );
                      if (d != null) setState(() => _deadline = d);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Deadline'),
                      child: Text(fmtDate(_deadline.toIso8601String())),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: _amount,
                      decoration: const InputDecoration(
                          labelText: 'Agreed Amount (GHS)', prefixText: 'GHS '),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true)),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: _notes,
                      decoration:
                          const InputDecoration(labelText: 'Notes (optional)'),
                      maxLines: 3),
                ])),
          )),
        ]),
      ),
    );
  }
}

class TaskFormSheet extends StatefulWidget {
  final int? projectId, milestoneId;
  final String taskType;
  final VoidCallback onSaved;
  const TaskFormSheet(
      {super.key,
      this.projectId,
      this.milestoneId,
      required this.taskType,
      required this.onSaved});
  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  final _title = TextEditingController();
  String _priority = 'medium';
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  int? _estimate;

  static const _estimates = [null, 15, 25, 30, 45, 50, 60, 90, 120, 180];
  static const _estLabels = [
    'No estimate',
    '15 min',
    '25 min (1 🍅)',
    '30 min',
    '45 min',
    '50 min (2 🍅)',
    '1 hour',
    '1.5 hours',
    '2 hours',
    '3 hours'
  ];

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    String? timeStr;
    if (_dueTime != null) {
      timeStr =
          '${_dueTime!.hour.toString().padLeft(2, '0')}:${_dueTime!.minute.toString().padLeft(2, '0')}';
    }
    final task = Task(
      projectId: widget.projectId,
      milestoneId: widget.milestoneId,
      title: _title.text.trim(),
      priority: _priority,
      dueDate: _dueDate?.toIso8601String().split('T')[0],
      dueTime: timeStr,
      status: 'pending',
      taskType: widget.taskType,
      estimatedMinutes: _estimate,
    );
    final id = await DatabaseHelper.instance.insertTask(task);
    if (_dueDate != null) {
      await NotificationService.instance.scheduleTaskAlarm(Task(
        id: id,
        title: task.title,
        priority: task.priority,
        dueDate: task.dueDate,
        dueTime: task.dueTime,
        taskType: task.taskType,
        status: task.status,
        estimatedMinutes: task.estimatedMinutes,
        projectId: task.projectId,
        milestoneId: task.milestoneId,
      ));
    }
    if (mounted) Navigator.pop(context);
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          0, 0, 0, MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('New Task',
                      style: GoogleFonts.poppins(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  TextButton(
                      onPressed: _save,
                      child: const Text('Save',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700))),
                ]),
          ),
          const Divider(),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(children: [
              TextField(
                  controller: _title,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Task Title')),
              const SizedBox(height: 12),
              // Priority row
              Row(
                  children: ['high', 'medium', 'low'].map((p) {
                final sel = _priority == p;
                return Expanded(
                    child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel
                            ? AppColors.priorityLight(p)
                            : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: sel
                                ? AppColors.priorityColor(p)
                                : AppColors.border),
                      ),
                      child: Text(p[0].toUpperCase() + p.substring(1),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel
                                  ? AppColors.priorityColor(p)
                                  : AppColors.textMuted)),
                    ),
                  ),
                ));
              }).toList()),
              const SizedBox(height: 12),
              // Date + Time
              Row(children: [
                Expanded(
                    child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365)));
                    if (d != null) setState(() => _dueDate = d);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Due Date'),
                    child: Text(
                        _dueDate != null
                            ? fmtDate(_dueDate!.toIso8601String())
                            : 'Pick date',
                        style: TextStyle(
                            fontSize: 13,
                            color: _dueDate != null
                                ? AppColors.textPrimary
                                : AppColors.textMuted)),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(
                    child: GestureDetector(
                  onTap: () async {
                    final t = await showTimePicker(
                        context: context, initialTime: TimeOfDay.now());
                    if (t != null) setState(() => _dueTime = t);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Due Time'),
                    child: Text(
                        _dueTime != null
                            ? _dueTime!.format(context)
                            : 'Pick time',
                        style: TextStyle(
                            fontSize: 13,
                            color: _dueTime != null
                                ? AppColors.textPrimary
                                : AppColors.textMuted)),
                  ),
                )),
              ]),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _estimate,
                decoration: const InputDecoration(labelText: 'Time Estimate'),
                items: List.generate(
                    _estimates.length,
                    (i) => DropdownMenuItem(
                        value: _estimates[i], child: Text(_estLabels[i]))),
                onChanged: (v) => setState(() => _estimate = v),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
