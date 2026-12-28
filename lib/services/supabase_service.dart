import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'supabase_config.dart';

class SupabaseService {
  static SupabaseClient? _client;

  static bool get isConfigured => SupabaseConfig.isConfigured && _client != null;

  static Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    _client = Supabase.instance.client;
  }

  static SupabaseClient? get _supabaseClient => _client;

  // ---------- Tasks ----------
  static Future<List<TaskData>> fetchTasks() async {
    if (!isConfigured || _supabaseClient == null) return const [];
    final response = await _supabaseClient!.from('tasks').select().order('deadline');
    return (response as List).map((item) => TaskData(
      item['title'] as String,
      item['course'] as String,
      item['deadline'] as String,
      item['priority'] as String,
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
}
