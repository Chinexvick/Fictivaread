import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../state/app_state.dart';
import 'widgets/common.dart';

/// Lets the user choose a photo, uploads it and returns the stored asset id.
Future<String?> pickAndUpload(BuildContext context, {double maxWidth = 900}) async {
  Uint8List? bytes;
  try {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: maxWidth, maxHeight: maxWidth * 1.6, imageQuality: 78);
    if (f == null) return null;
    bytes = await f.readAsBytes();
  } catch (_) {
    if (context.mounted) toast(context, 'Could not open your photos.');
    return null;
  }
  if (bytes.length > 650000) {
    if (context.mounted) toast(context, 'That image is too large. Try a smaller one.');
    return null;
  }
  final id = await AppState.I.upload(bytes);
  if (id == null && context.mounted) toast(context, AppState.I.guest ? 'Sign in to upload photos.' : (AppState.I.lastError ?? 'Upload failed.'));
  return id;
}
