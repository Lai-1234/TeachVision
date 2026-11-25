import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Displays camera and library images on mobile and in a browser.
class PickedImage extends StatefulWidget {
  const PickedImage({
    super.key,
    required this.file,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  final XFile file;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  State<PickedImage> createState() => _PickedImageState();
}

class _PickedImageState extends State<PickedImage> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.file.readAsBytes();
  }

  @override
  void didUpdateWidget(PickedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file != widget.file) {
      _bytes = widget.file.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            height: widget.height,
            width: widget.width,
            fit: widget.fit,
            errorBuilder: (context, error, stack) => _placeholder(true),
          );
        }
        return _placeholder(snapshot.hasError);
      },
    );
  }

  Widget _placeholder(bool failed) {
    return SizedBox(
      height: widget.height,
      width: widget.width,
      child: Center(
        child: failed
            ? const Text('Could not display this photo.')
            : const CircularProgressIndicator(),
      ),
    );
  }
}
