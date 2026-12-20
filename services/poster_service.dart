import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../models/run_record.dart';

/// 轨迹海报生成服务（V1：静态海报）
///
/// 合规说明：
/// 真实地图底图须使用具备国家测绘资质的地图服务商（高德/百度/腾讯地图），
/// 并在其 SDK 中申请合规 Key。本服务当前使用「纯轨迹线 + 数据」的简化绘制，
/// 不依赖任何第三方地图底图，规避合规风险；V2 接入合法地图底图后在此替换生成逻辑。
class PosterService {
  static const brand = '永恒的歌';
  static const slogan = '奔跑不止，歌亦永恒';

  /// 生成轨迹海报，返回本地图片路径
  Future<String> generate(RunRecord record) async {
    const double w = 1080;
    const double h = 1920;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // 背景
    final bg = Paint()..color = const Color(0xFF0F2027);
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), bg);

    // 品牌标题
    _drawText(
      canvas, brand,
      x: w / 2, y: 160,
      size: 72, color: Colors.white,
      weight: FontWeight.bold, align: TextAlign.center,
    );
    _drawText(
      canvas, slogan,
      x: w / 2, y: 240,
      size: 32, color: const Color(0xFF12B886),
      align: TextAlign.center,
    );

    // 轨迹绘制区（将经纬度映射到画布）
    final trackTop = 380.0;
    final trackHeight = 900.0;
    _drawTrack(canvas, record.track, w, trackTop, trackHeight);

    // 数据区
    _drawText(
      canvas, '${record.distanceKm.toStringAsFixed(2)} km',
      x: w / 2, y: 1420,
      size: 96, color: Colors.white,
      weight: FontWeight.bold, align: TextAlign.center,
    );
    _drawText(
      canvas, '时长 ${record.formattedDuration}    配速 ${record.formattedPace}',
      x: w / 2, y: 1520,
      size: 36, color: const Color(0xFFB0BEC5),
      align: TextAlign.center,
    );
    if (record.songTitle != null) {
      _drawText(
        canvas, '♪ ${record.songTitle}',
        x: w / 2, y: 1600,
        size: 32, color: const Color(0xFF12B886),
        align: TextAlign.center,
      );
    }
    _drawText(
      canvas, DateTime.now().toString().substring(0, 10),
      x: w / 2, y: 1800,
      size: 26, color: const Color(0xFF607D8B),
      align: TextAlign.center,
    );

    final picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(w.toInt(), h.toInt());
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List pngBytes = byteData!.buffer.asUint8List();

    // 保存到应用文档目录
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/poster_${record.id}.png');
    await file.writeAsBytes(pngBytes);
    return file.path;
  }

  void _drawTrack(
    Canvas canvas,
    List<TrackPoint> track,
    double width,
    double top,
    double height,
  ) {
    if (track.isEmpty) return;
    double minLat = track.first.latitude;
    double maxLat = track.first.latitude;
    double minLon = track.first.longitude;
    double maxLon = track.first.longitude;
    for (final p in track) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLon) minLon = p.longitude;
      if (p.longitude > maxLon) maxLon = p.longitude;
    }
    final latSpan = (maxLat - minLat).clamp(0.0001, 1.0);
    final lonSpan = (maxLon - minLon).clamp(0.0001, 1.0);
    final scale = (width - 160) / (latSpan > lonSpan ? latSpan : lonSpan);
    final offsetX = (width - lonSpan * scale) / 2;
    final offsetY = top + (height - latSpan * scale) / 2;

    final path = Path();
    for (int i = 0; i < track.length; i++) {
      final p = track[i];
      final x = offsetX + (p.longitude - minLon) * scale;
      final y = offsetY + (maxLat - p.latitude) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = const Color(0xFF12B886)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  void _drawText(
    Canvas canvas,
    String text, {
    required double x,
    required double y,
    required double size,
    required Color color,
    FontWeight weight = FontWeight.normal,
    TextAlign align = TextAlign.left,
  }) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      fontSize: size,
      fontWeight: weight,
      textAlign: align,
      fontFamily: 'sans-serif',
    ))
      ..pushStyle(ui.TextStyle(color: color))
      ..addText(text);
    final paragraph = builder.build();
    paragraph.layout(const ui.ParagraphConstraints(width: 1000));
    canvas.drawParagraph(paragraph, Offset(x - 500, y - size));
  }
}
