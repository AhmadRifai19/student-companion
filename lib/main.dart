import 'dart:async';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';

import 'models/models.dart';
import 'services/supabase_service.dart';
import 'services/groq_vision_service.dart';
import 'pages/chat_ai_page.dart';

// API key dibaca dari file .env (lokal, tidak di-commit ke git).
String get groqApiKey => dotenv.env['GROQ_API_KEY'] ?? '';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: 'assets/env.config', isOptional: true);
  await SupabaseService.initialize();
  runApp(const StudentCompanionApp());
}

const Color pageBg = Color(0xFFF2F7F5);
const Color darkText = Color(0xFF1B2E25);
const Color mutedText = Color(0xFF53665D);
const Color green = Color(0xFF2D6A4F);
const Color lightGreen = Color(0xFFD8F3DC);
const Color cardWhite = Colors.white;
const Color softBorder = Color(0xFFE2EAE6);

class StudentCompanionApp extends StatelessWidget {
  const StudentCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Companion',
      theme: ThemeData(
        useMaterial3: false,
        scaffoldBackgroundColor: pageBg,
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(seedColor: green),
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;
  final GlobalKey<_TasksPageState> _tasksKey = GlobalKey();
  final GlobalKey<_SchedulePageState> _scheduleKey = GlobalKey();
  final GlobalKey<_FinancePageState> _financeKey = GlobalKey();
  final GlobalKey<State<ChatAIPage>> _chatKey = GlobalKey();

  void _showQuickAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: softBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Tambah cepat',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pilih jenis data yang ingin kamu tambahkan.',
                style: TextStyle(fontSize: 13, color: mutedText),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _QuickAddCard(
                      icon: Icons.task_alt_rounded,
                      title: 'Tambah tugas',
                      color: green,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _tasksKey.currentState?.addTask();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAddCard(
                      icon: Icons.account_balance_wallet_rounded,
                      title: 'Tambah transaksi',
                      color: const Color(0xFF386783),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        setState(() => selectedIndex = 3);
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _financeKey.currentState?.addTransaction(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAddCard(
                      icon: Icons.calendar_today_rounded,
                      title: 'Tambah jadwal',
                      color: const Color(0xFF785407),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        setState(() => selectedIndex = 1);
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _scheduleKey.currentState?._showAddClassDialog(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAddCard(
                      icon: Icons.chat_bubble_rounded,
                      title: 'Chat AI',
                      color: const Color(0xFF6D28D9),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        setState(() => selectedIndex = 4);
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => (_chatKey.currentState as dynamic?)?.focusInput(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengaturan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Atur aplikasi sesuai kebutuhanmu.',
              style: TextStyle(color: mutedText),
            ),
            SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.cloud_sync_outlined, color: green),
              title: Text('Google Sheets'),
            ),
            ListTile(
              leading: Icon(Icons.school_outlined, color: green),
              title: Text('Kelola Mata Kuliah'),
            ),
            ListTile(
              leading: Icon(Icons.notifications_none, color: green),
              title: Text('Pengingat Notifikasi Tugas'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: [
          HomePage(
            onSettings: showSettings,
            onFinance: () => setState(() => selectedIndex = 3),
            onSchedule: () => setState(() => selectedIndex = 1),
            onTasks: () => setState(() => selectedIndex = 2),
            onAddTask: () => _showQuickAddSheet(context),
          ),
          SchedulePage(key: _scheduleKey),
          TasksPage(key: _tasksKey),
          FinancePage(key: _financeKey),
          ChatAIPage(key: _chatKey, groqApiKey: groqApiKey),
        ],
      ),
      bottomNavigationBar: _BottomNavigation(
        selectedIndex: selectedIndex,
        onTap: (index) => setState(() => selectedIndex = index),
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _BottomNavigation({required this.selectedIndex, required this.onTap});

  static const items = [
    _NavItem('Beranda', Icons.home_rounded),
    _NavItem('Jadwal', Icons.calendar_month_rounded),
    _NavItem('Tugas', Icons.checklist_rounded),
    _NavItem('Keuangan', Icons.account_balance_wallet_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: cardWhite,
        border: Border(top: BorderSide(color: softBorder, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 69, // Tab area (65) + top divider + bottom padding
          child: Row(
            children: List.generate(items.length, (index) {
              final active = selectedIndex == index;
              final item = items[index];
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        height: 30,
                        decoration: BoxDecoration(
                          color: active ? lightGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: active ? green : mutedText,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: active ? green : mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}

class HomePage extends StatefulWidget {
  final VoidCallback onSettings;
  final VoidCallback onFinance;
  final VoidCallback onSchedule;
  final VoidCallback onTasks;
  final VoidCallback onAddTask;

  const HomePage({
    super.key,
    required this.onSettings,
    required this.onFinance,
    required this.onSchedule,
    required this.onTasks,
    required this.onAddTask,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<TaskData> tasks = [];
  List<ClassData> classes = [];
  List<TransactionData> transactions = [];
  ProfileData? profileData;
  List<BudgetData> budgetData = [];
  bool loading = true;
  String? loadError;
  StreamSubscription<List<TaskData>>? _tasksSub;
  StreamSubscription<List<ClassData>>? _classesSub;
  StreamSubscription<List<TransactionData>>? _transactionsSub;

  @override
  void initState() {
    super.initState();
    _tasksSub = SupabaseService.tasksStream.listen((data) {
      if (mounted) setState(() => tasks = data);
    });
    _classesSub = SupabaseService.classesStream.listen((data) {
      if (mounted) setState(() => classes = data);
    });
    _transactionsSub = SupabaseService.transactionsStream.listen((data) {
      if (mounted) setState(() => transactions = data);
    });
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => loading = true);
    await Future.wait([
      SupabaseService.fetchTasks().then((data) => tasks = data),
      SupabaseService.fetchClasses().then((data) => classes = data),
      SupabaseService.fetchTransactions().then((data) => transactions = data),
    ]);
    // Ambil profil dan budgets
    final profile = await SupabaseService.fetchProfile();
    final budgets = await SupabaseService.fetchBudgets();
    if (mounted) {
      setState(() {
        profileData = profile;
        budgetData = budgets;
        loading = false;
        loadError = SupabaseService.lastError;
      });
    }
  }

  @override
  void dispose() {
    _tasksSub?.cancel();
    _classesSub?.cancel();
    _transactionsSub?.cancel();
    super.dispose();
  }

  int parseAmountValue(String amount) {
    final digits = amount.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  String formatRupiah(int value) {
    if (value == 0) return '0';
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  String formatTaskDeadline(TaskData task) {
    final parts = task.deadline.split('•');
    final datePart = parts.first.trim();
    final timePart = parts.length > 1 ? parts[1].trim() : '';
    final month = datePart.replaceAll(RegExp(r'\d{4}'), '').trim();
    return timePart.isEmpty ? datePart : '$month, $timePart';
  }

  String _formatDateString(DateTime date) {
    final monthNames = const {
      1: 'Januari',
      2: 'Februari',
      3: 'Maret',
      4: 'April',
      5: 'Mei',
      6: 'Juni',
      7: 'Juli',
      8: 'Agustus',
      9: 'September',
      10: 'Oktober',
      11: 'November',
      12: 'Desember',
    };
    final dayNames = const {
      DateTime.monday: 'Senin',
      DateTime.tuesday: 'Selasa',
      DateTime.wednesday: 'Rabu',
      DateTime.thursday: 'Kamis',
      DateTime.friday: 'Jumat',
      DateTime.saturday: 'Sabtu',
      DateTime.sunday: 'Minggu',
    };
    final month = monthNames[date.month] ?? '';
    final day = dayNames[date.weekday] ?? '';
    return '$day, ${date.day} $month ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final totalIncome = transactions
        .where((item) => item.isIncome)
        .fold<int>(0, (sum, item) => sum + parseAmountValue(item.amount));
    final totalExpense = transactions
        .where((item) => !item.isIncome)
        .fold<int>(0, (sum, item) => sum + parseAmountValue(item.amount));
    final balance = totalIncome - totalExpense;
    final totalBudget = budgetData.fold<int>(0, (sum, b) => sum + b.amount);
    final double budgetUsedPercent = totalBudget > 0
        ? ((totalExpense / totalBudget) * 100).clamp(0.0, 100.0).toDouble()
        : 0.0;
    final todayWeekday = DateTime.now().weekday; // 1=Senin … 7=Minggu
    final todayClasses =
        classes.where((c) => c.day == todayWeekday - 1).toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    final firstClass = todayClasses.isNotEmpty ? todayClasses.first : null;
    final pendingTasks = tasks.where((task) => !task.isCompleted).toList();
    final upcomingTasks = pendingTasks.length > 2
        ? pendingTasks.take(2).toList()
        : pendingTasks;

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
            children: [
              // Header dibuat sederhana agar sapaan tetap menjadi fokus utama.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${profileData?.displayName ?? 'Mahasiswa'}!',
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                            letterSpacing: -.35,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: mutedText,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatDateString(DateTime.now()),
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.2,
                                color: mutedText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _CircleButton(
                    icon: Icons.settings_outlined,
                    onTap: widget.onSettings,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (loading)
                const _HomeSkeletonLoader()
              else if (loadError != null)
                _OfflineFallback(message: loadError!, onRetry: _loadData)
              else ...[
                GestureDetector(
                  onTap: widget.onFinance,
                  child: _HomeFinanceCard(
                    balanceText: 'Rp ${formatRupiah(balance)}',
                    expenseText: 'Rp ${formatRupiah(totalExpense)}',
                    budgetUsedPercent: budgetUsedPercent,
                  ),
                ),
                const SizedBox(height: 20),
                _HomeSectionHeading(
                  title: 'Jadwal Hari Ini',
                  action: 'Lihat jadwal',
                  onTap: widget.onSchedule,
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: widget.onSchedule,
                  child: _HomeTodayClassCard(item: firstClass),
                ),
                const SizedBox(height: 24),
                _HomeSectionHeading(
                  title: 'Tugas Terdekat',
                  action: 'Lihat semua',
                  onTap: widget.onTasks,
                ),
                const SizedBox(height: 12),
                if (tasks.isEmpty)
                  const _HomeTaskEmptyState()
                else if (pendingTasks.isEmpty)
                  const _HomeTaskAllCompleted()
                else ...[
                  for (final task in upcomingTasks) ...[
                    _HomeTaskPreview(
                      item: task,
                      deadlineText: formatTaskDeadline(task),
                      isCompleted: task.isCompleted,
                    ),
                    if (task != upcomingTasks.last) const SizedBox(height: 16),
                  ],
                ],
              ],
            ],
          ),
          Positioned(
            right: 20,
            bottom: 22,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: green.withValues(alpha: .35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: widget.onAddTask,
                icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeFinanceCard extends StatelessWidget {
  final String balanceText, expenseText;
  final double budgetUsedPercent;
  const _HomeFinanceCard({
    required this.balanceText,
    required this.expenseText,
    required this.budgetUsedPercent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 154,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF214F3D), Color(0xFF347653), Color(0xFF3D805B)],
          stops: [0, .62, 1],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: .20),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOTAL SALDO',
                  style: TextStyle(
                    color: Color(0xFFDDF3E8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    balanceText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.3,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat keuangan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 131,
            height: 119,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .11),
              border: Border.all(color: Colors.white.withValues(alpha: .10)),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Pengeluaran',
                  style: TextStyle(
                    color: Color(0xFFDDF3E8),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    expenseText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .24),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Sisa Budget',
                  style: TextStyle(
                    color: Color(0xFFDDF3E8),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${budgetUsedPercent > 0 ? (100 - budgetUsedPercent).toInt() : 0}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionHeading extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _HomeSectionHeading({
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: darkText,
            letterSpacing: -.2,
          ),
        ),
      ),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        hoverColor: lightGreen.withValues(alpha: .5),
        highlightColor: lightGreen.withValues(alpha: .3),
        splashColor: lightGreen.withValues(alpha: .3),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                action,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: green,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded, size: 16, color: green),
            ],
          ),
        ),
      ),
    ],
  );
}

class _HomeTodayClassCard extends StatelessWidget {
  final ClassData? item;
  const _HomeTodayClassCard({this.item});

  @override
  Widget build(BuildContext context) {
    if (item == null) {
      return Container(
        width: 360,
        height: 106,
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A1B2E25),
              blurRadius: 16,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available_outlined, size: 40, color: mutedText),
              SizedBox(height: 10),
              Text(
                'Belum ada jadwal hari ini',
                style: TextStyle(fontSize: 13, color: mutedText),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      width: 360,
      height: 106,
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1B2E25),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 14,
            top: 14,
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: const Color(0xFFE6F1F6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item!.start,
                    style: const TextStyle(
                      color: Color(0xFF386783),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '— ${item!.end}',
                    style: const TextStyle(
                      color: Color(0xFF386783),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 107,
            top: 17,
            child: Text(
              item!.title,
              style: const TextStyle(
                color: darkText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Positioned(
            left: 107,
            top: 47,
            child: Icon(Icons.location_on_outlined, size: 15, color: mutedText),
          ),
          Positioned(
            left: 129,
            top: 47,
            child: Text(
              item!.room,
              style: const TextStyle(color: mutedText, fontSize: 11),
            ),
          ),
          const Positioned(
            left: 107,
            top: 71,
            child: Text(
              'Kelas hari ini',
              style: TextStyle(
                color: Color(0xFF386783),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTaskPreview extends StatelessWidget {
  final TaskData item;
  final String deadlineText;
  final bool isCompleted;

  const _HomeTaskPreview({
    required this.item,
    required this.deadlineText,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color priorityBg = item.priority == 'Tinggi'
        ? const Color(0xFFFDEEE9)
        : item.priority == 'Sedang'
        ? const Color(0xFFFDF6E3)
        : lightGreen;
    final Color priorityFg = item.priority == 'Tinggi'
        ? const Color(0xFFA64837)
        : item.priority == 'Sedang'
        ? const Color(0xFF785407)
        : green;

    return Container(
      width: 360,
      height: 82,
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1B2E25),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 15,
            top: 17,
            child: Icon(
              isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 20,
              color: isCompleted ? green : const Color(0xFF8EA99A),
            ),
          ),
          Positioned(
            left: 47,
            top: 14,
            child: Text(
              item.title,
              style: const TextStyle(
                color: darkText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Positioned(
            left: 47,
            top: 43,
            child: Container(
              height: 23,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F6F3),
                borderRadius: BorderRadius.circular(11.5),
              ),
              child: Text(
                item.course,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Positioned(
            right: 15,
            top: 43,
            child: Container(
              height: 23,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: priorityBg,
                borderRadius: BorderRadius.circular(11.5),
              ),
              child: Text(
                deadlineText,
                style: TextStyle(
                  color: priorityFg,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTaskEmptyState extends StatelessWidget {
  const _HomeTaskEmptyState();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Center(
      child: Text(
        'Belum ada tugas.',
        style: TextStyle(fontSize: 13, color: mutedText),
      ),
    ),
  );
}

class _HomeTaskAllCompleted extends StatelessWidget {
  const _HomeTaskAllCompleted();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Center(
      child: Text(
        'Semua tugas selesai!',
        style: TextStyle(
          fontSize: 13,
          color: green,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  int selectedDay = 0;

  List<ClassData> schedule = [];
  bool loading = true;
  String? loadError;
  StreamSubscription<List<ClassData>>? _classSub;

  String _formatWeekHeader() {
    final now = DateTime.now().add(Duration(days: selectedDay));
    final dayNames = const {
      DateTime.monday: 'Senin',
      DateTime.tuesday: 'Selasa',
      DateTime.wednesday: 'Rabu',
      DateTime.thursday: 'Kamis',
      DateTime.friday: 'Jumat',
      DateTime.saturday: 'Sabtu',
      DateTime.sunday: 'Minggu',
    };
    final monthNames = const {
      1: 'Januari',
      2: 'Februari',
      3: 'Maret',
      4: 'April',
      5: 'Mei',
      6: 'Juni',
      7: 'Juli',
      8: 'Agustus',
      9: 'September',
      10: 'Oktober',
      11: 'November',
      12: 'Desember',
    };
    final day = dayNames[now.weekday] ?? '';
    final month = monthNames[now.month] ?? '';
    return '$day, ${now.day} $month ${now.year}';
  }

  List<String> _weekdayShorts() {
    final names = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final today = DateTime.now().weekday;
    return List.generate(7, (i) {
      final idx = (today + i - 1) % 7;
      return names[idx];
    });
  }

  @override
  void initState() {
    super.initState();
    _classSub = SupabaseService.classesStream.listen((fetchedClasses) {
      if (mounted) setState(() => schedule = fetchedClasses);
    });
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => loading = true);
    final fetchedClasses = await SupabaseService.fetchClasses();
    if (mounted) {
      setState(() {
        schedule = fetchedClasses;
        loading = false;
        loadError = SupabaseService.lastError;
      });
    }
  }

  @override
  void dispose() {
    _classSub?.cancel();
    super.dispose();
  }

  Future<ClassData?> _showClassDialog({
    ClassData? initial,
    required String title,
  }) async {
    final titleController = TextEditingController(text: initial?.title ?? '');
    final roomController = TextEditingController(text: initial?.room ?? '');
    final lecturerController = TextEditingController(
      text: initial?.lecturer ?? '',
    );
    final startController = TextEditingController(
      text: initial?.start ?? '08:00',
    );
    final endController = TextEditingController(text: initial?.end ?? '09:40');
    int selectedDay = initial?.day ?? DateTime.now().weekday - 1;
    if (selectedDay < 0 || selectedDay > 6) selectedDay = 0;
    String? error;
    const dayLabels = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    final result = await showDialog<ClassData>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: darkText,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DialogField(
                  controller: titleController,
                  label: 'Nama mata kuliah',
                ),
                _DialogField(controller: roomController, label: 'Ruangan'),
                _DialogField(
                  controller: lecturerController,
                  label: 'Nama dosen',
                ),
                Row(
                  children: [
                    Expanded(
                      child: _DialogField(
                        controller: startController,
                        label: 'Mulai (JJ:MM)',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DialogField(
                        controller: endController,
                        label: 'Selesai (JJ:MM)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Hari',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(7, (index) {
                    final active = selectedDay == index;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedDay = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active ? green : pageBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          dayLabels[index],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : mutedText,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFA64837),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: green),
              onPressed: () {
                final titleValue = titleController.text.trim();
                final startValue = startController.text.trim();
                final endValue = endController.text.trim();

                if (titleValue.isEmpty) {
                  setDialogState(
                    () => error = 'Nama mata kuliah tidak boleh kosong.',
                  );
                  return;
                }
                if (!RegExp(r'^\d{1,2}:\d{2}$').hasMatch(startValue) ||
                    !RegExp(r'^\d{1,2}:\d{2}$').hasMatch(endValue)) {
                  setDialogState(() => error = 'Format waktu harus JJ:MM.');
                  return;
                }

                setDialogState(() => error = null);
                Navigator.pop(
                  dialogContext,
                  ClassData(
                    startValue,
                    endValue,
                    titleValue,
                    roomController.text.trim().isEmpty
                        ? 'Belum ditentukan'
                        : roomController.text.trim(),
                    lecturerController.text.trim().isEmpty
                        ? 'Dosen belum ditentukan'
                        : lecturerController.text.trim(),
                    id: initial?.id,
                    day: selectedDay,
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    // Controller bersifat lokal dan tidak di-dispose di sini — dialog masih
    // beranimasi keluar saat showDialog kembali, dan dispose dini membuat
    // TextField melakukan update terakhir pada controller yang sudah disposed.
    return result;
  }

  Future<void> _showAddClassDialog() async {
    final result = await _showClassDialog(title: 'Tambah jadwal');
    if (result != null && mounted) {
      await SupabaseService.addClass(result);
      final refreshed = await SupabaseService.fetchClasses();
      if (mounted) setState(() => schedule = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal berhasil ditambahkan.')),
        );
    }
  }

  Future<void> editClass(ClassData item) async {
    final result = await _showClassDialog(initial: item, title: 'Edit jadwal');
    if (result != null && mounted) {
      await SupabaseService.updateClass(result);
      final refreshed = await SupabaseService.fetchClasses();
      if (mounted) setState(() => schedule = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal berhasil diperbarui.')),
        );
    }
  }

  Future<void> deleteClass(ClassData item) async {
    if (item.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus jadwal',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus kelas ${item.title}? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFA64837),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SupabaseService.deleteClass(item.id!);
      final refreshed = await SupabaseService.fetchClasses();
      if (mounted) setState(() => schedule = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal berhasil dihapus.')),
        );
    }
  }

  Future<void> _showClassPopupMenu(
    BuildContext anchorContext,
    ClassData item,
  ) async {
    final RenderBox? box = anchorContext.findRenderObject() as RenderBox?;
    final Offset position = box != null
        ? box.localToGlobal(Offset.zero)
        : Offset.zero;
    final Size size = box != null ? box.size : Size.zero;
    final result = await showMenu<String>(
      context: anchorContext,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(
          position.dx + size.width - 160,
          position.dy + 10,
          160,
          80,
        ),
        Offset.zero &
            View.of(anchorContext).physicalSize /
                View.of(anchorContext).devicePixelRatio,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: const [
        PopupMenuItem(
          value: 'edit',
          height: 36,
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 16),
              SizedBox(width: 8),
              Text('Edit', style: TextStyle(fontSize: 12, color: darkText)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          height: 36,
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 16, color: Color(0xFFA64837)),
              SizedBox(width: 8),
              Text(
                'Hapus',
                style: TextStyle(fontSize: 12, color: Color(0xFFA64837)),
              ),
            ],
          ),
        ),
      ],
    );
    if (result == 'edit') {
      editClass(item);
    }
    if (result == 'delete') {
      deleteClass(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = DateTime.now().add(Duration(days: selectedDay));
    // Saring kelas berdasarkan hari yang dipilih (weekday 1–7).
    final filtered = schedule
        .where((item) => item.day == (selectedDate.weekday - 1))
        .toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(19, 8, 19, 110),
        children: [
          SizedBox(
            height: 52,
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal Kuliah',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Rencanakan hari kuliahmu',
                        style: TextStyle(fontSize: 12, color: mutedText),
                      ),
                    ],
                  ),
                ),
                _CircleButton(icon: Icons.add, onTap: _showAddClassDialog),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _formatWeekHeader(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
              ),
              Text(
                '${filtered.length} kelas',
                style: const TextStyle(fontSize: 11, color: mutedText),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(7, (index) {
              final active = selectedDay == index;
              return GestureDetector(
                onTap: () => setState(() => selectedDay = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 45,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? green : cardWhite,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _weekdayShorts()[index],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : mutedText,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 17),
          if (loading)
            const Padding(
              padding: EdgeInsets.only(top: 55),
              child: _LoadingState(message: 'Memuat jadwal...'),
            )
          else if (loadError != null)
            Padding(
              padding: const EdgeInsets.only(top: 55),
              child: _OfflineFallback(message: loadError!, onRetry: _loadData),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 55),
              child: _EmptyState(
                title: 'Tidak ada jadwal',
                subtitle: schedule.isEmpty
                    ? 'Belum ada kelas yang tercatat. Tekan tombol + untuk menambahkan jadwal.'
                    : 'Belum ada kelas untuk hari ini. Pilih hari lain atau tambahkan jadwal baru.',
                icon: Icons.event_available_outlined,
              ),
            )
          else
            ...filtered.map(
              (item) => _TimelineClass(
                item: item,
                onMenu: (tapCtx) => _showClassPopupMenu(tapCtx, item),
              ),
            ),
        ],
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  const _DialogField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: pageBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  int filter = 0;
  bool searching = false;
  final searchController = TextEditingController();
  final filters = const ['Semua', 'Minggu Ini', 'Prioritas Tinggi', 'Selesai'];
  List<TaskData> tasks = [];
  bool loading = true;
  String? loadError;
  StreamSubscription<List<TaskData>>? _taskSub;

  @override
  void initState() {
    super.initState();
    _taskSub = SupabaseService.tasksStream.listen((fetchedTasks) {
      if (mounted) setState(() => tasks = fetchedTasks);
    });
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => loading = true);
    final fetchedTasks = await SupabaseService.fetchTasks();
    if (mounted) {
      setState(() {
        tasks = fetchedTasks;
        loading = false;
        loadError = SupabaseService.lastError;
      });
    }
  }

  @override
  void dispose() {
    _taskSub?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<TaskData?> _showTaskDialog({TaskData? initial}) async {
    final title = TextEditingController(text: initial?.title ?? '');
    final course = TextEditingController(text: initial?.course ?? '');
    final deadline = TextEditingController(
      text: initial?.deadline ?? '05 Jan 2027 • 23:59',
    );
    String priority = initial?.priority ?? 'Sedang';
    String? error;

    final result = await showDialog<TaskData>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            initial == null ? 'Tambah Tugas' : 'Edit Tugas',
            style: const TextStyle(
              color: darkText,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DialogField(controller: title, label: 'Nama tugas'),
                _DialogField(controller: course, label: 'Mata kuliah'),
                _DialogField(controller: deadline, label: 'Deadline'),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: InputDecoration(
                    labelText: 'Prioritas',
                    filled: true,
                    fillColor: pageBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const ['Tinggi', 'Sedang', 'Rendah']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => priority = v ?? 'Sedang'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFA64837),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: green),
              onPressed: () {
                final titleValue = title.text.trim();
                final courseValue = course.text.trim();
                final deadlineValue = deadline.text.trim();

                if (titleValue.isEmpty) {
                  setDialogState(
                    () => error = 'Nama tugas tidak boleh kosong.',
                  );
                  return;
                }
                if (courseValue.isEmpty) {
                  setDialogState(
                    () => error = 'Nama mata kuliah tidak boleh kosong.',
                  );
                  return;
                }
                if (deadlineValue.isEmpty) {
                  setDialogState(() => error = 'Deadline tidak boleh kosong.');
                  return;
                }
                if (priority != 'Tinggi' &&
                    priority != 'Sedang' &&
                    priority != 'Rendah') {
                  setDialogState(() => error = 'Pilih prioritas yang valid.');
                  return;
                }

                setDialogState(() => error = null);
                Navigator.pop(
                  dialogContext,
                  TaskData(
                    titleValue,
                    courseValue,
                    deadlineValue,
                    priority,
                    id: initial?.id,
                  ),
                );
              },
              child: const Text(
                'Simpan',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
    // Jangan dispose controller di sini: route dialog masih beranimasi keluar
    // saat showDialog kembali, sehingga TextField bisa melakukan update terakhir
    // dan memanggil addListener pada controller yang sudah disposed (crash).
    // Controller bersifat lokal dan akan dibersihkan oleh GC setelah dialog benar-benar terhapus.
    return result;
  }

  Future<void> addTask() async {
    final result = await _showTaskDialog();
    if (result != null && mounted) {
      final success = await SupabaseService.addTask(result);
      final refreshed = await SupabaseService.fetchTasks();
      if (mounted) {
        setState(() {
          tasks = refreshed;
          filter = 0;
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Tugas berhasil ditambahkan.'
                  : 'Gagal menyimpan tugas. Periksa koneksi dan coba lagi.',
            ),
          ),
        );
      }
    }
  }

  Future<void> editTask(TaskData task) async {
    final result = await _showTaskDialog(initial: task);
    if (result != null && mounted) {
      final success = await SupabaseService.updateTask(result);
      final refreshed = await SupabaseService.fetchTasks();
      if (mounted) setState(() => tasks = refreshed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Tugas berhasil diperbarui.'
                  : 'Gagal memperbarui tugas. Periksa koneksi dan coba lagi.',
            ),
          ),
        );
      }
    }
  }

  Future<void> deleteTask(TaskData task) async {
    if (task.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus tugas',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus "${task.title}"? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFA64837),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final success = await SupabaseService.deleteTask(task.id!);
      final refreshed = await SupabaseService.fetchTasks();
      if (mounted) setState(() => tasks = refreshed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Tugas berhasil dihapus.'
                  : 'Gagal menghapus tugas. Periksa koneksi dan coba lagi.',
            ),
          ),
        );
      }
    }
  }

  Future<void> toggleCompleted(TaskData task, bool isDone) async {
    if (task.id == null) return;

    final success = await SupabaseService.setTaskCompleted(task.id!, isDone);
    if (success) {
      final refreshed = await SupabaseService.fetchTasks();
      if (mounted) {
        setState(() => tasks = refreshed);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isDone
                  ? 'Tugas ditandai selesai.'
                  : 'Tugas ditandai belum selesai.',
            ),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengubah status tugas. Coba lagi.'),
          ),
        );
      }
    }
  }

  Future<void> _showTaskPopupMenu(
    BuildContext anchorContext,
    TaskData item,
  ) async {
    final RenderBox? box = anchorContext.findRenderObject() as RenderBox?;
    final Offset position = box != null
        ? box.localToGlobal(Offset.zero)
        : Offset.zero;
    final Size size = box != null ? box.size : Size.zero;
    final result = await showMenu<String>(
      context: anchorContext,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(
          position.dx + size.width - 160,
          position.dy + 10,
          160,
          80,
        ),
        Offset.zero &
            View.of(anchorContext).physicalSize /
                View.of(anchorContext).devicePixelRatio,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: const [
        PopupMenuItem(
          value: 'edit',
          height: 36,
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 16),
              SizedBox(width: 8),
              Text('Edit', style: TextStyle(fontSize: 12, color: darkText)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          height: 36,
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 16, color: Color(0xFFA64837)),
              SizedBox(width: 8),
              Text(
                'Hapus',
                style: TextStyle(fontSize: 12, color: Color(0xFFA64837)),
              ),
            ],
          ),
        ),
      ],
    );
    if (result == 'edit') {
      editTask(item);
    }
    if (result == 'delete') {
      deleteTask(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final waitingCount = tasks.where((t) => !t.isCompleted).length;
    final visible = tasks.asMap().entries.where((entry) {
      final task = entry.value;
      final isDone = task.isCompleted;
      final matchesSearch = '${task.title} ${task.course}'
          .toLowerCase()
          .contains(searchController.text.toLowerCase());
      if (!matchesSearch) return false;
      if (filter == 3) return isDone;
      if (filter == 2) return task.priority == 'Tinggi' && !isDone;
      if (filter == 1) return entry.key < 3 && !isDone;
      return true;
    }).toList();

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(19, 8, 19, 100),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tugas Kuliah',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '$waitingCount tugas menunggu',
                          style: const TextStyle(
                            fontSize: 12,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _CircleButton(
                    icon: searching ? Icons.close : Icons.search,
                    onTap: () => setState(() {
                      searching = !searching;
                      searchController.clear();
                    }),
                  ),
                ],
              ),
              if (searching) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Cari nama tugas atau mata kuliah',
                    prefixIcon: const Icon(Icons.search, color: green),
                    filled: true,
                    fillColor: cardWhite,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    filters.length,
                    (index) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: GestureDetector(
                        onTap: () => setState(() => filter = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: filter == index ? green : cardWhite,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: filter == index
                                  ? green
                                  : const Color(0xFFE8EFEB),
                            ),
                          ),
                          child: Text(
                            filters[index],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: filter == index ? Colors.white : mutedText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Text(
                    'Tugas kamu',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${visible.length} tugas',
                    style: const TextStyle(fontSize: 11, color: mutedText),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (loading)
                const _LoadingState(message: 'Memuat tugas...')
              else if (loadError != null)
                _OfflineFallback(message: loadError!, onRetry: _loadData)
              else if (visible.isEmpty)
                const _EmptyState(
                  title: 'Tidak ada tugas',
                  subtitle: 'Belum ada tugas yang sesuai dengan filter ini.',
                  icon: Icons.task_alt_outlined,
                )
              else
                ...visible.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: TaskCard(
                      data: entry.value,
                      isCompleted: entry.value.isCompleted,
                      onChanged: (value) => toggleCompleted(entry.value, value),
                      onMenu: (tapCtx) =>
                          _showTaskPopupMenu(tapCtx, entry.value),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: addTask,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah tugas'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: const BorderSide(color: Color(0xFFB8CFC1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: 22,
            child: FloatingActionButton(
              onPressed: addTask,
              backgroundColor: green,
              elevation: 5,
              child: const Icon(Icons.add, color: Colors.white, size: 25),
            ),
          ),
        ],
      ),
    );
  }
}

class FinancePage extends StatefulWidget {
  const FinancePage({super.key});

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  int section = 0;
  int transactionFilter = 0;
  final searchController = TextEditingController();
  List<TransactionData> transactions = [];
  List<BudgetData> budgets = [];
  bool loading = true;
  String? loadError;
  StreamSubscription<List<TransactionData>>? _transactionSub;

  @override
  void initState() {
    super.initState();
    _transactionSub = SupabaseService.transactionsStream.listen((
      fetchedTransactions,
    ) {
      if (mounted) setState(() => transactions = fetchedTransactions);
    });
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => loading = true);
    final fetchedTransactions = await SupabaseService.fetchTransactions();
    final fetchedBudgets = await SupabaseService.fetchBudgets();
    if (mounted) {
      setState(() {
        transactions = fetchedTransactions;
        budgets = fetchedBudgets;
        loading = false;
        loadError = SupabaseService.lastError;
      });
    }
  }

  int _parseAmount(String amount) =>
      int.tryParse(amount.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  String _formatRupiahValue(int amount) {
    if (amount == 0) return '0';
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  String _formatMonthYear(DateTime date) {
    const months = {
      1: 'Januari',
      2: 'Februari',
      3: 'Maret',
      4: 'April',
      5: 'Mei',
      6: 'Juni',
      7: 'Juli',
      8: 'Agustus',
      9: 'September',
      10: 'Oktober',
      11: 'November',
      12: 'Desember',
    };
    return '${months[date.month] ?? ''} ${date.year}';
  }

  Color _parseColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value == null ? green : Color(value);
  }

  String _formatShortDate(DateTime date) {
    const months = {
      1: 'Jan',
      2: 'Feb',
      3: 'Mar',
      4: 'Apr',
      5: 'Mei',
      6: 'Jun',
      7: 'Jul',
      8: 'Agu',
      9: 'Sep',
      10: 'Okt',
      11: 'Nov',
      12: 'Des',
    };
    return '${date.day} ${months[date.month] ?? ''} ${date.year}';
  }

  @override
  void dispose() {
    _transactionSub?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _showBudgetDialog({BudgetData? initial}) async {
    final categoryController = TextEditingController(
      text: initial?.category ?? '',
    );
    final amountController = TextEditingController(
      text: initial?.amount.toString() ?? '',
    );
    final colorController = TextEditingController(
      text: initial?.color ?? '#2D6A4F',
    );
    String? error;

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            initial == null ? 'Tambah Anggaran' : 'Edit Anggaran',
            style: const TextStyle(
              color: darkText,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: categoryController,
                decoration: const InputDecoration(labelText: 'Kategori'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah Anggaran (Rp)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: colorController,
                decoration: const InputDecoration(
                  labelText: 'Warna (Hex: #RRGGBB)',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFA64837),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final category = categoryController.text.trim();
                final amount = int.tryParse(amountController.text);
                final color = colorController.text.trim();
                if (category.isEmpty ||
                    amount == null ||
                    amount <= 0 ||
                    !color.startsWith('#')) {
                  setDialogState(() => error = 'Data tidak valid.');
                  return;
                }
                if (initial == null) {
                  await SupabaseService.addBudget(
                    BudgetData(
                      category: category,
                      amount: amount,
                      color: color,
                    ),
                  );
                } else {
                  await SupabaseService.updateBudget(
                    BudgetData(
                      id: initial.id,
                      category: category,
                      amount: amount,
                      color: color,
                    ),
                  );
                }
                final refreshed = await SupabaseService.fetchBudgets();
                if (mounted) setState(() => budgets = refreshed);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(backgroundColor: green),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatRupiah(int amount) {
    if (amount == 0) return '0';
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  String _formatToday() {
    const months = {
      1: 'Jan',
      2: 'Feb',
      3: 'Mar',
      4: 'Apr',
      5: 'Mei',
      6: 'Jun',
      7: 'Jul',
      8: 'Agu',
      9: 'Sep',
      10: 'Okt',
      11: 'Nov',
      12: 'Des',
    };
    final now = DateTime.now();
    return '${now.day} ${months[now.month] ?? ''} ${now.year}';
  }

  List<String> _categoryOptions() {
    const defaults = ['Makanan', 'Transportasi', 'Belanja', 'Lainnya'];
    final categories = budgets.map((b) => b.category).toList();
    for (final d in defaults) {
      if (!categories.contains(d)) categories.add(d);
    }
    return categories;
  }

  Future<TransactionData?> _showTransactionDialog({
    TransactionData? initial,
  }) async {
    final titleController = TextEditingController(text: initial?.title ?? '');
    final rawAmount = initial == null
        ? ''
        : (initial.amount.replaceAll(RegExp(r'[^0-9]'), ''));
    final amountController = TextEditingController(text: rawAmount);
    bool isIncome = initial?.isIncome ?? false;
    String category = initial?.category ?? 'Lainnya';
    String? error;
    File? receiptFile;
    Uint8List? receiptBytes;
    String? finalReceiptUrl = initial?.receiptUrl;
    final picker = ImagePicker();
    bool isProcessingReceipt = false;
    String? aiProcessingMsg;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.92,
          ),
          decoration: BoxDecoration(
            color: cardWhite,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: softBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        initial == null ? 'Tambah Transaksi' : 'Edit Transaksi',
                        style: const TextStyle(
                          color: darkText,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: mutedText),
                        onPressed: () => Navigator.pop(dialogContext, false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: titleController,
                    style: const TextStyle(color: darkText),
                    decoration: InputDecoration(
                      labelText: 'Nama transaksi',
                      hintText: 'Contoh: Makan siang',
                      labelStyle: const TextStyle(color: mutedText),
                      filled: true,
                      fillColor: pageBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: darkText),
                    decoration: InputDecoration(
                      labelText: 'Nominal (Rp)',
                      hintText: '25000',
                      labelStyle: const TextStyle(color: mutedText),
                      filled: true,
                      fillColor: pageBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: isIncome ? 'Pemasukan' : 'Pengeluaran',
                    decoration: InputDecoration(
                      labelText: 'Jenis transaksi',
                      filled: true,
                      fillColor: pageBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Pengeluaran',
                        child: Text('Pengeluaran'),
                      ),
                      DropdownMenuItem(
                        value: 'Pemasukan',
                        child: Text('Pemasukan'),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() {
                      if (v == 'Pemasukan')
                        isIncome = true;
                      else
                        isIncome = false;
                    }),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      filled: true,
                      fillColor: pageBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _categoryOptions()
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) =>
                        setDialogState(() => category = v ?? 'Lainnya'),
                  ),
                  const SizedBox(height: 18),
                  // Foto bukti (opsional)
                  Row(
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        size: 18,
                        color: mutedText,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Foto bukti (opsional)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: darkText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Preview container
                  GestureDetector(
                    onTap: () {
                      if (receiptBytes == null && receiptFile == null) return;
                      final imageWidget = receiptBytes != null
                          ? Image.memory(
                              receiptBytes!,
                              fit: BoxFit.contain,
                              width: double.infinity,
                              height: double.infinity,
                            )
                          : Image.file(
                              receiptFile!,
                              fit: BoxFit.contain,
                              width: double.infinity,
                              height: double.infinity,
                            );
                      showDialog(
                        context: dialogContext,
                        barrierDismissible: true,
                        barrierColor: Colors.black87,
                        builder: (_) => Dialog(
                          backgroundColor: Colors.transparent,
                          insetPadding: const EdgeInsets.all(20),
                          child: Stack(
                            children: [
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: imageWidget,
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: IconButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F7F6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: softBorder, width: 1.2),
                      ),
                      child: receiptBytes != null
                          ? Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  receiptBytes!,
                                  fit: BoxFit.contain,
                                  width: double.infinity,
                                  height: 150,
                                  errorBuilder: (context, err, stack) =>
                                      const Center(
                                        child: Icon(
                                          Icons.error_outline,
                                          color: mutedText,
                                        ),
                                      ),
                                ),
                              ),
                            )
                          : receiptFile != null
                          ? Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  receiptFile!,
                                  fit: BoxFit.contain,
                                  width: double.infinity,
                                  height: 150,
                                  errorBuilder: (context, err, stack) =>
                                      const Center(
                                        child: Icon(
                                          Icons.error_outline,
                                          color: mutedText,
                                        ),
                                      ),
                                ),
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.image_outlined,
                                  size: 36,
                                  color: mutedText,
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Klik untuk melihat struk penuh',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: mutedText,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            if (isProcessingReceipt) return;
                            try {
                              final picked = await picker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 1280,
                                imageQuality: 75,
                              );
                              if (picked != null) {
                                final bytes = await picked.readAsBytes();
                                if (dialogContext.mounted) {
                                  setDialogState(() {
                                    receiptBytes = bytes;
                                    receiptFile = File(picked.path);
                                    isProcessingReceipt = true;
                                    aiProcessingMsg =
                                        'AI sedang membaca struk...';
                                  });
                                }

                                final result =
                                    await GroqVisionService.extractTransactionFromReceipt(
                                      File(picked.path),
                                      apiKey: groqApiKey,
                                      categoryOptions: _categoryOptions(),
                                    );
                                if (dialogContext.mounted) {
                                  setDialogState(() {
                                    if (result != null) {
                                      if (result.containsKey('title')) {
                                        titleController.text = result['title']
                                            .toString();
                                      }
                                      if (result.containsKey('amount')) {
                                        final amt = double.tryParse(
                                          result['amount'].toString(),
                                        );
                                        if (amt != null)
                                          amountController.text = amt
                                              .toInt()
                                              .toString();
                                      }
                                      if (result.containsKey('category')) {
                                        final rawCategory = result['category']
                                            .toString()
                                            .trim();
                                        final opts = _categoryOptions();
                                        category = opts.firstWhere(
                                          (o) =>
                                              o.toLowerCase() ==
                                              rawCategory.toLowerCase(),
                                          orElse: () {
                                            for (final o in opts) {
                                              final ol = o.toLowerCase(),
                                                  rl = rawCategory
                                                      .toLowerCase();
                                              if (ol.contains(rl) ||
                                                  rl.contains(ol))
                                                return o;
                                            }
                                            return 'Lainnya';
                                          },
                                        );
                                      }
                                      // Set isIncome berdasarkan kategori hasil AI
                                      // Semua kategori default adalah pengeluaran
                                      isIncome = false;

                                      aiProcessingMsg = 'Auto-fill berhasil!';
                                    } else {
                                      aiProcessingMsg = 'AI tidak bisa membaca struk. (Pilihan manual)';
                                    }
                                    isProcessingReceipt = false;
                                  });
                                }
                              }
                            } catch (e) {
                              scheduleMicrotask(() {
                                if (dialogContext.mounted) {
                                  setDialogState(() {
                                    isProcessingReceipt = false;
                                    error = 'Gagal memilih foto dari galeri.';
                                  });
                                }
                              });
                            }
                          },
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Galeri',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: green,
                            side: const BorderSide(color: Color(0xFFB8CFC1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            if (isProcessingReceipt) return;
                            try {
                              final picked = await picker.pickImage(
                                source: ImageSource.camera,
                                maxWidth: 1280,
                                imageQuality: 75,
                              );
                              if (picked != null) {
                                final bytes = await picked.readAsBytes();
                                scheduleMicrotask(() {
                                  if (dialogContext.mounted) {
                                    setDialogState(() {
                                      receiptBytes = bytes;
                                      receiptFile = File(picked.path);
                                      isProcessingReceipt = true;
                                      aiProcessingMsg =
                                          'AI sedang membaca struk...';
                                    });
                                  }
                                });

                                final result =
                                    await GroqVisionService.extractTransactionFromReceipt(
                                      File(picked.path),
                                      apiKey: groqApiKey,
                                      categoryOptions: _categoryOptions(),
                                    );
                                scheduleMicrotask(() {
                                  if (dialogContext.mounted) {
                                    setDialogState(() {
                                      if (result != null) {
                                        if (result.containsKey('title') &&
                                            titleController.text.isEmpty)
                                          titleController.text = result['title']
                                              .toString();
                                        if (result.containsKey('amount') &&
                                            amountController.text.isEmpty) {
                                          final amt = double.tryParse(
                                            result['amount'].toString(),
                                          );
                                          if (amt != null)
                                            amountController.text = amt
                                                .toInt()
                                                .toString();
                                        }
                                        if (result.containsKey('category')) {
                                          final rawCategory = result['category']
                                              .toString()
                                              .trim();
                                          final opts = _categoryOptions();
                                          category = opts.firstWhere(
                                            (o) =>
                                                o.toLowerCase() ==
                                                rawCategory.toLowerCase(),
                                            orElse: () {
                                              for (final o in opts) {
                                                final ol = o.toLowerCase(),
                                                    rl = rawCategory
                                                        .toLowerCase();
                                                if (ol.contains(rl) ||
                                                    rl.contains(ol))
                                                  return o;
                                              }
                                              return 'Lainnya';
                                            },
                                          );
                                        }
                                        aiProcessingMsg = 'Auto-fill berhasil!';
                                      } else {
                                        aiProcessingMsg = 'AI tidak bisa membaca struk. (Pilihan manual)';
                                      }
                                      isProcessingReceipt = false;
                                    });
                                  }
                                });
                              }
                            } catch (e) {
                              scheduleMicrotask(() {
                                if (dialogContext.mounted) {
                                  setDialogState(() {
                                    isProcessingReceipt = false;
                                    error =
                                        'Gagal mengambil foto dengan kamera.';
                                  });
                                }
                              });
                            }
                          },
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Kamera',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: green,
                            side: const BorderSide(color: Color(0xFFB8CFC1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                      if (receiptFile != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                setDialogState(() => receiptFile = null),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Hapus'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFA64837),
                              side: const BorderSide(color: Color(0xFFA64837)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (aiProcessingMsg != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isProcessingReceipt)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        Text(
                          aiProcessingMsg!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFA64837),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: mutedText,
                            side: const BorderSide(color: softBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final titleValue = titleController.text.trim();
                            final rawValue = amountController.text
                                .replaceAll('.', '')
                                .replaceAll(',', '')
                                .trim();
                            final amount = int.tryParse(rawValue);
                            if (titleValue.isEmpty) {
                              setDialogState(
                                () => error =
                                    'Nama transaksi tidak boleh kosong.',
                              );
                              return;
                            }
                            if (amount == null || amount <= 0) {
                              setDialogState(
                                () =>
                                    error = 'Nominal harus angka lebih dari 0.',
                              );
                              return;
                            }
                            setDialogState(() => error = null);

                            String? receiptUrl;
                            if (receiptFile != null) {
                              setDialogState(
                                () => error = 'Mengunggah foto bukti...',
                              );
                              try {
                                final fileName = receiptFile!.path
                                    .split('/')
                                    .last;
                                final bytes = await receiptFile!.readAsBytes();
                                receiptUrl =
                                    await SupabaseService.uploadReceipt(
                                      fileName,
                                      bytes,
                                    );
                              } catch (e) {
                                receiptUrl = null;
                                print('Receipt upload error: $e');
                              }
                              if (!dialogContext.mounted) return;
                              if (receiptUrl == null) {
                                setDialogState(
                                  () => error =
                                      'Gagal mengunggah foto bukti. Coba lagi.',
                                );
                                return;
                              }
                              // Delete old receipt if editing
                              if (initial?.receiptUrl != null) {
                                await SupabaseService.deleteReceipt(
                                  initial!.receiptUrl!,
                                );
                                if (!dialogContext.mounted) return;
                              }
                            }
                            finalReceiptUrl = receiptUrl ?? initial?.receiptUrl;
                            setDialogState(() => error = null);
                            Navigator.pop(dialogContext, true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text('Simpan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true) {
      final rawValue = amountController.text
          .replaceAll('.', '')
          .replaceAll(',', '')
          .trim();
      final amount = int.tryParse(rawValue)!;
      final formatted = '${isIncome ? '+' : '−'} Rp ${_formatRupiah(amount)}';
      return TransactionData(
        titleController.text.trim(),
        initial?.date ?? _formatToday(),
        formatted,
        isIncome,
        isIncome ? Icons.payments_outlined : Icons.receipt_long_outlined,
        id: initial?.id,
        category: category,
        receiptUrl: finalReceiptUrl,
      );
    }
    return null;
  }

  Future<void> addTransaction() async {
    final result = await _showTransactionDialog();
    if (result != null && mounted) {
      await SupabaseService.addTransaction(result);
      final refreshed = await SupabaseService.fetchTransactions();
      if (mounted) setState(() => transactions = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi berhasil ditambahkan.')),
        );
    }
  }

  Future<void> editTransaction(TransactionData item) async {
    final result = await _showTransactionDialog(initial: item);
    if (result != null && mounted) {
      await SupabaseService.updateTransaction(result);
      final refreshed = await SupabaseService.fetchTransactions();
      if (mounted) setState(() => transactions = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi berhasil diperbarui.')),
        );
    }
  }

  Future<void> deleteTransaction(TransactionData item) async {
    if (item.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Hapus transaksi',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus "${item.title}"? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFA64837),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SupabaseService.deleteTransaction(item.id!);
      final refreshed = await SupabaseService.fetchTransactions();
      if (mounted) setState(() => transactions = refreshed);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi berhasil dihapus.')),
        );
    }
  }

  void showTransaction(TransactionData item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Transaksi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: CircleAvatar(
                radius: 27,
                backgroundColor: item.isIncome
                    ? lightGreen
                    : const Color(0xFFFDEEE9),
                child: Icon(
                  item.icon,
                  color: item.isIncome ? green : const Color(0xFFA64837),
                  size: 25,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                item.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: darkText,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                item.amount,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: item.isIncome ? green : const Color(0xFFA64837),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                item.date,
                style: const TextStyle(fontSize: 12, color: mutedText),
              ),
            ),
            if (item.receiptUrl != null && item.receiptUrl!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    const Text(
                      'Foto bukti',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () =>
                          _showFullScreenImage(context, item.receiptUrl!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          item.receiptUrl!,
                          width: 200,
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  color: pageBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.image_outlined,
                                  size: 40,
                                  color: mutedText,
                                ),
                              ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () =>
                          _showFullScreenImage(context, item.receiptUrl!),
                      child: const Text(
                        'Lihat penuh',
                        style: TextStyle(fontSize: 12, color: green),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      editTransaction(item);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: green,
                      side: const BorderSide(color: Color(0xFFB8CFC1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      deleteTransaction(item);
                    },
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Hapus'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFA64837),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Text(
                      'Gagal memuat gambar',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    final totalIncome = transactions
        .where((item) => item.isIncome)
        .fold<int>(0, (sum, item) => sum + _parseAmount(item.amount));
    final totalExpense = transactions
        .where((item) => !item.isIncome)
        .fold<int>(0, (sum, item) => sum + _parseAmount(item.amount));
    final balance = totalIncome - totalExpense;

    // Breakdown by category (expenses only)
    final expenseByCategory = <String, int>{};
    for (final tx in transactions.where((t) => !t.isIncome)) {
      final cat = tx.category;
      expenseByCategory[cat] =
          (expenseByCategory[cat] ?? 0) + _parseAmount(tx.amount);
    }
    final budgetMap = {for (final b in budgets) b.category: b};
    final breakdownCategories = <String>[
      ...budgetMap.keys,
      for (final c in expenseByCategory.keys)
        if (!budgetMap.containsKey(c)) c,
    ];
    final totalBudget = budgets.fold<int>(0, (sum, b) => sum + b.amount);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(19, 8, 19, 90),
            children: [
              const Text(
                'Keuangan',
                style: TextStyle(
                  fontSize: 22,
                  height: 1.15,
                  letterSpacing: -.35,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _formatMonthYear(today),
                style: const TextStyle(fontSize: 12, color: mutedText),
              ),
              const SizedBox(height: 18),
              _FinanceSummaryCard(
                totalIncome: totalIncome,
                totalExpense: totalExpense,
                balance: balance,
              ),
              if (section == 0)
                ..._buildTransactionSection()
              else if (section == 1)
                ..._buildStatistikSection(
                  totalIncome,
                  totalExpense,
                  breakdownCategories,
                  expenseByCategory,
                  budgetMap,
                )
              else
                ..._buildAnggaranSection(budgets, totalBudget, totalExpense),
            ],
          ),
          // Floating pill-shaped bottom navigation
          Positioned(
            left: 19,
            right: 19,
            bottom: 16,
            child: Container(
              height: 56,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: cardWhite,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1B2E25).withValues(alpha: .08),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(3, (index) {
                  const labels = ['Transaksi', 'Statistik', 'Anggaran'];
                  const icons = [
                    Icons.receipt_long_outlined,
                    Icons.pie_chart_outline,
                    Icons.bar_chart_rounded,
                  ];
                  final active = section == index;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => section = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: active ? lightGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[index],
                              size: 20,
                              color: active ? green : mutedText,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              labels[index],
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: active ? green : mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (section == 0)
            Positioned(
              right: 20,
              bottom: 85,
              child: FloatingActionButton(
                onPressed: addTransaction,
                backgroundColor: green,
                elevation: 5,
                child: const Icon(Icons.add, color: Colors.white, size: 25),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildTransactionSection() {
    final filtered = transactions.where((item) {
      final matchesType =
          transactionFilter == 0 ||
          (transactionFilter == 1 && item.isIncome) ||
          (transactionFilter == 2 && !item.isIncome);
      return matchesType &&
          item.title.toLowerCase().contains(
            searchController.text.toLowerCase(),
          );
    }).toList();

    final todayStr = _formatShortDate(DateTime.now());
    final yesterdayStr = _formatShortDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    return [
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari transaksi...',
                hintStyle: const TextStyle(fontSize: 12, color: mutedText),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 18,
                  color: mutedText,
                ),
                filled: true,
                fillColor: cardWhite,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _CircleButton(
            icon: Icons.tune,
            onTap: () => showModalBottomSheet(
              context: context,
              backgroundColor: cardWhite,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              builder: (context) => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filter transaksi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Pilih jenis transaksi melalui filter Masuk atau Keluar pada halaman utama.',
                      style: TextStyle(fontSize: 13, color: mutedText),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        setState(() => transactionFilter = 0);
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'Reset filter',
                        style: TextStyle(color: green),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: List.generate(3, (index) {
          const labels = ['Semua', 'Masuk', 'Keluar'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => transactionFilter = index),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: transactionFilter == index ? green : cardWhite,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  labels[index],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: transactionFilter == index
                        ? Colors.white
                        : mutedText,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          const Text(
            'Transaksi terbaru',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() {
              transactionFilter = 0;
              searchController.clear();
            }),
            child: const Text(
              'Lihat semua',
              style: TextStyle(
                fontSize: 11,
                color: green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (loading)
        const _LoadingState(message: 'Memuat transaksi...')
      else if (loadError != null)
        _OfflineFallback(message: loadError!, onRetry: _loadData)
      else if (filtered.isEmpty)
        const _EmptyState(
          title: 'Transaksi tidak ditemukan',
          subtitle: 'Coba ubah kata pencarian atau filter transaksi.',
          icon: Icons.search_off_outlined,
        )
      else ...[
        for (final group in <String>['Hari Ini', 'Kemarin', 'Lainnya'])
          if (filtered.any(
            (item) => group == 'Hari Ini'
                ? item.date == todayStr
                : group == 'Kemarin'
                ? item.date == yesterdayStr
                : item.date != todayStr && item.date != yesterdayStr,
          )) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 2),
              child: Text(
                group,
                style: const TextStyle(fontSize: 11, color: mutedText),
              ),
            ),
            ...filtered
                .where(
                  (item) => group == 'Hari Ini'
                      ? item.date == todayStr
                      : group == 'Kemarin'
                      ? item.date == yesterdayStr
                      : item.date != todayStr && item.date != yesterdayStr,
                )
                .map(
                  (item) => InkWell(
                    onTap: () => showTransaction(item),
                    borderRadius: BorderRadius.circular(16),
                    child: TransactionTile(data: item),
                  ),
                ),
          ],
      ],
    ];
  }

  List<Widget> _buildStatistikSection(
    int totalIncome,
    int totalExpense,
    List<String> breakdownCategories,
    Map<String, int> expenseByCategory,
    Map<String, BudgetData> budgetMap,
  ) => [
    const SizedBox(height: 20),
    const Text(
      'Ringkasan pengeluaran',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: darkText,
      ),
    ),
    const SizedBox(height: 12),
    if (breakdownCategories.isEmpty)
      const _EmptyState(
        title: 'Belum ada pengeluaran',
        subtitle:
            'Tambahkan transaksi pengeluaran untuk melihat rincian kategori.',
        icon: Icons.pie_chart_outline,
      )
    else ...[
      ...breakdownCategories.map((cat) {
        final spent = expenseByCategory[cat] ?? 0;
        final pct = totalExpense > 0 ? (spent / totalExpense) : 0.0;
        final color = _parseColor(budgetMap[cat]?.color ?? '#2D6A4F');
        return _FinanceBreakdownCard(
          title: cat,
          amount: _formatRupiahValue(spent),
          percent: pct,
          color: color,
        );
      }),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: cardWhite,
          border: Border.all(color: softBorder.withValues(alpha: .7)),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B2E25).withValues(alpha: .025),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.insights_outlined, color: green, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Pengeluaran bulan ini sebesar Rp ${_formatRupiahValue(totalExpense)} dari total pemasukan Rp ${_formatRupiahValue(totalIncome)}.',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: mutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  ];

  List<Widget> _buildAnggaranSection(
    List<BudgetData> budgets,
    int totalBudget,
    int totalExpense,
  ) => [
    const SizedBox(height: 20),
    Row(
      children: [
        const Expanded(
          child: Text(
            'Anggaran bulanan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
        ),
        InkWell(
          onTap: () => _showBudgetDialog(),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: const Icon(Icons.add, color: green, size: 22),
          ),
        ),
      ],
    ),
    const SizedBox(height: 12),
    if (budgets.isEmpty)
      const _EmptyState(
        title: 'Belum ada anggaran',
        subtitle: 'Tambahkan kategori anggaran bulanan untuk mengelola pengeluaranmu.',
        icon: Icons.savings_outlined,
      )
    else ...[
      ...budgets.map((budget) {
        final total = totalBudget > 0 ? (budget.amount / totalBudget) : 0.0;
        return _FinanceBreakdownCard(
          title: budget.category,
          amount: _formatRupiahValue(budget.amount),
          percent: total,
          color: _parseColor(budget.color),
          trailing: InkWell(
            onTap: () => _showBudgetDialog(initial: budget),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.edit, size: 16, color: mutedText),
            ),
          ),
        );
      }),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: cardWhite,
          border: Border.all(color: softBorder.withValues(alpha: .7)),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B2E25).withValues(alpha: .025),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total anggaran',
              style: TextStyle(fontSize: 11, color: mutedText),
            ),
            const SizedBox(height: 5),
            Text(
              'Rp ${_formatRupiahValue(totalBudget)}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Rp ${_formatRupiahValue(totalExpense)} telah digunakan dari total',
              style: const TextStyle(fontSize: 10, color: mutedText),
            ),
          ],
        ),
      ),
    ],
  ];
}

class _FinanceBreakdownCard extends StatelessWidget {
  final String title, amount;
  final double percent;
  final Color color;
  final Widget? trailing;
  const _FinanceBreakdownCard({
    required this.title,
    required this.amount,
    required this.percent,
    required this.color,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: cardWhite,
      border: Border.all(color: softBorder.withValues(alpha: .7)),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1B2E25).withValues(alpha: .025),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: darkText,
                ),
              ),
            ),
            Text(
              amount,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
        const SizedBox(height: 11),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 7,
            backgroundColor: const Color(0xFFE8F0EB),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    ),
  );
}

class _FinanceSummaryCard extends StatelessWidget {
  final int totalIncome, totalExpense, balance;
  const _FinanceSummaryCard({
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
  });

  String _fmt(int v) => 'Rp ${_rupiah(v)}';
  static String _rupiah(int value) {
    if (value == 0) return '0';
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 153,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF245D46), Color(0xFF377653)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: .16),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL SALDO',
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFFDDF3E8),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _fmt(balance),
            style: const TextStyle(
              fontSize: 25,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(color: Colors.white24, height: 25),
          Row(
            children: [
              const Icon(
                Icons.arrow_downward,
                color: Color(0xFFDDF3E8),
                size: 17,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AmountLabel(
                  label: 'Pemasukan',
                  amount: _fmt(totalIncome),
                ),
              ),
              const Icon(
                Icons.arrow_upward,
                color: Color(0xFFDDF3E8),
                size: 17,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AmountLabel(
                  label: 'Pengeluaran',
                  amount: _fmt(totalExpense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmountLabel extends StatelessWidget {
  final String label, amount;
  const _AmountLabel({required this.label, required this.amount});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFFDDF3E8)),
      ),
      const SizedBox(height: 3),
      Text(
        amount,
        style: const TextStyle(
          fontSize: 13,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _TimelineClass extends StatelessWidget {
  final ClassData item;
  final void Function(BuildContext) onMenu;
  const _TimelineClass({required this.item, required this.onMenu});

  @override
  Widget build(BuildContext context) => Builder(
    builder: (tapContext) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.start,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.end,
                    style: const TextStyle(fontSize: 10, color: mutedText),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 10,
              child: Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFF457B9D),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF457B9D).withValues(alpha: .18),
                          blurRadius: 0,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFC7DDE8)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: softBorder.withValues(alpha: .65)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1B2E25).withValues(alpha: .045),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: darkText,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(32),
                          onTap: () => onMenu(tapContext),
                          child: const Icon(Icons.more_vert, color: mutedText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: mutedText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.room,
                            style: const TextStyle(
                              fontSize: 11,
                              color: mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 15,
                          color: mutedText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.lecturer,
                            style: const TextStyle(
                              fontSize: 11,
                              color: mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        _SmallAction(
                          icon: Icons.sticky_note_2_outlined,
                          label: 'Catatan',
                        ),
                        _SmallAction(icon: Icons.link, label: 'Link Drive'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SmallAction extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SmallAction({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: pageBg,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: green),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: green,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class TaskCard extends StatelessWidget {
  final TaskData data;
  final bool isCompleted;
  final ValueChanged<bool> onChanged;
  final void Function(BuildContext) onMenu;
  const TaskCard({
    super.key,
    required this.data,
    required this.isCompleted,
    required this.onChanged,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final Color priorityBg = data.priority == 'Tinggi'
        ? const Color(0xFFFDEEE9)
        : data.priority == 'Sedang'
        ? const Color(0xFFFDF6E3)
        : lightGreen;
    final Color priorityFg = data.priority == 'Tinggi'
        ? const Color(0xFFA64837)
        : data.priority == 'Sedang'
        ? const Color(0xFF785407)
        : green;

    return Builder(
      builder: (tapContext) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 11),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF0F4F1)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B2E25).withValues(alpha: .035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  onTap: () => onChanged(!isCompleted),
                  borderRadius: BorderRadius.circular(7),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isCompleted ? green : Colors.white,
                      border: Border.all(
                        color: isCompleted ? green : const Color(0xFFC8D7CE),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isCompleted ? mutedText : darkText,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 52),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: priorityBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    data.priority,
                    style: TextStyle(
                      fontSize: 10,
                      color: priorityFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(32),
                  onTap: () => onMenu(tapContext),
                  child: const Icon(Icons.more_vert, color: mutedText),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1F6),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    data.course,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF386783),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: mutedText,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      data.deadline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: mutedText),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final TransactionData data;
  const TransactionTile({super.key, required this.data});
  @override
  Widget build(BuildContext context) => Container(
    height: 62,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: cardWhite,
      border: Border.all(color: softBorder.withValues(alpha: .7)),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1B2E25).withValues(alpha: .035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        data.receiptUrl != null && data.receiptUrl!.isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  data.receiptUrl!,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: data.isIncome
                          ? lightGreen
                          : const Color(0xFFFDEEE9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      data.icon,
                      size: 20,
                      color: data.isIncome ? green : const Color(0xFFA64837),
                    ),
                  ),
                ),
              )
            : Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.isIncome ? lightGreen : const Color(0xFFFDEEE9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  data.icon,
                  size: 20,
                  color: data.isIncome ? green : const Color(0xFFA64837),
                ),
              ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                data.date,
                style: const TextStyle(fontSize: 10, color: mutedText),
              ),
            ],
          ),
        ),
        Flexible(
          child: Text(
            data.amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: data.isIncome ? green : const Color(0xFFA64837),
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.more_horiz, size: 17, color: mutedText),
      ],
    ),
  );
}

class _HomeSkeletonLoader extends StatefulWidget {
  const _HomeSkeletonLoader();

  @override
  State<_HomeSkeletonLoader> createState() => _HomeSkeletonLoaderState();
}

class _HomeSkeletonLoaderState extends State<_HomeSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;
  late final Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
      lowerBound: -1.0,
      upperBound: 2.0,
    )..repeat();

    _shimmerAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  Widget _shimmerBox(double height, double width, {double radius = 12}) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, _) {
        final pos = _shimmerController.value;
        return Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(pos - 0.5, 0.0),
              end: Alignment(pos + 0.5, 0.0),
              colors: [
                softBorder.withValues(alpha: 0.4),
                softBorder.withValues(alpha: 0.7),
                softBorder.withValues(alpha: 0.4),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _shimmerBox(154, double.infinity, radius: 24),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [_shimmerBox(20, 120), _shimmerBox(14, 60)],
        ),
        const SizedBox(height: 12),
        _shimmerBox(106, double.infinity, radius: 18),
        const SizedBox(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [_shimmerBox(20, 120), _shimmerBox(14, 60)],
        ),
        const SizedBox(height: 12),
        _shimmerBox(80, double.infinity, radius: 17),
        const SizedBox(height: 10),
        _shimmerBox(80, double.infinity, radius: 17),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  final String message;
  const _LoadingState({this.message = 'Memuat data...'});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE8EFEB)),
    ),
    child: Column(
      children: [
        const SizedBox(
          height: 34,
          width: 34,
          child: CircularProgressIndicator(strokeWidth: 3, color: green),
        ),
        const SizedBox(height: 16),
        Text(message, style: const TextStyle(fontSize: 12, color: mutedText)),
      ],
    ),
  );
}

class _OfflineFallback extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _OfflineFallback({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFFDEEE9)),
    ),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 34,
          backgroundColor: Color(0xFFFDEEE9),
          child: Icon(
            Icons.wifi_off_rounded,
            size: 30,
            color: Color(0xFFA64837),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Tidak bisa memuat data',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: darkText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: mutedText, height: 1.5),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: green),
          onPressed: onRetry,
          child: const Text('Coba lagi'),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: lightGreen,
          child: Icon(icon, size: 30, color: green),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: darkText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: mutedText, height: 1.5),
        ),
      ],
    ),
  );
}

class _QuickAddCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _QuickAddCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: cardWhite,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: softBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: darkText,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: cardWhite,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 20, color: darkText),
      ),
    ),
  );
}
