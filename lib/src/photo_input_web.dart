import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

import 'product_media.dart';

Widget? browserPhotoInput({
  required bool enabled,
  bool camera = false,
  required void Function(Future<XFile?> Function()) onSelected,
}) => _BrowserPhotoInput(
  key: ValueKey(camera),
  camera: camera,
  enabled: enabled,
  onSelected: onSelected,
);

class _BrowserPhotoInput extends StatefulWidget {
  const _BrowserPhotoInput({
    super.key, required this.camera, required this.enabled, required this.onSelected,
  });
  final bool camera;
  final bool enabled;
  final void Function(Future<XFile?> Function()) onSelected;

  @override
  State<_BrowserPhotoInput> createState() => _BrowserPhotoInputState();
}

class _BrowserPhotoInputState extends State<_BrowserPhotoInput> {
  web.HTMLInputElement? input;
  late final JSFunction changeListener = ((web.Event _) {
    final field = input;
    final file = field?.files?.item(0);
    if (field == null || file == null || !widget.enabled) return;
    // The File reference survives resetting the control for same-file retries.
    field.value = '';
    widget.onSelected(() => _readPhoto(file));
  }).toJS;

  @override
  void didUpdateWidget(_BrowserPhotoInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    input?.disabled = !widget.enabled;
  }

  @override
  void dispose() {
    input?.removeEventListener('change', changeListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.camera ? 'Take photo' : 'Choose product photo';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label),
        const SizedBox(height: 4),
        SizedBox(height: 44, width: double.infinity, child: HtmlElementView.fromTagName(
          tagName: 'input',
          onElementCreated: (element) {
            final field = element as web.HTMLInputElement;
            field.type = 'file';
            field.accept = widget.camera ? 'image/*' : 'image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp';
            if (widget.camera) field.setAttribute('capture', 'environment');
            field.setAttribute('aria-label', label);
            field.style.cssText = 'width:100%;height:100%;box-sizing:border-box;padding:8px;'
                'border:1px solid #879d95;border-radius:10px;font:inherit;cursor:pointer;';
            field.disabled = !widget.enabled;
            input = field;
            field.addEventListener('change', changeListener);
          },
        )),
      ]),
    );
  }
}

Future<XFile> _readPhoto(web.File file) async {
  if (file.size <= maxProductImageBytes) {
    final bytes = (await file.arrayBuffer().toDart).toDart.asUint8List();
    return XFile.fromData(bytes, name: file.name);
  }

  final url = web.URL.createObjectURL(file);
  try {
    final image = web.HTMLImageElement()..src = url;
    await image.decode().toDart;
    final scale = math.min(1.0, 1600 / math.max(image.naturalWidth, image.naturalHeight));
    final canvas = web.HTMLCanvasElement()
      ..width = math.max(1, (image.naturalWidth * scale).round())
      ..height = math.max(1, (image.naturalHeight * scale).round());
    final context = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    context.fillStyle = 'white'.toJS;
    context.fillRect(0, 0, canvas.width, canvas.height);
    context.drawImage(image, 0, 0, canvas.width, canvas.height);
    final data = canvas.toDataURL('image/jpeg', 0.82.toJS);
    return XFile.fromData(base64Decode(data.substring(data.indexOf(',') + 1)),
        name: 'product.jpg', mimeType: 'image/jpeg');
  } finally {
    web.URL.revokeObjectURL(url);
  }
}
