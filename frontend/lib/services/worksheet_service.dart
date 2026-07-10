import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/worksheet_model.dart';

class WorksheetService {
  final _col = FirebaseFirestore.instance.collection('worksheets');

  Stream<List<WorksheetModel>> watchStudentWorksheets(String studentId) => _col
      .where('studentId', isEqualTo: studentId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => WorksheetModel.fromSnapshot(d))
            .toList(),
      );

  Future<WorksheetModel> saveWorksheet(WorksheetModel worksheet) async {
    final ref = await _col.add(worksheet.toFirestore());
    final snap = await ref.get();
    return WorksheetModel.fromSnapshot(snap);
  }

  Future<void> updatePdfUrl(String worksheetId, String pdfUrl) =>
      _col.doc(worksheetId).update({'pdfUrl': pdfUrl});
}
