import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../services/chat_service.dart';

class ChatPage extends StatefulWidget {
  final String peerUid;
  final String peerName;
  final String peerPhotoUrl;

  const ChatPage({
    super.key,
    required this.peerUid,
    required this.peerName,
    required this.peerPhotoUrl,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  static const Color mayanoOrange = Color(0xFFFF9800);

  final _chat = ChatService();
  final _picker = ImagePicker();

  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();

  bool _showStickers = false;

  late final User _me;
  late final String _chatId;

  final List<String> _stickers = List.generate(
    12,
    (i) => "sticker_${i + 1}.png",
  );

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!;
    _chatId = _chat.buildChatId(_me.uid, widget.peerUid);

    _chat.markChatRead(chatId: _chatId, myUid: _me.uid);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;

    _textCtrl.clear();
    await _chat.sendText(
      chatId: _chatId,
      fromUid: _me.uid,
      toUid: widget.peerUid,
      text: text,
    );
  }

  Future<void> _pickImage() async {
    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (xfile == null) return;

    await _chat.sendImage(
      chatId: _chatId,
      fromUid: _me.uid,
      toUid: widget.peerUid,
      imageFile: File(xfile.path),
    );
  }

  Future<void> _sendSticker(String name) async {
    await _chat.sendSticker(
      chatId: _chatId,
      fromUid: _me.uid,
      toUid: widget.peerUid,
      stickerName: name,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: mayanoOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: widget.peerPhotoUrl.isNotEmpty
                  ? NetworkImage(widget.peerPhotoUrl)
                  : null,
              child: widget.peerPhotoUrl.isEmpty
                  ? const Icon(Icons.person, size: 18)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.peerName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildInputBar(),
          if (_showStickers) _buildStickerPanel(),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _chat.streamMessages(chatId: _chatId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _chat.markChatRead(chatId: _chatId, myUid: _me.uid);
        });

        if (docs.isEmpty) {
          return const Center(child: Text("Belum ada pesan. Mulai chat ya 🙂"));
        }

        return ListView.builder(
          reverse: true,
          controller: _scrollCtrl,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final fromUid = (data['idFrom'] ?? '').toString();
            final type = (data['type'] ?? 0) as int;
            final content = (data['content'] ?? '').toString();
            final ts = data['timestamp'];

            final isMe = fromUid == _me.uid;

            return _MessageBubble(
              isMe: isMe,
              type: type,
              content: content,
              timestamp: ts,
              mayanoOrange: mayanoOrange,
            );
          },
        );
      },
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(color: mayanoOrange.withOpacity(0.20)),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: "Sticker",
              onPressed: () {
                FocusScope.of(context).unfocus();
                setState(() => _showStickers = !_showStickers);
              },
              icon: const Icon(Icons.emoji_emotions_outlined),
              color: mayanoOrange,
            ),
            IconButton(
              tooltip: "Kirim gambar",
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined), // ✅ HARUS "icon"
              color: mayanoOrange,
            ),

            Expanded(
              child: TextField(
                controller: _textCtrl,
                focusNode: _focusNode,
                cursorColor: mayanoOrange,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendText(),
                onTap: () {
                  if (_showStickers) setState(() => _showStickers = false);
                },
                decoration: InputDecoration(
                  hintText: "Tulis pesan…",
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.04),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(
                      color: Colors.black.withOpacity(0.08),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: mayanoOrange, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: "Send",
              onPressed: _sendText,
              icon: const Icon(Icons.send),
              color: mayanoOrange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickerPanel() {
    return Container(
      height: 260,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: mayanoOrange.withOpacity(0.20))),
      ),
      child: GridView.builder(
        itemCount: _stickers.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          final name = _stickers[index];
          return InkWell(
            onTap: () => _sendSticker(name),
            child: Image.asset("assets/stickers/$name"),
          );
        },
      ),
    );
  }
}

class _MessageBubble extends StatefulWidget {
  final bool isMe;
  final int type;
  final String content;
  final dynamic timestamp;
  final Color mayanoOrange;

