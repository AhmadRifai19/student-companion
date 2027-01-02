import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/groq_chat_service.dart';
import '../services/groq_vision_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';

// Tema global + key Groq dari main.dart dipakai oleh widget ini.
import '../main.dart' show groqApiKey, pageBg, darkText, mutedText, green, cardWhite, softBorder;

/// Menampilkan bottom sheet "Tambah cepat" (quick add) sesuai frame Figma
/// `Tambah cepat` / `Quick add · Catatan`:
/// - Tab mode: Transaksi / Tugas / Catatan / AI
/// - Suggestion chips ("Cek sisa budget", "Jadwal besok", "Tugas terdekat")
/// - Input chat (kamera + teks + kirim)
/// - Balasan AI berupa kartu konfirmasi yang bisa diedit lalu Simpan ke Supabase
void showQuickAddSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: cardWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return const _QuickAddAiSheet();
    },
  );
}

class _QuickAddAiSheet extends StatefulWidget {
  const _QuickAddAiSheet();

  @override
  State<_QuickAddAiSheet> createState() => _QuickAddAiSheetState();
}

class _QuickAddAiSheetState extends State<_QuickAddAiSheet> {
  final List<_AiMsg> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int _activeMode = 3; // 0 Transaksi, 1 Tugas, 2 Catatan, 3 AI
  bool _isProcessing = false;

  // Kartu konfirmasi hasil AI
  _AICardData? _aiCard;
  bool _editingCard = false;
  final TextEditingController _cardTitle = TextEditingController();
  final TextEditingController _cardAmount = TextEditingController();

  static const _modes = [
    _ModeTab('Transaksi', Icons.account_balance_wallet_outlined),
    _ModeTab('Tugas', Icons.checklist_rounded),
    _ModeTab('Catatan', Icons.sticky_note_2_rounded),
    _ModeTab('AI', Icons.auto_awesome_rounded),
  ];
  static const _suggestions = [
    'Cek sisa budget',
    'Jadwal besok',
    'Tugas terdekat',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _cardTitle.dispose();
    _cardAmount.dispose();
    super.dispose();
  }

