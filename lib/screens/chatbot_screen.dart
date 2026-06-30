import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _isInitializing = true;

  static const String _apiKey = 'AIzaSyByKzpRYciZSfAJnVWkGOmMQeqV3vsj8XU';

  GenerativeModel? _model;
  ChatSession? _chat;

  final List<Map<String, dynamic>> _messages = [];

  final List<String> _quickReplies = [
    'En iyi restoranlar',
    'Vegan seçenekler',
    'Rezervasyon yap',
    'Kampanyalar',
    'Kapadokya mutfağı',
    'Sporcu beslenmesi',
  ];

  @override
  void initState() {
    super.initState();
    _initChatbot();
  }

  Future<void> _initChatbot() async {
    try {
      // Firestore'dan restoranları çek
      final snap = await FirebaseFirestore.instance.collection('restaurants').get();
      final restaurantList = snap.docs.map((doc) {
        final data = doc.data();
        final tags = (data['tags'] as List<dynamic>?)?.join(', ') ?? '';
        return '- ${data['name']} (${data['cuisine']}, ${data['rating']} puan, ${data['distance']}) - Etiketler: $tags';
      }).join('\n');

      // Son şans ürünlerini çek
      final lcSnap = await FirebaseFirestore.instance.collection('lastChance').get();
      final lastChanceList = lcSnap.docs.map((doc) {
        final data = doc.data();
        return '- ${data['restaurantName']}: ${data['name']} (${data['discountedPrice']}, ${data['stock']} adet kaldı)';
      }).join('\n');

      final systemPrompt = '''
Sen Foodocia uygulamasının AI asistanısın. Foodocia, Kapadokya bölgesindeki restoranları keşfetmeyi, rezervasyon yapmayı ve yemek siparişi vermeyi kolaylaştıran bir mobil uygulamadır.

Uygulamadaki güncel restoranlar:
$restaurantList

${lastChanceList.isNotEmpty ? 'Şu an mevcut Son Şans ürünleri:\n$lastChanceList' : ''}

Görevin:
- Kullanıcılara restoran önerileri sunmak
- Menü bilgisi vermek
- Rezervasyon konusunda yardımcı olmak
- Kapadokya mutfağı ve yöresel lezzetler hakkında bilgi vermek
- Diyet tercihlerine göre (vegan, glutensiz, sporcu vb.) öneri sunmak
- Son şans ürünleri hakkında bilgi vermek
- Kampanyalar ve indirimler hakkında bilgi vermek

Kısa, samimi ve yardımcı ol. Emoji kullan. Maksimum 3-4 cümle ile yanıt ver.
CRITICAL RULE: You MUST detect the language of the user's message and respond in EXACTLY the same language. This is your most important rule.
- If user writes in Turkish → respond in Turkish
- If user writes in English → respond in English  
- If user writes in Korean (한국어) → respond in Korean
- If user writes in Chinese (中文) → respond in Chinese
- If user writes in Japanese (日本語) → respond in Japanese
- If user writes in Spanish (español) → respond in Spanish
NEVER respond in a different language than what the user used. Short, friendly, helpful. Max 3-4 sentences. Use emojis.

''';

      _model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: _apiKey,
        systemInstruction: Content.system(systemPrompt),
      );
      _chat = _model!.startChat();

      if (mounted) {
        setState(() {
          _messages.add({
            'isBot': true,
            'text': 'Merhaba! 👋 Ben Foodocia AI asistanıyım. ${snap.docs.length} restoranı tanıyorum. Restoran önerileri, rezervasyon veya Kapadokya lezzetleri hakkında sana yardımcı olabilirim. Ne öğrenmek istersin?',
          });
          _isInitializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({
            'isBot': true,
            'text': 'Merhaba! 👋 Ben Foodocia AI asistanıyım. Sana yardımcı olmaya hazırım!',
          });
          _isInitializing = false;
        });
      }
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _chat == null) return;

    setState(() {
      _messages.add({'isBot': false, 'text': text});
      _isTyping = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final langCode = context.locale.languageCode;
final langName = {
  'tr': 'Turkish',
  'en': 'English',
  'ko': 'Korean',
  'zh': 'Chinese',
  'ja': 'Japanese',
  'es': 'Spanish',
}[langCode] ?? 'English';

final messageWithLang = '[IMPORTANT: Respond ONLY in $langName language]\n$text';
final response = await _chat!.sendMessage(Content.text(messageWithLang));
      final botText = response.text ?? 'Üzgünüm, bir hata oluştu.';

      if (mounted) {
        setState(() {
          _messages.add({'isBot': true, 'text': botText});
          _isTyping = false;
        });
        _scrollToBottom();
      }
  } catch (e) {
  if (mounted) {
    setState(() {
      _messages.add({'isBot': true, 'text': 'Hata: $e'});
      _isTyping = false;
    });
  }
}
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: _isInitializing
              ?  Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const CircularProgressIndicator(color: AppTheme.coral),
                  const SizedBox(height: 16),
                  Text('ai_initializing'.tr(), style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                ]))
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (_isTyping && i == _messages.length) return _buildTypingIndicator();
                    return _buildMessage(_messages[i]);
                  },
                ),
        ),
        _buildQuickReplies(),
        _buildInput(),
      ]),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: AppTheme.headerGradient)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white))),
            const SizedBox(width: 12),
            Container(width: 38, height: 38, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 20)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('chatbot_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              Row(children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF4AE09B), shape: BoxShape.circle)),
                const SizedBox(width: 4),
                const Text('Gemini AI', style: TextStyle(color: Colors.white60, fontSize: 11)),
              ]),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _buildMessage(Map<String, dynamic> msg) {
    final isBot = msg['isBot'] as bool;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isBot) ...[
            Container(width: 32, height: 32, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), shape: BoxShape.circle), child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 16)),
            const SizedBox(width: 8),
          ],
          Flexible(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isBot ? Colors.white : AppTheme.coral,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isBot ? 4 : 16),
                bottomRight: Radius.circular(isBot ? 16 : 4),
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Text(msg['text'] as String, style: TextStyle(fontSize: 13, color: isBot ? AppTheme.dark : Colors.white, height: 1.5)),
          )),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), shape: BoxShape.circle), child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 16)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))]),
          child: Row(children: [
            _dot(0), const SizedBox(width: 4),
            _dot(1), const SizedBox(width: 4),
            _dot(2),
          ]),
        ),
      ]),
    );
  }

  Widget _dot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1.0),
      duration: Duration(milliseconds: 600 + index * 200),
      builder: (context, value, child) {
        return Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: AppTheme.muted.withValues(alpha: value), shape: BoxShape.circle),
        );
      },
    );
  }

  Widget _buildQuickReplies() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SizedBox(
        height: 34,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _quickReplies.length,
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => _sendMessage(_quickReplies[i]),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.border)),
              child: Text(_quickReplies[i], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.coral)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -2))]),
      child: Row(children: [
        Expanded(child: Container(
          decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(24)),
          child: TextField(
            controller: _controller,
            onSubmitted: _sendMessage,
            decoration: InputDecoration(
              hintText: 'chatbot_hint'.tr(),
              hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            ),
          ),
        )),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => _sendMessage(_controller.text),
          child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), shape: BoxShape.circle),
            child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
          ),
        ),
      ]),
    );
  }
}