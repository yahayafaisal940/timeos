// lib/db/database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;
  DatabaseHelper._();

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'timeos.db');
    return openDatabase(path, version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''CREATE TABLE lectures (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_code TEXT NOT NULL,
      course_name TEXT NOT NULL,
      day TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      room TEXT NOT NULL,
      lecturer TEXT NOT NULL,
      reminder_minutes INTEGER
    )''');

    await db.execute('''CREATE TABLE projects (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      client_name TEXT NOT NULL,
      project_type TEXT NOT NULL,
      title TEXT NOT NULL,
      deadline TEXT NOT NULL,
      status TEXT DEFAULT 'active',
      agreed_amount REAL DEFAULT 0,
      amount_paid REAL DEFAULT 0,
      notes TEXT DEFAULT ''
    )''');

    await db.execute('''CREATE TABLE milestones (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      order_num INTEGER DEFAULT 0,
      status TEXT DEFAULT 'pending',
      FOREIGN KEY (project_id) REFERENCES projects(id)
    )''');

    await db.execute('''CREATE TABLE tasks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER,
      milestone_id INTEGER,
      title TEXT NOT NULL,
      due_date TEXT,
      due_time TEXT,
      priority TEXT DEFAULT 'medium',
      status TEXT DEFAULT 'pending',
      task_type TEXT DEFAULT 'daily',
      estimated_minutes INTEGER,
      created_at TEXT DEFAULT (date('now')),
      FOREIGN KEY (project_id) REFERENCES projects(id),
      FOREIGN KEY (milestone_id) REFERENCES milestones(id)
    )''');

    await db.execute('''CREATE TABLE payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER NOT NULL,
      amount REAL NOT NULL,
      date_paid TEXT NOT NULL,
      note TEXT DEFAULT '',
      FOREIGN KEY (project_id) REFERENCES projects(id)
    )''');

    await _seedTimetable(db);
  }

  Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    if (oldV < 2) {
      try { await db.execute('ALTER TABLE lectures ADD COLUMN reminder_minutes INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE tasks ADD COLUMN due_time TEXT'); } catch (_) {}
    }
  }

  Future<void> _seedTimetable(Database db) async {
    final slots = [
      {'course_code': 'MTH 482', 'course_name': 'Operations Research', 'day': 'Monday', 'start_time': '08:05', 'end_time': '10:05', 'room': 'NHA 1', 'lecturer': 'Prof. Shamallaa'},
      {'course_code': 'CSC 416', 'course_name': 'Mobile App Development', 'day': 'Monday', 'start_time': '16:45', 'end_time': '17:45', 'room': 'NTF 2', 'lecturer': 'Dr. Moses'},
      {'course_code': 'CSC 418', 'course_name': 'Comparative Programming Languages', 'day': 'Tuesday', 'start_time': '18:55', 'end_time': '19:55', 'room': 'NHA 2', 'lecturer': 'Dr. Callistus'},
      {'course_code': 'CSC 416', 'course_name': 'Mobile App Development', 'day': 'Tuesday', 'start_time': '16:45', 'end_time': '18:45', 'room': 'C-Block RM 7', 'lecturer': 'Dr. Moses'},
      {'course_code': 'CSC 418', 'course_name': 'Comparative Programming Languages', 'day': 'Wednesday', 'start_time': '13:30', 'end_time': '15:30', 'room': 'NHA 2', 'lecturer': 'Dr. Callistus'},
      {'course_code': 'CSC 424', 'course_name': 'Software Engineering', 'day': 'Wednesday', 'start_time': '18:55', 'end_time': '19:55', 'room': 'NHA 1', 'lecturer': 'Dr. Callistus'},
      {'course_code': 'CSC 424', 'course_name': 'Software Engineering', 'day': 'Thursday', 'start_time': '10:15', 'end_time': '12:15', 'room': 'NHA 1', 'lecturer': 'Dr. Callistus'},
      {'course_code': 'CSC 448', 'course_name': 'MIS', 'day': 'Thursday', 'start_time': '12:25', 'end_time': '14:25', 'room': 'NH 1', 'lecturer': 'Prof. Armah'},
      {'course_code': 'MTH 482', 'course_name': 'Operations Research', 'day': 'Friday', 'start_time': '11:20', 'end_time': '12:20', 'room': 'NHA 1', 'lecturer': 'Prof. Shamallaa'},
      {'course_code': 'CSC 448', 'course_name': 'MIS', 'day': 'Friday', 'start_time': '13:30', 'end_time': '14:30', 'room': 'NH 2', 'lecturer': 'Prof. Armah'},
    ];
    for (final s in slots) {
      await db.insert('lectures', s);
    }
  }

  // ── LECTURES ──────────────────────────────────────────────────────────────

  Future<List<LectureSlot>> getLectures() async {
    final database = await db;
    final maps = await database.query('lectures',
        orderBy: "CASE day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 ELSE 6 END, start_time");
    return maps.map(LectureSlot.fromMap).toList();
  }

  Future<List<LectureSlot>> getLecturesForDay(String day) async {
    final database = await db;
    final maps = await database.query('lectures', where: 'day = ?', whereArgs: [day], orderBy: 'start_time');
    return maps.map(LectureSlot.fromMap).toList();
  }

  Future<int> insertLecture(LectureSlot slot) async {
    final database = await db;
    return database.insert('lectures', slot.toMap());
  }

  Future<void> updateLecture(LectureSlot slot) async {
    final database = await db;
    await database.update('lectures', slot.toMap(), where: 'id = ?', whereArgs: [slot.id]);
  }

  Future<void> deleteLecture(int id) async {
    final database = await db;
    await database.delete('lectures', where: 'id = ?', whereArgs: [id]);
  }

  // ── PROJECTS ──────────────────────────────────────────────────────────────

  Future<List<Project>> getProjects({String? status}) async {
    final database = await db;
    final maps = status != null
        ? await database.query('projects', where: 'status = ?', whereArgs: [status], orderBy: 'deadline')
        : await database.query('projects', orderBy: 'deadline');
    return maps.map(Project.fromMap).toList();
  }

  Future<int> insertProject(Project project) async {
    final database = await db;
    // No auto-milestones — user adds them manually
    return database.insert('projects', project.toMap());
  }

  Future<void> updateProject(Project project) async {
    final database = await db;
    await database.update('projects', project.toMap(), where: 'id = ?', whereArgs: [project.id]);
  }

  Future<void> deleteProject(int id) async {
    final database = await db;
    await database.delete('projects', where: 'id = ?', whereArgs: [id]);
    await database.delete('milestones', where: 'project_id = ?', whereArgs: [id]);
    await database.delete('tasks', where: 'project_id = ?', whereArgs: [id]);
  }

  // ── MILESTONES ────────────────────────────────────────────────────────────

  Future<List<Milestone>> getMilestonesForProject(int projectId) async {
    final database = await db;
    final maps = await database.query('milestones',
        where: 'project_id = ?', whereArgs: [projectId], orderBy: 'order_num');
    final milestones = maps.map(Milestone.fromMap).toList();
    for (final m in milestones) {
      m.tasks = await getTasksForMilestone(m.id!);
    }
    return milestones;
  }

  Future<int> insertMilestone(Milestone m) async {
    final database = await db;
    return database.insert('milestones', m.toMap());
  }

  Future<void> updateMilestone(Milestone m) async {
    final database = await db;
    await database.update('milestones', m.toMap(), where: 'id = ?', whereArgs: [m.id]);
  }

  Future<void> updateMilestoneStatus(int id, String status) async {
    final database = await db;
    await database.update('milestones', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteMilestone(int id) async {
    final database = await db;
    await database.delete('milestones', where: 'id = ?', whereArgs: [id]);
    await database.delete('tasks', where: 'milestone_id = ?', whereArgs: [id]);
  }

  // ── TASKS ─────────────────────────────────────────────────────────────────

  Future<List<Task>> getDailyTasks() async {
    final database = await db;
    final maps = await database.rawQuery('''
      SELECT t.*, p.title as project_title FROM tasks t
      LEFT JOIN projects p ON t.project_id = p.id
      WHERE t.task_type = 'daily'
      ORDER BY t.due_date, t.due_time, t.priority DESC
    ''');
    return maps.map(Task.fromMap).toList();
  }

  Future<List<Task>> getTasksForMilestone(int milestoneId) async {
    final database = await db;
    final maps = await database.query('tasks', where: 'milestone_id = ?', whereArgs: [milestoneId]);
    return maps.map(Task.fromMap).toList();
  }

  Future<List<Task>> getTasksDueToday() async {
    final database = await db;
    final today = DateTime.now().toIso8601String().split('T')[0];
    final maps = await database.rawQuery('''
      SELECT t.*, p.title as project_title FROM tasks t
      LEFT JOIN projects p ON t.project_id = p.id
      WHERE t.due_date = ? AND t.status != 'done'
      ORDER BY t.due_time, t.priority DESC
    ''', [today]);
    return maps.map(Task.fromMap).toList();
  }

  Future<List<Task>> getOverdueTasks() async {
    final database = await db;
    final today = DateTime.now().toIso8601String().split('T')[0];
    final maps = await database.rawQuery('''
      SELECT t.*, p.title as project_title FROM tasks t
      LEFT JOIN projects p ON t.project_id = p.id
      WHERE t.due_date < ? AND t.status != 'done'
      ORDER BY t.due_date
    ''', [today]);
    return maps.map(Task.fromMap).toList();
  }

  Future<int> insertTask(Task task) async {
    final database = await db;
    return database.insert('tasks', task.toMap());
  }

  Future<void> updateTask(Task task) async {
    final database = await db;
    await database.update('tasks', task.toMap(), where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> updateTaskStatus(int id, String status) async {
    final database = await db;
    await database.update('tasks', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTask(int id) async {
    final database = await db;
    await database.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  // ── PAYMENTS ──────────────────────────────────────────────────────────────

  Future<List<Payment>> getPaymentsForProject(int projectId) async {
    final database = await db;
    final maps = await database.query('payments',
        where: 'project_id = ?', whereArgs: [projectId], orderBy: 'date_paid DESC');
    return maps.map(Payment.fromMap).toList();
  }

  Future<void> insertPayment(Payment payment) async {
    final database = await db;
    await database.insert('payments', payment.toMap());
    await database.rawUpdate(
        'UPDATE projects SET amount_paid = amount_paid + ? WHERE id = ?',
        [payment.amount, payment.projectId]);
  }

  Future<void> deletePayment(Payment payment) async {
    final database = await db;
    await database.delete('payments', where: 'id = ?', whereArgs: [payment.id]);
    await database.rawUpdate(
        'UPDATE projects SET amount_paid = amount_paid - ? WHERE id = ?',
        [payment.amount, payment.projectId]);
  }

  // ── DASHBOARD ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardData() async {
    final database = await db;
    final today = DateTime.now().toIso8601String().split('T')[0];
    final dayName = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][DateTime.now().weekday - 1];

    final lecturesResult = await database.query('lectures',
        where: 'day = ?', whereArgs: [dayName], orderBy: 'start_time');
    final tasksTodayResult = await database.rawQuery('''
      SELECT t.*, p.title as project_title FROM tasks t
      LEFT JOIN projects p ON t.project_id = p.id
      WHERE t.due_date = ? AND t.status != 'done'
      ORDER BY t.due_time, t.priority DESC
    ''', [today]);
    final overdueResult = await database.rawQuery('''
      SELECT t.*, p.title as project_title FROM tasks t
      LEFT JOIN projects p ON t.project_id = p.id
      WHERE t.due_date < ? AND t.status != 'done'
      ORDER BY t.due_date
    ''', [today]);
    final activeProjects = await database.query('projects',
        where: "status = 'active'", orderBy: 'deadline');

    final earningsResult = await database.rawQuery(
        "SELECT SUM(agreed_amount) as ta, SUM(amount_paid) as tp FROM projects WHERE status != 'cancelled'");

    final projectsWithProgress = <Map<String, dynamic>>[];
    for (final p in activeProjects) {
      final totalR = await database.rawQuery('SELECT COUNT(*) as c FROM tasks WHERE project_id = ?', [p['id']]);
      final doneR  = await database.rawQuery("SELECT COUNT(*) as c FROM tasks WHERE project_id = ? AND status = 'done'", [p['id']]);
      final total  = (totalR.first['c'] as int);
      final done   = (doneR.first['c'] as int);
      projectsWithProgress.add({...p, 'progress': total > 0 ? done / total : 0.0, 'total_tasks': total, 'done_tasks': done});
    }

    final er = earningsResult.first;
    return {
      'day': dayName,
      'lectures_today': lecturesResult.map(LectureSlot.fromMap).toList(),
      'tasks_today': tasksTodayResult.map(Task.fromMap).toList(),
      'overdue_tasks': overdueResult.map(Task.fromMap).toList(),
      'active_projects': projectsWithProgress,
      'total_agreed': (er['ta'] as num?)?.toDouble() ?? 0,
      'total_paid':   (er['tp'] as num?)?.toDouble() ?? 0,
    };
  }
}
