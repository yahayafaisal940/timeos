// lib/screens/tasks_screen.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import '../services/dnd_service.dart';
import '../theme.dart';
import 'projects_screen.dart' show TaskFormSheet;

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final t = await DatabaseHelper.instance.getDailyTasks();
    if (mounted) {
      setState(() {
        _tasks = t;
        _loading = false;
      });
    }
  }

  List<Task> _byPriority(String p) =>
      _tasks.where((t) => t.priority == p && !t.isDone).toList();
  List<Task> get _done => _tasks.where((t) => t.isDone).toList();

  int get _pendingCount => _tasks.where((t) => !t.isDone).length;
  int get _overdueCount => _tasks.where((t) => t.isOverdue).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daily Tasks'),
          Text(
              '$_pendingCount pending${_overdueCount > 0 ? ' · $_overdueCount overdue' : ''}',
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w400)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => TaskFormSheet(taskType: 'daily', onSaved: _load),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.accent,
              child: _tasks.isEmpty
                  ? const Center(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 52, color: AppColors.textMuted),
                          SizedBox(height: 12),
                          Text('No tasks yet',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 15)),
                          SizedBox(height: 4),
                          Text('Tap + to add one',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 13)),
                        ]))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      children: [
                        if (_overdueCount > 0) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                                color: AppColors.redLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color:
                                        AppColors.red.withValues(alpha: 0.2))),
                            child: Row(children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: AppColors.red, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                  '$_overdueCount task${_overdueCount > 1 ? 's' : ''} overdue',
                                  style: const TextStyle(
                                      color: AppColors.red,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                            ]),
                          ),
                        ],
                        if (_byPriority('high').isNotEmpty) ...[
                          _PriorityHeader(
                              label: 'High Priority', color: AppColors.red),
                          ..._byPriority('high').map((t) => TaskTile(
                              task: t,
                              onToggle: _load,
                              onDelete: () => _delete(t),
                              onPomo: () => _launchPomo(t))),
                          const SizedBox(height: 4),
                        ],
                        if (_byPriority('medium').isNotEmpty) ...[
                          _PriorityHeader(
                              label: 'Medium Priority', color: AppColors.amber),
                          ..._byPriority('medium').map((t) => TaskTile(
                              task: t,
                              onToggle: _load,
                              onDelete: () => _delete(t),
                              onPomo: () => _launchPomo(t))),
                          const SizedBox(height: 4),
                        ],
                        if (_byPriority('low').isNotEmpty) ...[
                          _PriorityHeader(
                              label: 'Low Priority', color: AppColors.green),
                          ..._byPriority('low').map((t) => TaskTile(
                              task: t,
                              onToggle: _load,
                              onDelete: () => _delete(t),
                              onPomo: () => _launchPomo(t))),
                          const SizedBox(height: 4),
                        ],
                        if (_done.isNotEmpty) ...[
                          _PriorityHeader(
                              label: 'Completed', color: AppColors.textMuted),
                          ..._done.map((t) => TaskTile(
                              task: t,
                              onToggle: _load,
                              onDelete: () => _delete(t),
                              onPomo: null)),
                        ],
                      ],
                    ),
            ),
    );
  }

  Future<void> _delete(Task t) async {
    await NotificationService.instance.cancelTaskAlarm(t.id!);
    await DatabaseHelper.instance.deleteTask(t.id!);
    _load();
  }

  void _launchPomo(Task t) {
    Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PomodoroScreen(task: t, onComplete: _load),
        ));
  }
}

// ── Priority header ────────────────────────────────────────────────────────

