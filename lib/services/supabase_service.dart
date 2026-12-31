import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'supabase_config.dart';

class SupabaseService {
  static SupabaseClient? _client;
  static SupabaseService? _instance;

  final _tasksController = StreamController<List<TaskData>>.broadcast();
  final _classesController = StreamController<List<ClassData>>.broadcast();
  final _transactionsController = StreamController<List<TransactionData>>.broadcast();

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

  /// Pesan error terakhir dari operasi fetch. Null jika terakhir sukses.
  static String? lastError;

  /// True jika Supabase terkonfigurasi dan fetch terakhir tidak gagal.
  static bool get isConnected => isConfigured && lastError == null;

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

    try {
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
    } catch (_) {}
  }

  /// Query mentah satu tabel dengan urutan tertentu. Mengembalikan null jika
  /// gagal (dan mengisi [lastError]) supaya UI bisa menampilkan fallback.
  static Future<List<Map<String, dynamic>>?> _query(String table, String orderBy) async {
    if (!isConfigured || _supabaseClient == null) {
      lastError = 'Koneksi ke database belum tersedia.';
      return null;
    }
    try {
      final response = await _supabaseClient!
          .from(table)
          .select()
          .order(orderBy)
          .timeout(const Duration(seconds: 12));
      lastError = null;
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      lastError = 'Gagal memuat data dari server. Periksa koneksi internet.';
      debugPrint('SUPABASE QUERY ERROR: $e');
      return null;
    }
  }

  // ---------- Tasks ----------
  static Future<List<TaskData>> fetchTasks() async {
    final rows = await _query('tasks', 'deadline');
    if (rows == null) return const [];
    return rows.map((item) {
      return TaskData(
        (item['title'] ?? 'Tanpa Judul').toString(),
        (item['course'] ?? 'Umum').toString(),
        (item['deadline'] ?? '-').toString(),
        (item['priority'] ?? 'Sedang').toString(),
        id: item['id'] is int ? item['id'] as int : int.tryParse(item['id']?.toString() ?? ''),
        isCompleted: item['is_completed'] == true,
      );
    }).toList();
  }

  static Future<bool> addTask(TaskData task) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('tasks').insert({
        'title': task.title.trim().isNotEmpty ? task.title.trim() : 'Tanpa Judul',
        'course': task.course.trim().isNotEmpty ? task.course.trim() : 'Umum',
        'deadline': task.deadline.trim().isNotEmpty ? task.deadline.trim() : '-',
        'priority': task.priority.trim().isNotEmpty ? task.priority.trim() : 'Sedang',
      });
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateTask(TaskData task) async {
    if (!isConfigured || _supabaseClient == null || task.id == null) return false;
    try {
      await _supabaseClient!.from('tasks').update({
        'title': task.title.trim().isNotEmpty ? task.title.trim() : 'Tanpa Judul',
        'course': task.course.trim().isNotEmpty ? task.course.trim() : 'Umum',
        'deadline': task.deadline.trim().isNotEmpty ? task.deadline.trim() : '-',
        'priority': task.priority.trim().isNotEmpty ? task.priority.trim() : 'Sedang',
      }).eq('id', task.id!);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteTask(int id) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('tasks').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> setTaskCompleted(int id, bool isCompleted) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('tasks').update({
        'is_completed': isCompleted,
      }).eq('id', id);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  // ---------- Classes / Schedule ----------
  static Future<List<ClassData>> fetchClasses() async {
    final rows = await _query('classes', 'start_time');
    if (rows == null) return const [];
    return rows.map((item) {
      return ClassData(
        (item['start_time'] ?? '08:00').toString(),
        (item['end_time'] ?? '09:40').toString(),
        (item['title'] ?? 'Mata Kuliah').toString(),
        (item['room'] ?? 'Belum ditentukan').toString(),
        (item['lecturer'] ?? 'Dosen belum ditentukan').toString(),
        id: item['id'] is int ? item['id'] as int : int.tryParse(item['id']?.toString() ?? ''),
        day: _safeDay(item['day']),
      );
    }).toList();
  }

  /// Konversi nilai kolom `day` (0–6) secara aman; null atau nilai di luar
  /// rentang dianggap hari 0 (Senin) supaya data lama tetap tampil.
  static int _safeDay(dynamic value) {
    final parsed = value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
    if (parsed == null || parsed < 0 || parsed > 6) return 0;
    return parsed;
  }

  static Future<bool> addClass(ClassData classData) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('classes').insert({
        'start_time': classData.start.trim().isNotEmpty ? classData.start.trim() : '08:00',
        'end_time': classData.end.trim().isNotEmpty ? classData.end.trim() : '09:40',
        'title': classData.title.trim().isNotEmpty ? classData.title.trim() : 'Mata Kuliah',
        'room': classData.room.trim().isNotEmpty ? classData.room.trim() : 'Belum ditentukan',
        'lecturer': classData.lecturer.trim().isNotEmpty ? classData.lecturer.trim() : 'Dosen belum ditentukan',
        'day': _clampDay(classData.day),
      });
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateClass(ClassData classData) async {
    if (!isConfigured || _supabaseClient == null || classData.id == null) return false;
    try {
      await _supabaseClient!.from('classes').update({
        'start_time': classData.start.trim().isNotEmpty ? classData.start.trim() : '08:00',
        'end_time': classData.end.trim().isNotEmpty ? classData.end.trim() : '09:40',
        'title': classData.title.trim().isNotEmpty ? classData.title.trim() : 'Mata Kuliah',
        'room': classData.room.trim().isNotEmpty ? classData.room.trim() : 'Belum ditentukan',
        'lecturer': classData.lecturer.trim().isNotEmpty ? classData.lecturer.trim() : 'Dosen belum ditentukan',
        'day': _clampDay(classData.day),
      }).eq('id', classData.id!);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  /// Batasi nilai hari ke rentang 0–6 sebelum ditulis ke database.
  static int _clampDay(int value) => value < 0 || value > 6 ? 0 : value;

  static Future<bool> deleteClass(int id) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('classes').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  // ---------- Transactions / Finance ----------
  static Future<List<TransactionData>> fetchTransactions() async {
    final rows = await _query('transactions', 'date');
    if (rows == null) return const [];
    return rows.map((item) {
      return TransactionData(
        (item['title'] ?? 'Transaksi').toString(),
        (item['date'] ?? '27 Des 2026').toString(),
        (item['amount'] ?? 'Rp 0').toString(),
        item['is_income'] == true,
        IconData(58822, fontFamily: 'MaterialIcons'),
        id: item['id'] is int ? item['id'] as int : int.tryParse(item['id']?.toString() ?? ''),
        category: (item['category'] ?? 'Lainnya').toString(),
        receiptUrl: (item['receipt_url'] ?? '').toString().isEmpty ? null : item['receipt_url'].toString(),
      );
    }).toList();
  }

  static Future<bool> addTransaction(TransactionData transaction) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('transactions').insert({
        'title': transaction.title.trim().isNotEmpty ? transaction.title.trim() : 'Transaksi',
        'date': transaction.date.trim().isNotEmpty ? transaction.date.trim() : '27 Des 2026',
        'amount': transaction.amount.trim().isNotEmpty ? transaction.amount.trim() : 'Rp 0',
        'is_income': transaction.isIncome,
        'icon': transaction.icon.codePoint,
        'category': transaction.category.trim().isNotEmpty ? transaction.category.trim() : 'Lainnya',
        'receipt_url': transaction.receiptUrl,
      });
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateTransaction(TransactionData transaction) async {
    if (!isConfigured || _supabaseClient == null || transaction.id == null) return false;
    try {
      await _supabaseClient!.from('transactions').update({
        'title': transaction.title.trim().isNotEmpty ? transaction.title.trim() : 'Transaksi',
        'date': transaction.date.trim().isNotEmpty ? transaction.date.trim() : '27 Des 2026',
        'amount': transaction.amount.trim().isNotEmpty ? transaction.amount.trim() : 'Rp 0',
        'is_income': transaction.isIncome,
        'icon': transaction.icon.codePoint,
        'category': transaction.category.trim().isNotEmpty ? transaction.category.trim() : 'Lainnya',
        'receipt_url': transaction.receiptUrl,
      }).eq('id', transaction.id!);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteTransaction(int id) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('transactions').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  // ---------- Receipts (foto bukti transaksi) ----------

  /// Mengunggah gambar bukti transaksi ke bucket "receipts" dan mengembalikan
  /// URL publiknya. Mengembalikan null jika gagal.
  static Future<String?> uploadReceipt(String fileName, Uint8List bytes) async {
    if (!isConfigured || _supabaseClient == null) return null;
    try {
      final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
      final path = 'transactions/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _supabaseClient!.storage.from('receipts').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: 'image/$ext', upsert: true),
          );
      return _supabaseClient!.storage.from('receipts').getPublicUrl(path);
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return null;
    }
  }

  /// Menghapus gambar bukti transaksi berdasarkan URL publiknya.
  static Future<void> deleteReceipt(String url) async {
    if (!isConfigured || _supabaseClient == null) return;
    try {
      // URL publik: <url>/storage/v1/object/public/receipts/<path>
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final bucketIndex = segments.indexOf('receipts');
      if (bucketIndex == -1 || bucketIndex == segments.length - 1) return;
      final path = segments.sublist(bucketIndex + 1).join('/');
      await _supabaseClient!.storage.from('receipts').remove([path]);
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
    }
  }

  // ---------- Profile ----------
  static Future<ProfileData?> fetchProfile() async {
    if (!isConfigured || _supabaseClient == null) return null;
    try {
      final response = await _supabaseClient!.from('profiles').select().eq('id', 1).single();
      return ProfileData(id: response['id'] as int?, displayName: (response['display_name'] ?? 'Mahasiswa').toString());
    } catch (_) {
      return null;
    }
  }

  static Future<bool> updateProfile(ProfileData profile) async {
    if (!isConfigured || _supabaseClient == null || profile.id == null) return false;
    try {
      await _supabaseClient!.from('profiles').update({
        'display_name': profile.displayName.trim().isNotEmpty ? profile.displayName.trim() : 'Mahasiswa',
      }).eq('id', profile.id!);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  // ---------- Budgets ----------
  static Future<List<BudgetData>> fetchBudgets() async {
    final rows = await _query('budgets', 'id');
    if (rows == null) return const [];
    return rows.map((item) {
      return BudgetData(
        id: item['id'] is int ? item['id'] as int : int.tryParse(item['id']?.toString() ?? ''),
        category: (item['category'] ?? 'Kategori').toString(),
        amount: (item['amount'] is num ? item['amount'] as num : int.tryParse(item['amount']?.toString() ?? '')) as int,
        color: (item['color'] ?? '#2D6A4F').toString(),
      );
    }).toList();
  }

  static Future<bool> addBudget(BudgetData budget) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('budgets').insert({
        'category': budget.category.trim().isNotEmpty ? budget.category.trim() : 'Kategori',
        'amount': budget.amount > 0 ? budget.amount : 0,
        'color': budget.color,
      });
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateBudget(BudgetData budget) async {
    if (!isConfigured || _supabaseClient == null || budget.id == null) return false;
    try {
      await _supabaseClient!.from('budgets').update({
        'category': budget.category.trim().isNotEmpty ? budget.category.trim() : 'Kategori',
        'amount': budget.amount > 0 ? budget.amount : 0,
        'color': budget.color,
      }).eq('id', budget.id!);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteBudget(int id) async {
    if (!isConfigured || _supabaseClient == null) return false;
    try {
      await _supabaseClient!.from('budgets').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('SUPABASE TASK ERROR: $e');
      return false;
    }
  }

  static void dispose() {
    _instance?._tasksController.close();
    _instance?._classesController.close();
    _instance?._transactionsController.close();
  }
}
