import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const DrawScreen(),
    );
  }
}

class DrawScreen extends StatefulWidget {
  const DrawScreen({super.key});

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final List<Offset?> points = [];

  String result = "Draw";
  double confidence = 0.0;
  List<dynamic> top3 = [];
  bool isLoading = false;

  final GlobalKey globalKey = GlobalKey();

  static const String apiUrl =
      "http://192.168.1.10:8001/predict_base64";

  static const Color burgundyDark = Color(0xFF4A0820);
  static const Color burgundy = Color(0xFF6D0F2E);
  static const Color beigeLight = Color(0xFFFAF3E7);
  static const Color beige = Color(0xFFF0E0C8);
  static const Color gold = Color(0xFFC9A961);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beigeLight,

      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "MNIST Drawer",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                burgundyDark,
                burgundy,
              ],
            ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [


            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [

                  const Text(
                    "Draw Character",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: burgundyDark,
                    ),
                  ),

                  const SizedBox(height: 15),

                  RepaintBoundary(
                    key: globalKey,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: gold,
                          width: 2,
                        ),
                      ),
                      child: GestureDetector(
                        onPanStart: (details) {
                          setState(() {
                            points.add(details.localPosition);
                          });
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            points.add(details.localPosition);
                          });
                        },
                        onPanEnd: (_) {
                          setState(() {
                            points.add(null);
                          });
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CustomPaint(
                            painter: Painter(points),
                            child: Container(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),


            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: isLoading
                  ? const Center(
                child: CircularProgressIndicator(),
              )
                  : Column(
                children: [
                  const Text(
                    "Prediction",
                    style: TextStyle(
                      color: burgundyDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    result,
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: burgundy,
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (confidence > 0)
                    Column(
                      children: [
                        Text(
                          "Confidence ${(confidence * 100).toStringAsFixed(1)}%",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        LinearProgressIndicator(
                          value: confidence,
                          minHeight: 8,
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                      ],
                    ),

                  const SizedBox(height: 15),

                  if (top3.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      children: top3.map<Widget>((item) {
                        return Chip(
                          backgroundColor: beige,
                          label: Text(
                            "${item['char']}  ${(item['confidence'] * 100).toStringAsFixed(0)}%",
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 25),

           
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.clear),
                    label: const Text("Clear"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: beige,
                      foregroundColor: burgundyDark,
                      minimumSize: const Size.fromHeight(55),
                    ),
                    onPressed: () {
                      setState(() {
                        points.clear();
                        result = "Draw";
                        confidence = 0;
                        top3.clear();
                      });
                    },
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text("Predict"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: burgundy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(55),
                    ),
                    onPressed: isLoading
                        ? null
                        : () async {
                      setState(() {
                        isLoading = true;
                      });

                      try {
                        Uint8List img =
                        await exportImage();
                        await sendToAPI(img);
                      } finally {
                        setState(() {
                          isLoading = false;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> exportImage() async {
    RenderRepaintBoundary boundary =
    globalKey.currentContext!.findRenderObject()
    as RenderRepaintBoundary;

    ui.Image image =
    await boundary.toImage(pixelRatio: 3.0);

    ByteData? byteData =
    await image.toByteData(
      format: ui.ImageByteFormat.png,
    );

    return byteData!.buffer.asUint8List();
  }

  Future<void> sendToAPI(Uint8List imageBytes) async {
    try {
      String base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "image": base64Image,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          result = data["prediction"].toString();
          confidence =
              (data["confidence"] ?? 0.0).toDouble();
          top3 = data["top3"] ?? [];
        });
      }
    } catch (e) {
      setState(() {
        result = "Connection Error";
      });
    }
  }
}

class Painter extends CustomPainter {
  final List<Offset?> points;

  Painter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null &&
          points[i + 1] != null) {
        canvas.drawLine(
          points[i]!,
          points[i + 1]!,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}