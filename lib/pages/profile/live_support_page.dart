import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/services/chat_service.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';

class LiveSupportPage extends StatefulWidget {
  const LiveSupportPage({super.key});

  @override
  State<LiveSupportPage> createState() => _LiveSupportPageState();
}

class _LiveSupportPageState extends State<LiveSupportPage>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  Timer? _typingTimer;
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // We will simulate the operator typing based on recent message from user
  final ValueNotifier<bool> _isOperatorTypingNotifier = ValueNotifier(false);
  
  late AnimationController _dot1Controller;
  late AnimationController _dot2Controller;
  late AnimationController _dot3Controller;

  bool get isRu =>
      Provider.of<LanguageProvider>(context, listen: false).isRu;

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreen("Canlı Destek", detail: "Müşteri hizmetleri ile canlı sohbette");

    if (currentUser != null) {
      _chatService.markAsRead(currentUser!.uid);
    }

    _dot1Controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _dot2Controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _dot3Controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
        
    _isOperatorTypingNotifier.addListener(() {
      if (_isOperatorTypingNotifier.value) {
        _startDotAnimations();
      } else {
        _stopDotAnimations();
      }
    });
  }

  void _startDotAnimations() {
    _dot1Controller.repeat(reverse: true);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _dot2Controller.repeat(reverse: true);
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _dot3Controller.repeat(reverse: true);
    });
  }

  void _stopDotAnimations() {
    _dot1Controller.stop();
    _dot2Controller.stop();
    _dot3Controller.stop();
  }

  void _setCustomerTyping(bool typing) {
    final uid = currentUser?.uid ?? Provider.of<app_auth.AuthProvider>(context, listen: false).userId;
    if (uid == null) return;
    FirebaseFirestore.instance.collection('support_chats').doc(uid).set({
      'customerTyping': typing,
    }, SetOptions(merge: true)).catchError((_) {});
  }

  void _onTextChanged(String val) {
    if (val.trim().isNotEmpty) {
      _setCustomerTyping(true);
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () => _setCustomerTyping(false));
    } else {
      _typingTimer?.cancel();
      _setCustomerTyping(false);
    }
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    final uid = currentUser?.uid ?? Provider.of<app_auth.AuthProvider>(context, listen: false).userId;
    if (text.isEmpty || uid == null) return;
    _typingTimer?.cancel();
    _setCustomerTyping(false);
    _messageController.clear();
    await _chatService.sendMessage(uid, text,
        type: 'customer');
    _scrollToBottom();
    
    // Simulate operator typing for demonstration, since we have no backend trigger yet
    _isOperatorTypingNotifier.value = true;
    _scrollToBottom();
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        _isOperatorTypingNotifier.value = false;
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _isOperatorTypingNotifier.dispose();
    _dot1Controller.dispose();
    _dot2Controller.dispose();
    _dot3Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final authProvider = context.watch<app_auth.AuthProvider>();
    final uid = currentUser?.uid ?? authProvider.userId;
    final isRu = langProvider.selectedLang == 'RU';

    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Operator")),
        body: Center(
          child: Text(isRu
              ? "Пожалуйста, войдите в аккаунт."
              : "Ulama girmegiňizi haýyş edýäris."),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Column(
          children: [
            const Text(
              "Operator",
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 18,
                letterSpacing: 0.5,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Colors.green, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(
                  isRu ? "В сети" : "Onlaýn",
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ],
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _chatService.getMessages(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.hasData ? snapshot.data!.docs : [];

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_outlined,
                            size: 80, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          isRu
                              ? "Чем мы можем вам помочь?"
                              : "Size nähili kömek edip bileris?",
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                _scrollToBottom();

                return ValueListenableBuilder<bool>(
                  valueListenable: _isOperatorTypingNotifier,
                  builder: (context, isOperatorTyping, _) {
                    return StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance.collection('support_chats').doc(uid).snapshots(),
                      builder: (context, chatDocSnap) {
                        final docData = chatDocSnap.data?.data() as Map<String, dynamic>?;
                        final bool remoteTyping = docData?['operatorTyping'] == true || docData?['adminTyping'] == true;
                        final bool showTyping = isOperatorTyping || remoteTyping;
                        return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                      itemCount: messages.length + (showTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        // Last item: admin typing dots
                        if (showTyping && index == messages.length) {
                          return _buildTypingIndicator();
                        }
                        final data = messages[index].data()
                            as Map<String, dynamic>;
                        final String msgType = (data['type'] ?? data['senderType'] ?? data['sender'] ?? '').toString().toLowerCase();
                        final bool isMe = msgType == 'admin' || msgType == 'operator' || data['isAdmin'] == true;
                        
                        // If there is an admin message, cancel our fake typing indicator
                        if (!isMe && isOperatorTyping) {
                          Future.microtask(() => _isOperatorTypingNotifier.value = false);
                        }

                        final timestamp =
                            data['timestamp'] as Timestamp?;
                        return _buildMessageBubble(
                          text: data['text'] ?? "",
                          isMe: isMe,
                          time: timestamp != null
                              ? DateFormat('HH:mm')
                                  .format(timestamp.toDate())
                              : "",
                        );
                      },
                    );
                      },
                    );
                  },
                );
              },
            ),
          ),
          _buildInputArea(isRu),
        ],
      ),
    );
  }

  /// Animated three-dot typing indicator (left-aligned, admin's side)
  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft, // Admin side
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(0),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildBouncingDot(_dot1Controller),
            const SizedBox(width: 5),
            _buildBouncingDot(_dot2Controller),
            const SizedBox(width: 5),
            _buildBouncingDot(_dot3Controller),
          ],
        ),
      ),
    );
  }

  Widget _buildBouncingDot(AnimationController controller) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Transform.translate(
          offset: Offset(0, -5 * controller.value),
          child: Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF5D24C6), // Purple dots
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(
      {required String text, required bool isMe, required String time}) {
    const textColor = Color(0xFF111827);
    final timeColor = const Color(0xFF6B7280);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          border: Border.all(
            color: const Color(0xFFE5E7EB),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: const TextStyle(
                color: textColor,
                fontSize: 15,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: timeColor,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea(bool isRu) {
    final media = MediaQuery.of(context);
    final bool keyboardOpen = media.viewInsets.bottom > 0;
    final double bottomPadding = keyboardOpen ? 10.0 : (media.padding.bottom + 42.0);

    return Container(
      padding: EdgeInsets.only(left: 12, right: 12, top: 10, bottom: bottomPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFEEEEEE), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -2),
            blurRadius: 8,
          )
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: TextField(
                  controller: _messageController,
                  onChanged: _onTextChanged,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    color: Color(0xFF111827),
                  ),
                  decoration: InputDecoration(
                    hintText: isRu ? "Напишите сообщение..." : "Hat ýazyň...",
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      color: Color(0xFF9CA3AF),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Center(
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
