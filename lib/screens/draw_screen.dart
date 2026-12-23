import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../models/drawing_stroke.dart';
import '../models/grim_character.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import 'summon_screen.dart';

class DrawScreen extends StatefulWidget {
  const DrawScreen({super.key});

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<DrawingStroke> _strokes = [];
  DrawingStroke? _currentStroke;

  Color _selectedColor = const Color(0xFFFF5A36);
  double _strokeWidth = 10.0;
  bool _isEraser = false;
  ArtStyle _selectedStyle = ArtStyle.toy3d;
  File? _pickedPhoto;
  bool _isSummoning = false;

  static const List<Color> _palette = [
    Color(0xFF1F2333),
    Color(0xFFFF5A36),
    Color(0xFFFF9F1A),
    Color(0xFFFFD93D),
    Color(0xFF2ECC71),
    Color(0xFF00C9A7),
    Color(0xFF1EA7FD),
    Color(0xFF5B4BFF),
    Color(0xFF9B59B6),
    Color(0xFFFF4D94),
    Color(0xFF8D5524),
    Color(0xFFFFFFFF),
  ];

  void _onPanStart(DragStartDetails details) {
    final renderBox =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final localPos = renderBox.globalToLocal(details.globalPosition);
    setState(() {
      _currentStroke = DrawingStroke(
        points: [localPos],
        color: _isEraser ? Colors.white : _selectedColor,
        strokeWidth: _isEraser ? _strokeWidth * 2.2 : _strokeWidth,
        isEraser: _isEraser,
      );
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_currentStroke == null) return;
    final renderBox =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final localPos = renderBox.globalToLocal(details.globalPosition);
    setState(() {
      _currentStroke = _currentStroke!.copyWithPoint(localPos);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentStroke == null) return;
    setState(() {
      _strokes.add(_currentStroke!);
      _currentStroke = null;
    });
  }

  Future<void> _pickPaperDrawing(ImageSource source) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          '🛡️ 안전한 그림 업로드 안내',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          '종이에 그린 손그림·낙서만 업로드해 주세요!\n\n'
          '• 실제 사람 얼굴·신체 사진이나 부적절한 이미지는 사용할 수 없으며 안전 필터에 의해 차단됩니다.\n'
          '• 선택한 그림은 기기 내에서 안전하게 처리됩니다.',
          style: TextStyle(fontSize: 13.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('손그림 선택하기'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 88,
      );
      if (xFile == null) return;
      setState(() {
        _pickedPhoto = File(xFile.path);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('카메라/사진을 불러올 수 없어요. 권한을 확인해 주세요!')),
      );
    }
  }

  Future<void> _summonCharacter() async {
    if (_isSummoning) return;
    if (_strokes.isEmpty && _pickedPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 캔버스에 그림을 그리거나 종이 그림을 찍어주세요! 🎨')),
      );
      return;
    }

    final appState = context.read<AppState>();
    if (appState.tickets <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('소환권이 부족해요! 홈에서 친구 초대 코드를 입력해 +5장을 받아보세요 🎁'),
        ),
      );
      return;
    }

    setState(() => _isSummoning = true);

    try {
      Uint8List? pngBytes;
      final boundary = _canvasKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        pngBytes = byteData?.buffer.asUint8List();
      }

      String? savedPath;
      if (pngBytes != null) {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(
          '${dir.path}/grim_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await file.writeAsBytes(pngBytes);
        savedPath = file.path;
      }

      await appState.consumeTicket();

      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SummonScreen(
            strokes: List<DrawingStroke>.from(_strokes),
            style: _selectedStyle,
            savedImagePath: savedPath,
            imageBytes: pngBytes,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSummoning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = context.watch<AppState>().tickets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('내 그림 그리기 🎨'),
        actions: [
          IconButton(
            tooltip: '종이 그림 촬영',
            icon: const Icon(Icons.camera_alt_rounded),
            onPressed: () => _pickPaperDrawing(ImageSource.camera),
          ),
          IconButton(
            tooltip: '앨범에서 불러오기',
            icon: const Icon(Icons.photo_library_rounded),
            onPressed: () => _pickPaperDrawing(ImageSource.gallery),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Style selector chips
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: ArtStyle.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final style = ArtStyle.values[index];
                  final selected = style == _selectedStyle;
                  return ChoiceChip(
                    selected: selected,
                    label: Text('${style.emoji} ${style.label}'),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppTheme.ink,
                    ),
                    selectedColor: AppTheme.secondary,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? AppTheme.secondary
                          : const Color(0xFFE5DFD2),
                    ),
                    onSelected: (_) => setState(() => _selectedStyle = style),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            // Drawing canvas
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFFE5DFD2),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        key: _canvasKey,
                        child: Container(
                          color: Colors.white,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_pickedPhoto != null)
                                Image.file(
                                  _pickedPhoto!,
                                  fit: BoxFit.contain,
                                ),
                              GestureDetector(
                                onPanStart: _onPanStart,
                                onPanUpdate: _onPanUpdate,
                                onPanEnd: _onPanEnd,
                                child: CustomPaint(
                                  painter: _CanvasPainter(
                                    strokes: _strokes,
                                    currentStroke: _currentStroke,
                                  ),
                                  size: Size.infinite,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_strokes.isEmpty && _pickedPhoto == null)
                        IgnorePointer(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '🦖 🐱 🤖 🦄',
                                  style: TextStyle(
                                    fontSize: 32,
                                    color: Colors.black.withValues(alpha: 0.3),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '마음대로 몬스터나 친구를 그려보세요!',
                                  style: TextStyle(
                                    color: AppTheme.inkSub,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Quick Undo / Clear floating controls
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Row(
                          children: [
                            _canvasMiniBtn(
                              icon: Icons.undo_rounded,
                              tooltip: '되돌리기',
                              onTap: _strokes.isEmpty
                                  ? null
                                  : () => setState(() => _strokes.removeLast()),
                            ),
                            const SizedBox(width: 6),
                            _canvasMiniBtn(
                              icon: Icons.delete_outline_rounded,
                              tooltip: '모두 지우기',
                              onTap: (_strokes.isEmpty && _pickedPhoto == null)
                                  ? null
                                  : () => setState(() {
                                        _strokes.clear();
                                        _pickedPhoto = null;
                                      }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Brush size + eraser row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _sizeBtn(6, '얇게'),
                  const SizedBox(width: 8),
                  _sizeBtn(12, '보통'),
                  const SizedBox(width: 8),
                  _sizeBtn(20, '굵게'),
                  const Spacer(),
                  FilterChip(
                    selected: _isEraser,
                    label: const Text('지우개'),
                    avatar: const Icon(Icons.cleaning_services_rounded, size: 16),
                    selectedColor: const Color(0xFFFFE5DC),
                    onSelected: (v) => setState(() => _isEraser = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // 12-color palette
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _palette.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final color = _palette[index];
                  final selected = !_isEraser && _selectedColor == color;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedColor = color;
                      _isEraser = false;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: selected ? 40 : 34,
                      height: selected ? 40 : 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AppTheme.ink
                              : const Color(0xFFD8D2C5),
                          width: selected ? 3.5 : 1.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Summon CTA button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isSummoning ? null : _summonCharacter,
                  icon: _isSummoning
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 24),
                  label: Text(
                    _isSummoning
                        ? '마법으로 깨우는 중...'
                        : '캐릭터로 변신시키기! (소환권 $tickets장)',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _canvasMiniBtn({
    required IconData icon,
    required String tooltip,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        onPressed: onTap,
      ),
    );
  }

  Widget _sizeBtn(double size, String label) {
    final active = !_isEraser && _strokeWidth == size;
    return GestureDetector(
      onTap: () => setState(() {
        _strokeWidth = size;
        _isEraser = false;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppTheme.ink : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5DFD2)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : AppTheme.ink,
          ),
        ),
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final DrawingStroke? currentStroke;

  const _CanvasPainter({
    required this.strokes,
    required this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    if (currentStroke != null) {
      _drawStroke(canvas, currentStroke!);
    }
  }

  void _drawStroke(Canvas canvas, DrawingStroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        stroke.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (var i = 1; i < stroke.points.length; i++) {
      path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) => true;
}