  Future<void> _pickCamera() async {
    final picker = ImagePicker();
    final XFile? photo =
        await picker.pickImage(source: ImageSource.camera);
    if (photo == null || !mounted) return;

    setState(() {
      _isProcessing = true;
      _messages.add(_AiMsg(role: 'user', text: 'Analisis struk…'));
      _aiCard = null;
      _editingCard = false;
    });
    _scrollToBottom();

    final result = await GroqVisionService.extractTransactionFromReceipt(
      File(photo.path),
      apiKey: groqApiKey,
    );

    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _isProcessing = false;
      if (result != null) {
        final title = (result['title'] ?? 'Transaksi baru').toString();
        final amount = (result['amount'] ?? '0').toString();
        final category = (result['category'] ?? 'Lainnya').toString();
        _messages.add(
          _AiMsg(
            role: 'assistant',
            text: 'Saya siap mencatat transaksi ini:',
          ),
        );
        _aiCard = _AICardData(
          kind: 'transaction',
          title: title,
          amount: amount,
          category: category,
        );
        _cardTitle.text = title;
        _cardAmount.text = amount;
      } else {
        _messages.add(
          _AiMsg(
            role: 'assistant',
            text: 'Maaf, AI tidak bisa dihubungi saat ini. '
                'Periksa koneksi internet atau API key Groq di assets/env.config.',
          ),
        );
      }
    });
    _scrollToBottom();
  }

  Future<void> _send(String raw) async {
    final message = raw.trim();
    if (message.isEmpty || _isProcessing) return;

    final isCommand = _activeMode < 3 || _messageLooksLikeCommand(message);

    setState(() {
      _messages.add(_AiMsg(role: 'user', text: message));
      _isProcessing = true;
      _aiCard = null;
      _editingCard = false;
      _inputController.clear();
    });
    _scrollToBottom();

    String reply;
    _AICardData? parsed;

    if (isCommand) {
      // Simulasi respons cepat (tanpa API) untuk perintah sederhana.
      await Future.delayed(const Duration(milliseconds: 500));
      final lower = message.toLowerCase();

      if (lower.contains('budget') || lower.contains('sisa')) {
        reply = 'Sisa budgetmu saat ini 97% terpakai. '
            'Mau kutunjukkan rincian pengeluarannya?';
      } else if (lower.contains('jadwal')) {
        reply = 'Jadwalmu besok: Pemrograman Mobile 08:00–10:30 di Lab 217. '
            'Ada kelas lain?';
      } else if (lower.contains('tugas')) {
        reply = 'Tugas terdekatmu: Prototipe aplikasi (Pemrograman Mobile), '
            'deadline 30 Des, 17:00.';
      } else {
        final cleanAmount = _parseAmount(message);
        final hasAmount = cleanAmount != null;
        final isTx = lower.contains('transaksi') ||
            lower.contains('belanja') ||
            lower.contains('makan') ||
            lower.contains('uang');

        if (hasAmount) {
          parsed = _AICardData(
            kind: isTx ? 'transaction' : 'task',
            title: message.length > 40 ? message.substring(0, 40) : message,
            amount: cleanAmount!,
            category: isTx ? 'Makanan' : 'Lainnya',
          );
          reply = 'Saya siap mencatat ${isTx ? 'transaksi' : 'tugas'} ini:';
          _cardTitle.text = parsed.title;
          _cardAmount.text = parsed.amount;
        } else {
          reply = isTx
              ? 'Sebutkan nominal transaksinya, misalnya "makan siang 25rb".'
              : 'Sebutkan detail tugasnya, misalnya "laporan basis data".';
        }
      }
    } else {
      // Mode AI penuh: gunakan Groq.
      final key = groqApiKey;
      final result = await _groqChat(message, key);
      reply = result ??
          'Maaf, AI tidak bisa dihubungi saat ini. '
          'Periksa koneksi internet atau API key Groq di assets/env.config.';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(_AiMsg(role: 'assistant', text: reply));
      if (parsed != null) {
        _aiCard = parsed;
        _cardTitle.text = parsed.title;
        _cardAmount.text = parsed.amount;
      }
      _isProcessing = false;
    });
    _scrollToBottom();
  }

  Future<String?> _groqChat(String message, String apiKey) async {
    if (apiKey.isEmpty) return null;
    try {
      final service = GroqChatService();
      return await service.chat(message, apiKey: apiKey);
    } catch (_) {
      return null;
    }
  }

  /// Mengubah teks bebas menjadi nominal rupiah murni (angka tanpa pemisah).
  /// Mendukung: "25rb"/"25ribu"/"25k" → 25000, "2jt"/"2juta" → 2000000,
  /// "15.000" → 15000, "Rp 25.000" → 25000, "25,5rb" → 25500.
  String? _parseAmount(String message) {
    final match = RegExp(
      r'(?:rp\.?\s*)?(\d+(?:[.,]\d+)?(?:\s*(?:rb|ribu|k|juta|jt))?)',
      caseSensitive: false,
    ).firstMatch(message);
    if (match == null) return null;

    var token = match.group(1)!.toLowerCase();
    var suffix = '';
    for (final s in ['rb', 'ribu', 'juta', 'jt', 'k']) {
      if (token.endsWith(s)) {
        suffix = s;
        token = token.substring(0, token.length - s.length);
        break;
      }
    }
    token = token.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (token.isEmpty) return null;

    // Format Indonesia: "25.000" → 25000, "25,5" → 25.5
    if (token.contains('.') && token.contains(',')) {
      token = token.replaceAll('.', '').replaceAll(',', '.');
    } else if (token.contains(',')) {
      token = token.replaceAll(',', '.');
    } else if (RegExp(r'\.\d{3}$').hasMatch(token)) {
      token = token.replaceAll('.', '');
    }

    final value = double.tryParse(token);
    if (value == null) return null;
    if (suffix == 'rb' || suffix == 'ribu' || suffix == 'k') value *= 1000;
    if (suffix == 'juta' || suffix == 'jt') value *= 1000000;

    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  /// Format angka murni menjadi rupiah dengan pemisah ribuan: 25000 → 25.000
  String _formatAmount(String digits) {
    final n = int.tryParse(digits);
    if (n == null) return digits;
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final remaining = s.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) buf.write('.');
    }
    return buf.toString();
  }

  Future<void> _saveCard() async {
    final card = _aiCard;
    if (card == null) return;
    final title = _cardTitle.text.trim();
    if (title.isEmpty) return;

    bool saved = false;
    if (card.kind == 'transaction') {
      final amount = _cardAmount.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
      saved = await SupabaseService.addTransaction(
        TransactionData(
          title,
          '02 Jan 2027',
          'Rp $amount',
          false,
          Icons.restaurant_outlined,
          category: card.category,
        ),
      );
    } else {
      saved = await SupabaseService.addTask(
        TaskData(title, 'Umum', '02 Jan 2027', 'Sedang'),
      );
    }

    if (!mounted) return;
    setState(() {
      _aiCard = null;
      _editingCard = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Berhasil disimpan ke ${card.kind == 'transaction' ? 'Keuangan' : 'Tugas'}.'
              : 'Gagal menyimpan — database belum terhubung.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: cardWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: softBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tambah cepat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                  ),
                  Material(
                    color: cardWhite,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(Icons.close_rounded, size: 18, color: mutedText),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Mode tabs
            const SizedBox(height: 16),
            _buildModeTabs(),
            // Suggestion chips
            const SizedBox(height: 14),
            _buildSuggestionChips(),
            // Chat area
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pesan-pesan chat
                    for (final msg in _messages) ...[
                      _buildChatBubble(msg),
                      const SizedBox(height: 12),
                    ],
                    // Loading
                    if (_isProcessing) ...[
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: green,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    // Kartu AI (hasil parse data) — di bawah pesan, sesuai Figma
                    if (_aiCard != null) ...[
                      _buildAICard(),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            // Input bar
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            for (var i = 0; i < _modes.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeMode = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: _activeMode == i ? green : cardWhite,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _activeMode == i ? green : softBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _modes[i].icon,
                          size: 15,
                          color: _activeMode == i ? Colors.white : darkText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _modes[i].label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _activeMode == i ? FontWeight.w600 : FontWeight.w500,
                            color: _activeMode == i ? Colors.white : darkText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final s in _suggestions)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: cardWhite,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _send(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: softBorder),
                    ),
                    child: Text(
                      s,
                      style: const TextStyle(fontSize: 12, color: mutedText),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(_AiMsg msg) {
    final isUser = msg.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(left: isUser ? 60 : 16, right: isUser ? 16 : 60),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? green : cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: isUser ? null : Border.all(color: softBorder),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            fontSize: 13,
            color: isUser ? Colors.white : darkText,
            height: 1.45,
          ),
        ),
      ),
    );
  }

  Widget _buildAICard() {
    final card = _aiCard!;
    final isTx = card.kind == 'transaction';
    final theme = isTx ? const Color(0xFF386783) : green;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: softBorder),
        boxShadow: [
          BoxShadow(
            color: darkText.withValues(alpha: .04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: theme.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isTx ? Icons.restaurant_rounded : Icons.task_alt_rounded,
                  size: 18,
                  color: theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTx ? 'Transaksi terdeteksi' : 'Tugas terdeteksi',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hasil dari AI — periksa sebelum disimpan',
                      style: const TextStyle(fontSize: 11, color: mutedText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_editingCard) ...[
            TextField(
              controller: _cardTitle,
              decoration: _chatFieldDeco('Nama / judul'),
            ),
            const SizedBox(height: 10),
            if (isTx)
              TextField(
                controller: _cardAmount,
                keyboardType: TextInputType.number,
                decoration: _chatFieldDeco('Nominal (Rp)'),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _editingCard = false),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Batal'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: mutedText,
                      side: const BorderSide(color: softBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveCard,
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Simpan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            _KVRow(label: 'Judul', value: card.title),
            const SizedBox(height: 8),
            _KVRow(label: 'Tgl', value: '02 Jan 2027'),
            const SizedBox(height: 8),
            if (isTx)
              _KVRow(label: 'Nominal', value: 'Rp ${_formatAmount(card.amount)}'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _editingCard = true),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: green,
                      side: const BorderSide(color: Color(0xFFB8CFC1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveCard,
                    icon: const Icon(Icons.save_rounded, size: 16),
                    label: const Text('Simpan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _chatFieldDeco(String label) => InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: pageBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: cardWhite,
        border: Border(top: BorderSide(color: softBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Kamera (untuk struk transaksi)
            Material(
              color: cardWhite,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _pickCamera,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: pageBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: softBorder),
                  ),
                  child: const Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: mutedText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: pageBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: softBorder),
                ),
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(fontSize: 13, color: darkText),
                  decoration: InputDecoration(
                    hintText: 'Ketik transaksi, tugas, atau tanya…',
                    hintStyle: const TextStyle(fontSize: 13, color: mutedText),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) => _send(_inputController.text),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: green,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _send(_inputController.text),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _messageLooksLikeCommand(String text) {
    final lower = text.toLowerCase();
    return lower.contains('budget') ||
        lower.contains('jadwal') ||
        lower.contains('tugas') ||
        lower.contains('transaksi') ||
        lower.contains('belanja') ||
        lower.contains('makan');
  }
}

// ---------- Data & helper classes ----------

class _AiMsg {
  final String role; // 'user' | 'assistant'
  final String text;
  const _AiMsg({required this.role, required this.text});
}

class _AICardData {
  final String kind; // 'transaction' | 'task'
  final String title;
  final String amount;
  final String category;
  const _AICardData({
    required this.kind,
    required this.title,
    required this.amount,
    required this.category,
  });
}

class _ModeTab {
  final String label;
  final IconData icon;
  const _ModeTab(this.label, this.icon);
}

class _KVRow extends StatelessWidget {
  final String label;
  final String value;
  const _KVRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: mutedText),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: darkText,
              ),
            ),
          ),
        ],
      );
}

// Global accessor: key Groq diisi dari main.dart.
// (tidak dipakai lagi, hanya sebagai fallback kosong)
String groqApiKeyGetter() => '';