class _PriorityHeader extends StatelessWidget {
  final String label;
  final Color color;
  const _PriorityHeader({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label,
              style:
                  GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
}

// ── Task tile ──────────────────────────────────────────────────────────────

class TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle, onDelete;
  final VoidCallback? onPomo;
  const TaskTile(
      {super.key,
      required this.task,
      required this.onToggle,
      required this.onDelete,
      required this.onPomo});

  @override
  Widget build(BuildContext context) {
    final done = task.isDone;
    final overdue = task.isOverdue;

    return Dismissible(
      key: Key('task_${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
            color: AppColors.redLight, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: overdue
                  ? AppColors.red.withValues(alpha: 0.35)
                  : AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () async {
                await DatabaseHelper.instance
                    .updateTaskStatus(task.id!, done ? 'pending' : 'done');
                if (done == false)
                  await NotificationService.instance.cancelTaskAlarm(task.id!);
                onToggle();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(top: 1),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: done ? AppColors.green : Colors.transparent,
                  border: Border.all(
                      color: done ? AppColors.green : AppColors.borderDark,
                      width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 14, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(task.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: done ? TextDecoration.lineThrough : null,
                        color:
                            done ? AppColors.textMuted : AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Wrap(spacing: 8, runSpacing: 3, children: [
                    if (task.dueDate != null)
                      _MetaTag(
                        icon: Icons.calendar_today_rounded,
                        label: fmtDate(task.dueDate),
                        color:
                            overdue ? AppColors.red : AppColors.textSecondary,
                      ),
                    if (task.dueTime != null)
                      _MetaTag(
                          icon: Icons.access_time_rounded,
                          label: _fmt12(task.dueTime!),
                          color: overdue ? AppColors.red : AppColors.accent),
                    if (task.estimatedMinutes != null) ...[
                      _MetaTag(
                          icon: Icons.timer_outlined,
                          label: fmtMins(task.estimatedMinutes),
                          color: AppColors.accent),
                      _MetaTag(
                          icon: Icons.circle,
                          label: '×${(task.estimatedMinutes! / 25).ceil()} 🍅',
                          color: AppColors.textMuted),
                    ],
                  ]),
                ])),
            const SizedBox(width: 8),
            Column(children: [
              AppBadge(
                  label: task.priority,
                  color: AppColors.priorityColor(task.priority),
                  bgColor: AppColors.priorityLight(task.priority)),
              if (!done && onPomo != null && task.estimatedMinutes != null) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onPomo,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.play_arrow_rounded,
                        size: 17, color: AppColors.accent),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }

  String _fmt12(String t) {
    final p = t.split(':');
    final h = int.parse(p[0]);
    return '${h % 12 == 0 ? 12 : h % 12}:${p[1]} ${h >= 12 ? 'PM' : 'AM'}';
  }
}

class _MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MetaTag(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w500)),
      ]);
}

// ── POMODORO FULLSCREEN ────────────────────────────────────────────────────

enum PomoMode { work, shortBreak, longBreak }

