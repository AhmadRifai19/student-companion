import 'package:flutter/material.dart';

import '../services/groq_chat_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';

// Tema global dari main.dart dipakai oleh halaman ini.
import '../main.dart'
    show pageBg, darkText, mutedText, green, cardWhite, softBorder;

/// Halaman Chat AI (tab ke-4 di navigasi bawah).
///
/// Fitur sesuai desain Figma:
/// - Header avatar + judul "AI Assistant" + tombol reset
/// - Tab filter: Semua / Transaksi / Tugas / Catatan / AI
/// - Kartu hasil AI yang bisa diedit lalu "Simpan" ke Supabase
///   (transaksi → tabel transactions, tugas → tabel tasks)
/// - Suggestion chips ("Contoh prompt")
/// - Balasan AI di bawah
/// - Input bar di bawah (ikon kamera + kirim)
class ChatAIPage extends StatefulWidget {
  const ChatAIPage({super.key, required this.groqApiKey});

  final String groqApiKey;

  @override
  State<ChatAIPage> createState() => _ChatAIPageState();
}

class _ChatAIPageState extends State<ChatAIPage> {
  final List<_ChatMsg> _messages = [];
  final List<ChatMessage> _history = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  int _activeTab = 0; // 0 Semua, 1 Transaksi, 2 Tugas, 3 Catatan, 4 AI
  bool _isLoading = false;

  // Kartu hasil AI (muncul setelah balasan yang berisi data tersimpan)
  _AICardData? _aiCard;
  bool _editingCard = false;
  final TextEditingController _cardTitle = TextEditingController();
  final TextEditingController _cardAmount = TextEditingController();

  static const _tabs = ['Semua', 'Transaksi', 'Tugas', 'Catatan', 'AI'];
  static const _suggestions = [
    'Rapikan laporan keuangan bulan ini',
    'Buatkan jadwal belajar untuk minggu depan',
    'Ringkas materi kuliah hari ini',
    'Saranin prioritas tugas terdekat',
  ];

