import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';

// ─── Design tokens from Figma ─────────────────────────────────────
const cPrimary   = Color(0xFF2D6A4F);
const cPrimaryDk = Color(0xFF1B2E25);
const cBg        = Color(0xFFF2F7F5);
const cSurface   = Color(0xFFFFFFFF);
const cText      = Color(0xFF1B2E25);
const cMuted     = Color(0xFF64746C);
const cBorder    = Color(0xFFE2EAE6);
const cSuccess   = Color(0xFF3D8B5F);
const cSuccessBg = Color(0xFFD7F2E1);
const cAmber     = Color(0xFFA66B0F);
const cAmberBg   = Color(0xFFFDF1D9);
const cRed       = Color(0xFFE05252);
const cRedBg     = Color(0xFFFBDFDF);
const cBlue      = Color(0xFF3E6B8F);
const cBlueBg    = Color(0xFFE5F0FA);
const cSoft      = Color(0xFFF6FAF8);
const cShadow    = Color(0x0A1B2E25);

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Companion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cBg,
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: cPrimary,
          onPrimary: cSurface,
          secondary: cPrimary,
          onSecondary: cSurface,
          surface: cSurface,
          onSurface: cText,
          surfaceTint: cSoft,
          onSurfaceVariant: cMuted,
          error: cRed,
          onError: cSurface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
        ),
      ),
      home: const SplashWrapper(),
    );
  }
}

// ─── Splash wrapper ───────────────────────────────────────────────
class SplashWrapper extends StatefulWidget {
  const SplashWrapper({super.key});
  @override
  State<SplashWrapper> createState() => _SplashWrapperState();
}

class _SplashWrapperState extends State<SplashWrapper> {
  bool _showSplash = true;
  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashScreen(onFinished: () => setState(() => _showSplash = false));
    }
    return const RootPage();
  }
}

// ─── Root page: bottom nav ────────────────────────────────────────
class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _tab = 0;
  static const _titles = ['Beranda', 'Jadwal', 'Tugas', 'Keuangan'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cBg,
      appBar: AppBar(
        title: Text(
          _titles[_tab],
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: cText),
        ),
        actions: [
          if (_tab == 0)
            _CircleIcon(icon: Icons.notifications_none, onTap: () {}),
          if (_tab == 2)
            _CircleIcon(icon: Icons.search, onTap: () {}),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [HomePage(), SchedulePage(), TasksPage(), FinancePage()],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        backgroundColor: cSurface,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: cPrimary,
        unselectedItemColor: cMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), label: 'Jadwal'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment_outlined), label: 'Tugas'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Keuangan'),
        ],
      ),
      floatingActionButton: (_tab == 1 || _tab == 2)
          ? FloatingActionButton.extended(
              onPressed: () {},
              backgroundColor: cPrimary,
              foregroundColor: cSurface,
              icon: const Icon(Icons.add, size: 18),
              label: Text(_tab == 1 ? 'Jadwal' : 'Tugas'),
            )
          : null,
    );
  }
}

// ─── Small helpers ────────────────────────────────────────────────
Widget _CircleIcon({required IconData icon, required VoidCallback onTap}) {
  return Padding(
    padding: const EdgeInsets.all(8),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: cSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cBorder, width: 1),
        ),
        child: Icon(icon, size: 18, color: cText),
      ),
    ),
  );
}

Widget _SectionHeader(String title, {String? action, VoidCallback? onAction}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: cText)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action,
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: cPrimary)),
          ),
      ],
    ),
  );
}

