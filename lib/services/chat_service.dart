import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ✅ GANTI INI dengan API key ImgBB kamu
  static const String kImgBBApiKey = "b35da4f1d59a16e96f11bfcda8d13dc0";

  /// chatId yang konsisten untuk 2 user (A-B sama dengan B-A)
  String buildChatId(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return "${sorted[0]}_${sorted[1]}";
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamMessages({
    required String chatId,
    int limit = 50,
  }) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
  }

  // ✅ panggil saat chat dibuka biar unread jadi 0
  Future<void> markChatRead({
    required String chatId,
    required String myUid,
  }) async {
    await _db.collection('chats').doc(chatId).set({
      'unread': {myUid: 0},
      'lastReadAt': {myUid: FieldValue.serverTimestamp()},
    }, SetOptions(merge: true));
  }

  Future<void> sendText({
    required String chatId,
    required String fromUid,
    required String toUid,
    required String text,
  }) async {
    final msgRef =
        _db.collection('chats').doc(chatId).collection('messages').doc();

    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    await msgRef.set({
      'idFrom': fromUid,
      'idTo': toUid,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 0,
      'content': cleaned,
    });

    await _touchChatMeta(
      chatId,
      fromUid,
      toUid,
      lastMessage: cleaned,
      lastType: 0,
    );
  }

  Future<void> sendSticker({
    required String chatId,
    required String fromUid,
    required String toUid,
    required String stickerName,
  }) async {
    final msgRef =
        _db.collection('chats').doc(chatId).collection('messages').doc();

    final cleaned = stickerName.trim();
    if (cleaned.isEmpty) return;

    await msgRef.set({
      'idFrom': fromUid,
      'idTo': toUid,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 2,
      'content': cleaned,
    });

    await _touchChatMeta(
      chatId,
      fromUid,
      toUid,
      lastMessage: "[sticker]",
      lastType: 2,
    );
  }

  /// ✅ Upload ke ImgBB → ambil DIRECT IMAGE URL: data.image.url
  Future<String> _uploadToImgBB(File imageFile) async {
    if (kImgBBApiKey.trim().isEmpty || kImgBBApiKey.contains("PASTE_")) {
      throw Exception("ImgBB API key belum diisi. Isi kImgBBApiKey dulu.");
    }

    final uri = Uri.parse("https://api.imgbb.com/1/upload");

    final request = http.MultipartRequest('POST', uri)
      ..fields['key'] = kImgBBApiKey
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamed = await request.send();
    final resp = await http.Response.fromStream(streamed);

    // 🔍 DEBUG biar kamu bisa screenshot JSON response
    debugPrint("===== ImgBB STATUS: ${resp.statusCode} =====");
    debugPrint("===== ImgBB BODY =====");
    debugPrint(resp.body);

    if (resp.statusCode != 200) {
      throw Exception("ImgBB upload gagal (${resp.statusCode}): ${resp.body}");
    }

    final jsonMap = jsonDecode(resp.body) as Map<String, dynamic>;
    if (jsonMap['success'] != true) {
      throw Exception("ImgBB upload gagal: ${resp.body}");
    }

    final data = jsonMap['data'] as Map<String, dynamic>;

    // ✅ WAJIB ambil dari data.image.url (direct image binary)
    final image = (data['image'] as Map?)?.cast<String, dynamic>();
    final directUrl = (image?['url'] ?? '').toString().trim();

    debugPrint("===== ImgBB DIRECT URL (data.image.url) =====");
    debugPrint(directUrl);

    if (directUrl.isEmpty) {
      throw Exception("ImgBB tidak mengembalikan direct image URL: ${resp.body}");
    }

    return directUrl;
  }

  Future<void> sendImage({
    required String chatId,
    required String fromUid,
    required String toUid,
    required File imageFile,
  }) async {
    final imageUrl = await _uploadToImgBB(imageFile);

    final msgRef =
        _db.collection('chats').doc(chatId).collection('messages').doc();

    await msgRef.set({
      'idFrom': fromUid,
      'idTo': toUid,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 1,
      'content': imageUrl, // ✅ direct url
    });

    await _touchChatMeta(
      chatId,
      fromUid,
      toUid,
      lastMessage: "[image]",
      lastType: 1,
    );
  }

  Future<void> _touchChatMeta(
    String chatId,
    String fromUid,
    String toUid, {
    required String lastMessage,
    required int lastType,
  }) async {
    final chatRef = _db.collection('chats').doc(chatId);

    await chatRef.set({
      'members': [fromUid, toUid],
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': lastMessage,
      'lastType': lastType,
      'unread': {
        fromUid: 0,
        toUid: FieldValue.increment(1),
      },
    }, SetOptions(merge: true));
  }
}
