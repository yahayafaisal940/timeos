// lib/models/models.dart

class LectureSlot {
  final int? id;
  final String courseCode;
  final String courseName;
  final String day;
  final String startTime;
  final String endTime;
  final String room;
  final String lecturer;
  final int? reminderMinutes; // null = no reminder

  LectureSlot({
    this.id,
    required this.courseCode,
    required this.courseName,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.lecturer,
    this.reminderMinutes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'course_code': courseCode,
        'course_name': courseName,
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'room': room,
        'lecturer': lecturer,
        'reminder_minutes': reminderMinutes,
      };

  factory LectureSlot.fromMap(Map<String, dynamic> m) => LectureSlot(
        id: m['id'],
        courseCode: m['course_code'],
        courseName: m['course_name'],
        day: m['day'],
        startTime: m['start_time'],
        endTime: m['end_time'],
        room: m['room'],
        lecturer: m['lecturer'],
        reminderMinutes: m['reminder_minutes'],
      );
}

class Project {
  final int? id;
  final String clientName;
  final String projectType; // thesis | system | both | graphics
  final String title;
  final String deadline;
  String status;
  final double agreedAmount;
  double amountPaid;
  final String notes;

  Project({
    this.id,
    required this.clientName,
    required this.projectType,
    required this.title,
    required this.deadline,
    this.status = 'active',
    this.agreedAmount = 0,
    this.amountPaid = 0,
    this.notes = '',
  });

  double get balance => agreedAmount - amountPaid;
  double get paymentPct => agreedAmount > 0 ? (amountPaid / agreedAmount).clamp(0, 1) : 0;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'client_name': clientName,
        'project_type': projectType,
        'title': title,
        'deadline': deadline,
        'status': status,
        'agreed_amount': agreedAmount,
        'amount_paid': amountPaid,
        'notes': notes,
      };

  factory Project.fromMap(Map<String, dynamic> m) => Project(
        id: m['id'],
        clientName: m['client_name'],
        projectType: m['project_type'],
        title: m['title'],
        deadline: m['deadline'],
        status: m['status'] ?? 'active',
        agreedAmount: (m['agreed_amount'] as num).toDouble(),
        amountPaid: (m['amount_paid'] as num).toDouble(),
        notes: m['notes'] ?? '',
      );
}

class Milestone {
  final int? id;
  final int projectId;
  final String title;
  final int orderNum;
  String status;
  List<Task> tasks;

  Milestone({
    this.id,
    required this.projectId,
    required this.title,
    required this.orderNum,
    this.status = 'pending',
    this.tasks = const [],
  });

  int get totalTasks => tasks.length;
  int get doneTasks => tasks.where((t) => t.status == 'done').length;
  double get progress => totalTasks > 0 ? doneTasks / totalTasks : 0;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'project_id': projectId,
        'title': title,
        'order_num': orderNum,
        'status': status,
      };

  factory Milestone.fromMap(Map<String, dynamic> m) => Milestone(
        id: m['id'],
        projectId: m['project_id'],
        title: m['title'],
        orderNum: m['order_num'],
        status: m['status'] ?? 'pending',
      );
}

class Task {
  final int? id;
  final int? projectId;
  final int? milestoneId;
  final String title;
  final String? dueDate;   // YYYY-MM-DD
  final String? dueTime;   // HH:mm  (null = no time alarm)
  final String priority;
  String status;
  final String taskType;
  final int? estimatedMinutes;
  String? projectTitle;

  Task({
    this.id,
    this.projectId,
    this.milestoneId,
    required this.title,
    this.dueDate,
    this.dueTime,
    this.priority = 'medium',
    this.status = 'pending',
    this.taskType = 'daily',
    this.estimatedMinutes,
    this.projectTitle,
  });

  bool get isDone => status == 'done';

  bool get isOverdue {
    if (dueDate == null || status == 'done') return false;
    final d = DateTime.tryParse(dueDate!);
    if (d == null) return false;
    final now = DateTime.now();
    if (dueTime != null) {
      final parts = dueTime!.split(':');
      final full = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
      return full.isBefore(now);
    }
    return d.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// Full DateTime for alarm scheduling
  DateTime? get alarmDateTime {
    if (dueDate == null) return null;
    final d = DateTime.tryParse(dueDate!);
    if (d == null) return null;
    if (dueTime != null) {
      final parts = dueTime!.split(':');
      return DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
    }
    return DateTime(d.year, d.month, d.day, 9, 0); // default 9am if no time set
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'project_id': projectId,
        'milestone_id': milestoneId,
        'title': title,
        'due_date': dueDate,
        'due_time': dueTime,
        'priority': priority,
        'status': status,
        'task_type': taskType,
        'estimated_minutes': estimatedMinutes,
      };

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        id: m['id'],
        projectId: m['project_id'],
        milestoneId: m['milestone_id'],
        title: m['title'],
        dueDate: m['due_date'],
        dueTime: m['due_time'],
        priority: m['priority'] ?? 'medium',
        status: m['status'] ?? 'pending',
        taskType: m['task_type'] ?? 'daily',
        estimatedMinutes: m['estimated_minutes'],
        projectTitle: m['project_title'],
      );
}

class Payment {
  final int? id;
  final int projectId;
  final double amount;
  final String datePaid;
  final String note;

  Payment({
    this.id,
    required this.projectId,
    required this.amount,
    required this.datePaid,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'project_id': projectId,
        'amount': amount,
        'date_paid': datePaid,
        'note': note,
      };

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        id: m['id'],
        projectId: m['project_id'],
        amount: (m['amount'] as num).toDouble(),
        datePaid: m['date_paid'],
        note: m['note'] ?? '',
      );
}
