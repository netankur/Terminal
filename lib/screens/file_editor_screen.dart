import 'package:flutter/material.dart';
import '../widgets/app_toast.dart';

class FileEditorScreen extends StatefulWidget {
  final String fileName;
  final String remotePath;
  final String initialContent;
  final Future<void> Function(String content) onSave;

  const FileEditorScreen({
    super.key,
    required this.fileName,
    required this.remotePath,
    required this.initialContent,
    required this.onSave,
  });

  @override
  State<FileEditorScreen> createState() => _FileEditorScreenState();
}

class _FileEditorScreenState extends State<FileEditorScreen> {
  late final TextEditingController _ctrl;
  double _fontSize = 13.0;
  bool _wordWrap = false;
  bool _saving = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialContent);
    _ctrl.addListener(() {
      if (!_dirty && mounted) {
        setState(() => _dirty = true);
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(_ctrl.text);
      if (mounted) {
        setState(() {
          _dirty = false;
          _saving = false;
        });
        AppToast.success(context, 'Saved ${widget.fileName}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        AppToast.error(context, 'Save failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lineCount = '\n'.allMatches(_ctrl.text).length + 1;
    final editor = TextField(
      controller: _ctrl,
      maxLines: null,
      expands: _wordWrap,
      keyboardType: TextInputType.multiline,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: _fontSize,
        height: 1.4,
        color: const Color(0xFFE6EDF3),
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        fillColor: Color(0xFF0D1117),
        filled: true,
        contentPadding: EdgeInsets.all(14),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _dirty ? '${widget.fileName} •' : widget.fileName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            Text(
              '$lineCount lines • ${_fontSize.toInt()}pt',
              style: const TextStyle(fontSize: 11, color: Color(0xFF8B949E)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Decrease font',
            icon: const Icon(Icons.text_decrease, size: 18),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 1).clamp(10, 22)),
          ),
          IconButton(
            tooltip: 'Increase font',
            icon: const Icon(Icons.text_increase, size: 18),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 1).clamp(10, 22)),
          ),
          IconButton(
            tooltip: _wordWrap ? 'Disable wrap' : 'Enable wrap',
            icon: Icon(
              _wordWrap ? Icons.wrap_text : Icons.swap_horiz,
              size: 18,
              color: _wordWrap ? const Color(0xFF58A6FF) : const Color(0xFF8B949E),
            ),
            onPressed: () => setState(() => _wordWrap = !_wordWrap),
          ),
          if (_saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Save file',
              icon: const Icon(Icons.save_outlined, color: Color(0xFF3FB950)),
              onPressed: _save,
            ),
        ],
      ),
      body: _wordWrap
          ? editor
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 1800,
                child: SingleChildScrollView(
                  child: editor,
                ),
              ),
            ),
    );
  }
}
