import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'supabase_config.dart';

class SupabaseService {
  static SupabaseClient? _client;
  static SupabaseService? _instance;

  // Stream Controllers untuk real-time updates
  final _tasksController = StreamController<List<TaskData>>.broadcast();
  final _classesController = StreamController<List<ClassData>>.broadcast();
  final _transactionsController = StreamController<List<TransactionData>>.broadcast();

  // Stream emitters untuk UI
  static Stream<List<TaskData>> get tasksStream {
    if (_instance == null) return const Stream.empty();
    return _instance!._tasksController.stream;
  }

  static Stream<List<ClassData>> get classesStream {
    if (_instance == null) return const Stream.empty();
    return _instance!._classesController.stream;
  }

  static Stream<List<TransactionData>> get transactionsStream {
    if (_instance == null) return const Stream.empty();
    return _instance!._transactionsController.stream;
  }

  static bool get isConfigured => SupabaseConfig.isConfigured && _client != null;

  SupabaseService._internal();

  static Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) return;
    if (_instance != null) return;
    
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    _client = Supabase.instance.client;
    _instance = SupabaseService._internal();
    
    _startRealtimeListeners();
  }

  static SupabaseClient? get _supabaseClient => _client;

  static void _startRealtimeListeners() {
    if (!isConfigured || _client == null) return;

    _client!.channel('public:tasks').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'tasks',
      callback: (payload) async {
        final data = await fetchTasks();
        _instance?._tasksController.add(data);
      },
    ).subscribe();

    _client!.channel('public:classes').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'classes',
      callback: (payload) async {
        final data = await fetchClasses();
        _instance?._classesController.add(data);
      },
    ).subscribe();

    _client!.channel('public:transactions').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'transactions',
      callback: (payload) async {
        final data = await fetchTransactions();
        _instance?._transactionsController.add(data);
      },
    ).subscribe();
  }

  // ---------- Tasks ----------
  static Future<List<TaskData>> fetchTasks() async {
    if (!isConfigured || _supabaseClient == null) return const [];
    final response = await _supabaseClient!.from('tasks').select().order('deadline');
    return (response as List).map((item) => TaskData(
      item['title'] as String,
      item['course'] as String,
      item['deadline'] as String,
      item['priority'] as String,
      id: item['id'] as int?,
    )).toList();
  }

  static Future<void> addTask(TaskData task) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('tasks').insert({
      'title': task.title,
      'course': task.course,
      'deadline': task.deadline,
      'priority': task.priority,
    });
  }

  static Future<void> updateTask(TaskData task) async {
    if (!isConfigured || _supabaseClient == null || task.id == null) return;
    await _supabaseClient!.from('tasks').update({
      'title': task.title,
      'course': task.course,
      'deadline': task.deadline,
      'priority': task.priority,
    }).eq('id', task.id!);
  }

  static Future<void> deleteTask(int id) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('tasks').delete().eq('id', id);
  }

  // ---------- Classes / Schedule ----------
  static Future<List<ClassData>> fetchClasses() async {
    if (!isConfigured || _supabaseClient == null) return const [];
    final response = await _supabaseClient!.from('classes').select().order('start_time');
    return (response as List).map((item) => ClassData(
      item['start_time'] as String,
      item['end_time'] as String,
      item['title'] as String,
      item['room'] as String,
      item['lecturer'] as String,
      id: item['id'] as int?,
    )).toList();
  }

  static Future<void> addClass(ClassData classData) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('classes').insert({
      'start_time': classData.start,
      'end_time': classData.end,
      'title': classData.title,
      'room': classData.room,
      'lecturer': classData.lecturer,
    });
  }

  static Future<void> updateClass(ClassData classData) async {
    if (!isConfigured || _supabaseClient == null || classData.id == null) return;
    await _supabaseClient!.from('classes').update({
      'start_time': classData.start,
      'end_time': classData.end,
      'title': classData.title,
      'room': classData.room,
      'lecturer': classData.lecturer,
    }).eq('id', classData.id!);
  }

  static Future<void> deleteClass(int id) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('classes').delete().eq('id', id);
  }

  // ---------- Transactions / Finance ----------
  static Future<List<TransactionData>> fetchTransactions() async {
    if (!isConfigured || _supabaseClient == null) return const [];
    final response = await _supabaseClient!.from('transactions').select().order('date');
    return (response as List).map((item) => TransactionData(
      item['title'] as String,
      item['date'] as String,
      item['amount'] as String,
      item['is_income'] as bool,
      IconData(int.parse(item['icon'].toString()), fontFamily: 'MaterialIcons'),
      id: item['id'] as int?,
    )).toList();
  }

  static Future<void> addTransaction(TransactionData transaction) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('transactions').insert({
      'title': transaction.title,
      'date': transaction.date,
      'amount': transaction.amount,
      'is_income': transaction.isIncome,
      'icon': transaction.icon.codePoint,
    });
  }

  static Future<void> updateTransaction(TransactionData transaction) async {
    if (!isConfigured || _supabaseClient == null || transaction.id == null) return;
    await _supabaseClient!.from('transactions').update({
      'title': transaction.title,
      'date': transaction.date,
      'amount': transaction.amount,
      'is_income': transaction.isIncome,
      'icon': transaction.icon.codePoint,
    }).eq('id', transaction.id!);
  }

  static Future<void> deleteTransaction(int id) async {
    if (!isConfigured || _supabaseClient == null) return;
    await _supabaseClient!.from('transactions').delete().eq('id', id);
  }

  static void dispose() {
    _instance?._tasksController.close();
    _instance?._classesController.close();
    _instance?._transactionsController.close();
  }
}