// ─── HOME ─────────────────────────────────────────────────────────
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Halo, Ahmad',
                      style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: cText)),
                  const SizedBox(height: 4),
                  Text('Senin, 28 Des 2026',
                      style: GoogleFonts.inter(fontSize: 13, color: cMuted)),
                ],
              ),
              _CircleIcon(icon: Icons.person_outline, onTap: () {}),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _GreetingCard(),
        const SizedBox(height: 16),
        _ScheduleCard(),
        const SizedBox(height: 16),
        _FinanceCard(),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _GreetingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder, width: 1),
        boxShadow: [BoxShadow(color: cShadow, blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text('Ringkasan Hari Ini',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cText)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _GreetingStat(value: '3', label: 'Kelas', icon: Icons.school_outlined, color: cBlue, bg: cBlueBg),
                const SizedBox(width: 8),
                _GreetingStat(value: '5', label: 'Tugas', icon: Icons.assignment_outlined, color: cAmber, bg: cAmberBg),
                const SizedBox(width: 8),
                _GreetingStat(value: 'Rp 2.5jt', label: 'Transaksi', icon: Icons.account_balance_wallet_outlined, color: cSuccess, bg: cSuccessBg),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: _ModeButton(icon: Icons.money_outlined, label: 'Transaksi', filled: false),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeButton(icon: Icons.assignment_outlined, label: 'Tugas', filled: false),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeButton(icon: Icons.sticky_note_2_outlined, label: 'Catatan', filled: false),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeButton(icon: Icons.auto_awesome, label: 'AI', filled: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GreetingStat extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color, bg;
  const _GreetingStat({required this.value, required this.label, required this.icon, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 6),
            Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cText)),
            const SizedBox(height: 2),
            Text(label, style: GoogleFonts.inter(fontSize: 10, color: cMuted)),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  const _ModeButton({required this.icon, required this.label, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: filled ? cPrimary : cSurface,
            borderRadius: BorderRadius.circular(14),
            border: filled ? null : Border.all(color: cBorder, width: 1),
          ),
          child: Center(
            child: Icon(icon, size: 18, color: filled ? cSurface : cPrimary),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
            color: filled ? cPrimary : cMuted,
          ),
        ),
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder, width: 1),
        boxShadow: [BoxShadow(color: cShadow, blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Jadwal Hari Ini', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cText)),
                Text('3 Kelas', style: GoogleFonts.inter(fontSize: 12, color: cMuted)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _DayPill(active: true, label: 'Sen'),
                _DayPill(active: false, label: 'Sel'),
                _DayPill(active: false, label: 'Rab'),
                _DayPill(active: false, label: 'Kam'),
                _DayPill(active: false, label: 'Jum'),
                _DayPill(active: false, label: 'Sab'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ScheduleItem(time: '08:00', title: 'Pemrograman Mobile', room: 'Lab 217 · Gedung F', color: cPrimary),
          _ScheduleItem(time: '10:00', title: 'Basis Data', room: 'Ruang 301 · Gedung A', color: cPrimary),
          _ScheduleItem(time: '13:00', title: 'Kalkulus II', room: 'Ruang 205 · Gedung A', color: cPrimary),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  final bool active;
  final String label;
  const _DayPill({required this.active, required this.label});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Center(
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: active ? cPrimary : cSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: active ? cSurface : cMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  final String time, title, room;
  final Color color;
  const _ScheduleItem({required this.time, required this.title, required this.room, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(time,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  )),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cText,
                    )),
                const SizedBox(height: 2),
                Text(room, style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinanceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cPrimary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: cPrimary.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Keuangan', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cSurface)),
                Text('Desember', style: GoogleFonts.inter(fontSize: 11, color: cSurface.withValues(alpha: 0.6))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rp 850.000', style: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.w700, color: cSurface)),
                const SizedBox(height: 4),
                Text('Pengeluaran bulan ini', style: GoogleFonts.inter(fontSize: 12, color: cSurface.withValues(alpha: 0.7))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: cSurface.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FinTag(label: 'Belanja', amount: 'Rp 320.000', color: cSurface, bg: cSurface.withValues(alpha: 0.1)),
                const SizedBox(width: 8),
                _FinTag(label: 'Kuliah', amount: 'Rp 250.000', color: cSurface, bg: cSurface.withValues(alpha: 0.1)),
                const SizedBox(width: 8),
                _FinTag(label: 'Transport', amount: 'Rp 280.000', color: cSurface, bg: cSurface.withValues(alpha: 0.1)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _FinTag extends StatelessWidget {
  final String label, amount;
  final Color color, bg;
  const _FinTag({required this.label, required this.amount, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 10, color: color, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(amount, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

// ─── SCHEDULE PAGE ────────────────────────────────────────────────
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        const SizedBox(height: 8),
        _SectionHeader('Jadwal Minggu Ini', action: 'Lihat Kalender'),
        const SizedBox(height: 12),
        _ScheduleWeek(),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ScheduleWeek extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _WeekCard(day: 'Senin, 28 Des', color: cPrimary, items: [
            WeekItem(time: '08:00', title: 'Pemrograman Mobile', room: 'Lab 217', lecturer: 'Dr. Rina Wulandari'),
            WeekItem(time: '10:00', title: 'Basis Data', room: 'Ruang 301', lecturer: 'Bp. Andi Setiawan'),
            WeekItem(time: '13:00', title: 'Kalkulus II', room: 'Ruang 205', lecturer: 'Ibu Siti Fatimah'),
          ]),
          const SizedBox(height: 12),
          _WeekCard(day: 'Selasa, 29 Des', color: cBlue, items: [
            WeekItem(time: '08:00', title: 'Jaringan Komputer', room: 'Lab 210', lecturer: 'Dr. Budi Santoso'),
            WeekItem(time: '10:00', title: 'Pemrograman Mobile', room: 'Lab 217', lecturer: 'Dr. Rina Wulandari'),
          ]),
          const SizedBox(height: 12),
          _WeekCard(day: 'Rabu, 30 Des', color: cAmber, items: [
            WeekItem(time: '08:00', title: 'Basis Data', room: 'Ruang 301', lecturer: 'Bp. Andi Setiawan'),
            WeekItem(time: '13:00', title: 'Sistem Operasi', room: 'Lab 208', lecturer: 'Ibu Dewi Lestari'),
          ]),
        ],
      ),
    );
  }
}

class WeekItem {
  final String time;
  final String title;
  final String room;
  final String lecturer;
  const WeekItem({
    required this.time,
    required this.title,
    required this.room,
    required this.lecturer,
  });
}

class _WeekCard extends StatelessWidget {
  final String day;
  final Color color;
  final List<WeekItem> items;
  const _WeekCard({required this.day, required this.color, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder, width: 1),
        boxShadow: [BoxShadow(color: cShadow, blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(day, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cText)),
                Text('${items.length} Kelas',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          ),
          ...items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Divider(color: cBorder, height: 1),
                    ),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(item.time,
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title,
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: cText)),
                            const SizedBox(height: 2),
                            Text('${item.room} · ${item.lecturer}',
                                style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── TASKS PAGE ───────────────────────────────────────────────────
class TasksPage extends StatelessWidget {
  const TasksPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        const SizedBox(height: 8),
        _SectionHeader('Tugas Kuliah', action: '5 item'),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _FilterChip(label: 'Semua', active: true),
              const SizedBox(width: 8),
              _FilterChip(label: 'Belum'),
              const SizedBox(width: 8),
              _FilterChip(label: 'Segera'),
              const SizedBox(width: 8),
              _FilterChip(label: 'Selesai'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _TaskCard(
          title: 'Laporan Basis Data',
          course: 'Basis Data',
          due: 'Sen, 4 Jan 2027 - 23:59',
          status: 'Segera',
          statusColor: cRed,
          statusBg: cRedBg,
          priority: 'Tinggi',
        ),
        _TaskCard(
          title: 'Tugas RPL - Algoritma',
          course: 'Pemrograman RPL',
          due: 'Sel, 5 Jan 2027 - 12:00',
          status: 'Belum',
          statusColor: cMuted,
          statusBg: cSoft,
          priority: 'Sedang',
        ),
        _TaskCard(
          title: 'Studi Kasus Kalkulus',
          course: 'Kalkulus II',
          due: 'Kam, 7 Jan 2027 - 18:00',
          status: 'Belum',
          statusColor: cMuted,
          statusBg: cSoft,
          priority: 'Rendah',
        ),
        _TaskCard(
          title: 'Quiz OS - Scheduling',
          course: 'Sistem Operasi',
          due: 'Jum, 8 Jan 2027 - 09:00',
          status: 'Selesai',
          statusColor: cSuccess,
          statusBg: cSuccessBg,
          priority: 'Sedang',
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  const _FilterChip({required this.label, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: active ? cPrimary : cSurface,
        borderRadius: BorderRadius.circular(20),
        border: active ? null : Border.all(color: cBorder, width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: active ? cSurface : cMuted,
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final String title, course, due, status, priority;
  final Color statusColor, statusBg;
  const _TaskCard({
    required this.title,
    required this.course,
    required this.due,
    required this.status,
    required this.statusColor,
    required this.statusBg,
    required this.priority,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cBorder, width: 1),
          boxShadow: [BoxShadow(color: cShadow, blurRadius: 16, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: cText)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.school_outlined, size: 13, color: cMuted),
                const SizedBox(width: 4),
                Text(course, style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
                const Spacer(),
                Icon(Icons.flag_outlined, size: 13, color: cAmber),
                const SizedBox(width: 4),
                Text(priority, style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 13, color: cMuted),
                const SizedBox(width: 4),
                Text(due, style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── FINANCE PAGE ─────────────────────────────────────────────────
class FinancePage extends StatelessWidget {
  const FinancePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        const SizedBox(height: 8),
        const SizedBox(height: 8),
        _SectionHeader('Ringkasan Keuangan', action: 'Lihat Semua'),
        const SizedBox(height: 12),
        _BalanceCard(),
        const SizedBox(height: 16),
        _SectionHeader('Transaksi Terakhir', action: '5 item'),
        const SizedBox(height: 12),
        _TxnCard(
          icon: Icons.shopping_cart_outlined,
          label: 'Belanja Harian',
          sub: 'Supermarket · 27 Des',
          amount: '-Rp 45.000',
          color: cRed,
        ),
        _TxnCard(
          icon: Icons.directions_bus_outlined,
          label: 'Transport',
          sub: 'Kuli Kopet · 27 Des',
          amount: '-Rp 10.000',
          color: cRed,
        ),
        _TxnCard(
          icon: Icons.restaurant_outlined,
          label: 'Makan Siang',
          sub: 'Warteg · 26 Des',
          amount: '-Rp 22.000',
          color: cRed,
        ),
        _TxnCard(
          icon: Icons.payments_outlined,
          label: 'Gaji Bulanan',
          sub: 'Tunjangan · 25 Des',
          amount: '+Rp 1.500.000',
          color: cSuccess,
        ),
        _TxnCard(
          icon: Icons.school_outlined,
          label: 'UKT Semester',
          sub: 'Universitas · 20 Des',
          amount: '-Rp 850.000',
          color: cRed,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cPrimary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: cPrimary.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Saldo', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: cSurface.withValues(alpha: 0.8))),
                Text('Desember', style: GoogleFonts.inter(fontSize: 11, color: cSurface.withValues(alpha: 0.6))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Rp 1.455.000',
                style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w700, color: cSurface)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _BalStat(label: 'Masuk', value: 'Rp 1.500.000', color: cSuccessBg, amountColor: cSuccess),
                const SizedBox(width: 8),
                _BalStat(label: 'Keluar', value: 'Rp 95.000', color: cRedBg, amountColor: cRed),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _BalStat extends StatelessWidget {
  final String label, value;
  final Color color, amountColor;
  const _BalStat({required this.label, required this.value, required this.color, required this.amountColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 11, color: cSurface.withValues(alpha: 0.7))),
            const SizedBox(height: 4),
            Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: amountColor)),
          ],
        ),
      ),
    );
  }
}

class _TxnCard extends StatelessWidget {
  final IconData icon;
  final String label, sub, amount;
  final Color color;
  const _TxnCard({required this.icon, required this.label, required this.sub, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder, width: 1),
          boxShadow: [BoxShadow(color: cShadow, blurRadius: 12, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(icon, size: 18, color: color),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: cText)),
                  const SizedBox(height: 2),
                  Text(sub, style: GoogleFonts.inter(fontSize: 11, color: cMuted)),
                ],
              ),
            ),
            Text(amount,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                )),
          ],
        ),
      ),
    );
  }
}