  const _MessageBubble({
    required this.isMe,
    required this.type,
    required this.content,
    required this.timestamp,
    required this.mayanoOrange,
  });

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble> {
  int _imgReloadToken = 0; // ✅ buat "force reload" Image.network

  String _formatTime(dynamic ts) {
    try {
      if (ts == null) return "";
      return DateFormat('HH:mm').format(ts.toDate());
    } catch (_) {
      return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeText = _formatTime(widget.timestamp);

    final bubbleColor = widget.isMe
        ? widget.mayanoOrange.withOpacity(0.18)
        : Colors.black.withOpacity(0.06);

    final align = widget.isMe ? Alignment.centerRight : Alignment.centerLeft;
    final crossAlign = widget.isMe
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;

    BorderRadius bubbleRadius() {
      return widget.isMe
          ? const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            )
          : const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            );
    }

    Widget stickerTimeBubble() {
      if (timeText.isEmpty) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          timeText,
          style: TextStyle(fontSize: 11, color: Colors.black.withOpacity(0.45)),
        ),
      );
    }

    // ✅ headers yang "ramah" buat host yang suka rewel
    const headers = <String, String>{
      "User-Agent": "Mozilla/5.0",
      "Accept": "image/*,*/*;q=0.8",
      "Connection": "keep-alive",
    };

    Widget messageChild;
    if (widget.type == 1) {
      final url = widget.content.trim();

      messageChild = GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FullImagePage(
                imageUrl: url,
                headers: headers,
                heroTag: url,
                mayanoOrange: widget.mayanoOrange,
              ),
            ),
          );
        },
        child: Hero(
          tag: url,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 220,
              height: 220,
              child: Image.network(
                // ✅ trick: tambah query dummy supaya reload bener-bener
                "$url?x=$_imgReloadToken",
                headers: headers,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                },
                errorBuilder: (context, error, stack) {
                  // ✅ INI YANG KITA BUTUH: error asli akan muncul di Debug Console
                  debugPrint("IMAGE LOAD FAILED: $url");
                  debugPrint("ERROR: $error");
                  if (stack != null) debugPrint("STACK: $stack");

                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Gagal memuat",
                          style: TextStyle(
                            color: Colors.black.withOpacity(0.55),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            setState(() => _imgReloadToken++);
                          },
                          child: Text(
                            "Retry",
                            style: TextStyle(
                              color: widget.mayanoOrange,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    } else if (widget.type == 2) {
      messageChild = Image.asset(
        "assets/stickers/${widget.content}",
        width: 120,
        height: 120,
      );
    } else {
      messageChild = Text(widget.content, style: const TextStyle(fontSize: 16));
    }

    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: widget.type == 0
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
            : const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: widget.type == 2 ? Colors.transparent : bubbleColor,
          borderRadius: bubbleRadius(),
        ),
        child: Column(
          crossAxisAlignment: crossAlign,
          mainAxisSize: MainAxisSize.min,
          children: [
            messageChild,
            if (widget.type == 0 && timeText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                timeText,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black.withOpacity(0.45),
                ),
              ),
            ],
            if (widget.type == 2 && timeText.isNotEmpty) ...[
              const SizedBox(height: 6),
              stickerTimeBubble(),
            ],
            if (widget.type == 1 && timeText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                timeText,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black.withOpacity(0.45),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FullImagePage extends StatelessWidget {
  final String imageUrl;
  final Map<String, String> headers;
  final String heroTag;
  final Color mayanoOrange;

  const FullImagePage({
    super.key,
    required this.imageUrl,
    required this.headers,
    required this.heroTag,
    required this.mayanoOrange,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: mayanoOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Photo",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Center(
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: Image.network(
              imageUrl,
              headers: headers,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (context, error, stack) {
                debugPrint("FULL IMAGE FAILED: $imageUrl");
                debugPrint("ERROR: $error");
                if (stack != null) debugPrint("STACK: $stack");
                return const Icon(
                  Icons.broken_image,
                  size: 80,
                  color: Colors.white70,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