  static const Color _accent = Color(0xFF6D28D9);

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _cardTitle.dispose();
    _cardAmount.dispose();
    super.dispose();
  }

  /// Dipanggil dari quick-add sheet agar langsung siap mengetik.
  void focusInput() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  void _resetChat() {
    setState(() {
      _messages.clear();
      _history.clear();
      _aiCard = null;
      _editingCard = false;
      _inputController.clear();
    });
  }

  Future<void> _send(String text) async {
    final message = text.trim();
    if (message.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_ChatMsg(role: 'user', text: message));
      _isLoading = true;
      _aiCard = null;
      _editingCard = false;
      _inputController.clear();
      _focusNode.unfocus();
    });
    _history.add(ChatMessage('user', message));
    _scrollToBottom();

    final reply = await GroqChatService.chat(
      message,
      apiKey: widget.groqApiKey,
      history: _history.map((m) => {'role': m.role, 'content': m.content}).toList(),
    );

    if (!mounted) return;
    final responseText = reply ??
        'Maaf, AI tidak bisa dihubungi saat ini. Periksa koneksi internet atau API key Groq di `assets/env.config`.';

    // Jika AI mengembalikan data terstruktur (transaksi/tugas), tampilkan kartu.
    final parsed = _tryParseAICard(responseText);

    setState(() {
      _messages.add(_ChatMsg(role: 'assistant', text: responseText));
      _history.add(ChatMessage('assistant', responseText));
      _isLoading = false;
      if (parsed != null) {
        _aiCard = parsed;
        _cardTitle.text = parsed.title;
        _cardAmount.text = parsed.amount;
      }
    });
    _scrollToBottom();
  }

  /// Deteksi pola data sederhana dari balasan AI, mis.
  /// "transaksi makan siang 25000" → kartu transaksi.
  _AICardData? _tryParseAICard(String text) {
    final lower = text.toLowerCase();
    final amountMatch = RegExp(r'Rp?\s?(\d[\d.,]*)').firstMatch(text);
    if (amountMatch == null) return null;

    String title = 'Transaksi baru';
    final titleMatch =
        RegExp(r'(transaksi|tugas)\s*[:\-]?\s*(.{3,40})', caseSensitive: false)
            .firstMatch(lower);
    if (titleMatch != null) {
      title = titleMatch.group(2)!.trim().split(' ').first;
    }

    final isTransaction = lower.contains('transaksi') ||
        lower.contains('belanja') ||
        lower.contains('makan') ||
        lower.contains('uang');
    return _AICardData(
      kind: isTransaction ? 'transaction' : 'task',
      title: title,
      amount: amountMatch.group(1)!.replaceAll(RegExp(r'[^0-9]'), ''),
      date: '02 Jan 2027',
      category: 'Lainnya',
    );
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
          card.date,
          'Rp $amount',
          false,
          Icons.restaurant_outlined,
          category: card.category,
        ),
      );
    } else {
      saved = await SupabaseService.addTask(
        TaskData(
          title,
          'Umum',
          card.date,
          'Sedang',
        ),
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
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent + 200);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: pageBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Suggestion chips
                    if (_messages.isEmpty) ...[
                      _SectionLabel('Contoh prompt'),
                      const SizedBox(height: 8),
                      _buildSuggestionChips(),
                      const SizedBox(height: 20),
                    ],
                    // Kartu AI (hasil parse data)
                    if (_aiCard != null) ...[
                      _buildAICard(),
                      const SizedBox(height: 16),
                    ],
                    // Pesan-pesan chat
                    for (final msg in _messages) ...[
                      _buildChatBubble(msg),
                      const SizedBox(height: 12),
                    ],
                    // Loading
                    if (_isLoading) ...[
                      const Padding(
                        padding: EdgeInsets.only(left: 16),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFEFE7FB),
            child: const Icon(Icons.smart_toy_rounded, color: _accent, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Assistant',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: darkText),
                ),
                const SizedBox(height: 2),
                Text(
                  _isLoading ? 'Sedang mengetik…' : 'Siap membantu',
                  style: const TextStyle(fontSize: 11, color: mutedText),
                ),
              ],
            ),
          ),
          Material(
            color: cardWhite,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _resetChat,
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(Icons.refresh_rounded, size: 18, color: mutedText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: _activeTab == i ? cardWhite : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _activeTab == i ? softBorder : Colors.transparent),
                      boxShadow: _activeTab == i
                          ? [BoxShadow(color: darkText.withValues(alpha: .04), blurRadius: 8, offset: const Offset(0, 3))]
                          : null,
                    ),
                    child: Text(
                      _tabs[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: _activeTab == i ? FontWeight.w600 : FontWeight.w500,
                        color: _activeTab == i ? darkText : mutedText,
                      ),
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in _suggestions)
          Material(
            color: cardWhite,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _send(s),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Text(
                  s,
                  style: const TextStyle(fontSize: 12, color: mutedText),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChatBubble(_ChatMsg msg) {
    final isUser = msg.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(left: isUser ? 60 : 16, right: isUser ? 16 : 60),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? _accent : cardWhite,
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
        boxShadow: [BoxShadow(color: darkText.withValues(alpha: .04), blurRadius: 14, offset: const Offset(0, 4))],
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
                  isTx ? Icons.receipt_long_rounded : Icons.task_alt_rounded,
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
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: darkText),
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
            _KVRow(label: 'Tgl', value: card.date),
            const SizedBox(height: 8),
            if (isTx)
              _KVRow(label: 'Nominal', value: 'Rp ${card.amount}'),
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
            // Ikon lampiran (placeholder kamera)
            Material(
              color: cardWhite,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {},
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: pageBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: softBorder),
                  ),
                  child: const Icon(Icons.photo_camera_outlined, size: 18, color: mutedText),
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
                    hintText: 'Tanyakan sesuatu ke AI…',
                    hintStyle: const TextStyle(fontSize: 13, color: mutedText),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) => _send(_inputController.text),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: _accent,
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
}

class _ChatMsg {
  final String role;
  final String text;
  const _ChatMsg({required this.role, required this.text});
}

class _AICardData {
  final String kind; // 'transaction' | 'task'
  final String title;
  final String amount;
  final String date;
  final String category;
  const _AICardData({
    required this.kind,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
  });
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: darkText,
        ),
      );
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
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: darkText),
            ),
          ),
        ],
      );
}
