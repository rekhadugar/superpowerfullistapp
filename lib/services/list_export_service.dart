import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine/list_export.dart';
import '../models/list_item.dart';

/// Reads a list once for an export, then hands the copy to the phone share sheet.
class ListExportService {
  Future<List<ListItem>> readItems(String listId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('items')
        .get();
    return snapshot.docs.map((doc) => ListItem.fromMap(doc.data())).toList();
  }

  Future<void> shareText(String text, {String? subject}) {
    return SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  /// A message copy of one list. It does not include a view link.
  Future<void> shareListText(String listId, String listName) async {
    final items = await readItems(listId);
    await shareText(listAsText(listName, items), subject: listName);
  }

  Future<void> shareFile({
    required String fileName,
    required String contents,
    required String mimeType,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(contents);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType, name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
  }
}