class PomodoroScreen extends StatefulWidget {
  final Task task;
  final VoidCallback onComplete;
  const PomodoroScreen(
      {super.key, required this.task, required this.onComplete});
  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen>
    with TickerProviderStateMixin {
  PomoMode _mode = PomoMode.work;
  bool _running = false;
  late int _secondsLeft, _totalSeconds;
  int _sessions = 0;
  late int _targetSessions;
  Timer? _timer;
  late AnimationController _pulseCtrl;
  bool _dndEnabled = false;

  static const _durations = {
    PomoMode.work: 25 * 60,
    PomoMode.shortBreak: 5 * 60,
    PomoMode.longBreak: 15 * 60,
  };
  static const _labels = {
    PomoMode.work: 'Focus',
    PomoMode.shortBreak: 'Short Break',
    PomoMode.longBreak: 'Long Break',
  };
  static const _colors = {
    PomoMode.work: AppColors.accent,
    PomoMode.shortBreak: AppColors.green,
    PomoMode.longBreak: AppColors.blue,
  };

  @override
  void initState() {
    super.initState();
    _targetSessions = widget.task.estimatedMinutes != null
        ? (widget.task.estimatedMinutes! / 25).ceil()
        : 4;
    _setMode(PomoMode.work, initial: true);
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _initDnd();
  }

  Future<void> _initDnd() async {
    final hasPerm = await DndService.instance.hasPermission();
    if (!hasPerm) {
      if (mounted) {
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Enable Do Not Disturb?',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            content: const Text(
                'TimeOS needs permission to silence notifications during Pomodoro sessions. Grant it in Settings?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Skip')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Open Settings',
                      style: TextStyle(color: AppColors.accent))),
            ],
          ),
        );
        if (go == true) await DndService.instance.openPermissionSettings();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _disableDnd();
    WakelockPlus.disable();
    // Restore system UI when leaving fullscreen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
    super.dispose();
  }

  void _setMode(PomoMode mode, {bool initial = false}) {
    if (!initial) _timer?.cancel();
    setState(() {
      _mode = mode;
      _totalSeconds = _durations[mode]!;
      _secondsLeft = _totalSeconds;
      _running = false;
    });
  }

  void _toggle() => _running ? _pause() : _start();

  void _start() async {
    // Enter true fullscreen
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await WakelockPlus.enable();
    // Enable DND
    final ok = await DndService.instance.enableDnd();
    setState(() {
      _running = true;
      _dndEnabled = ok;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft <= 0) {
        _onSessionEnd();
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
    _disableDnd();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
  }

  void _reset() {
    _timer?.cancel();
    _setMode(_mode);
  }

  void _skip() {
    _timer?.cancel();
    _onSessionEnd();
  }

  Future<void> _disableDnd() async {
    if (_dndEnabled) {
      await DndService.instance.disableDnd();
      _dndEnabled = false;
    }
  }

  void _onSessionEnd() {
    _timer?.cancel();
    setState(() {
      _running = false;
    });
    _disableDnd();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);

    if (_mode == PomoMode.work) {
      setState(() => _sessions++);
      NotificationService.instance
          .showPomoComplete(widget.task.title, _sessions, _targetSessions);
      if (_sessions >= _targetSessions) {
        _markDone();
      } else {
        _setMode(_sessions % 4 == 0 ? PomoMode.longBreak : PomoMode.shortBreak);
      }
    } else {
      _setMode(PomoMode.work);
    }
  }

  Future<void> _markDone() async {
    await DatabaseHelper.instance.updateTaskStatus(widget.task.id!, 'done');
    await NotificationService.instance.cancelTaskAlarm(widget.task.id!);
    widget.onComplete();
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Text('🎉  '),
          Text('${widget.task.title} completed!',
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: AppColors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  String get _timeStr {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress => _secondsLeft / _totalSeconds;
  Color get _color => _colors[_mode]!;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(children: [
          // Header bar
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  _pause();
                  Navigator.pop(context);
                },
              ),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.task.title,
                        style: GoogleFonts.poppins(
                            fontSize: 15, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis),
                    Text(
                        '$_targetSessions session${_targetSessions > 1 ? 's' : ''} planned',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ])),
              if (_dndEnabled)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.greenLight,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Row(children: [
                    Icon(Icons.do_not_disturb_on_rounded,
                        size: 12, color: AppColors.green),
                    SizedBox(width: 4),
                    Text('DND',
                        style: TextStyle(
                            fontSize: 10,
                            color: AppColors.green,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ),

          // Mode tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
                children: PomoMode.values.map((m) {
              final active = _mode == m;
              return Expanded(
                  child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: () => _setMode(m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: active ? _colors[m]! : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_labels[m]!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? Colors.white
                                : AppColors.textSecondary)),
                  ),
                ),
              ));
            }).toList()),
          ),

          // Ring
          Expanded(
              child: Center(
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 260,
                height: 260,
                child: CustomPaint(
                    painter: _RingPainter(progress: _progress, color: _color)),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) => Opacity(
                    opacity: _running ? (0.5 + 0.5 * _pulseCtrl.value) : 1.0,
                    child: Text(_timeStr,
                        style: GoogleFonts.poppins(
                            fontSize: 60,
                            fontWeight: FontWeight.w500,
                            color: _color,
                            letterSpacing: -3)),
                  ),
                ),
                Text(_labels[_mode]!,
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        letterSpacing: 2)),
              ]),
            ]),
          )),

          // Session dots
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_targetSessions, (i) {
                final done = i < _sessions;
                final current = i == _sessions && _mode == PomoMode.work;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: done ? AppColors.accent : Colors.transparent,
                    border: Border.all(
                        color: current ? AppColors.accent : AppColors.border,
                        width: current ? 2 : 1.5),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ),

          // Controls
          Padding(
            padding: const EdgeInsets.fromLTRB(40, 0, 40, 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _CtrlBtn(icon: Icons.replay_rounded, onTap: _reset),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _toggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: _color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: _color.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6))
                    ],
                  ),
                  child: Icon(
                      _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 36),
                ),
              ),
              const SizedBox(width: 20),
              _CtrlBtn(icon: Icons.skip_next_rounded, onTap: _skip),
            ]),
          ),

          // Mark done manually
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _markDone,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.green,
                  side: const BorderSide(color: AppColors.green),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text('Mark Task Complete',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _CtrlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CtrlBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 22, color: AppColors.textSecondary),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 12;
    final sw = 12.0;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = AppColors.surfaceAlt
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.progress != progress || o.color != color;
}
