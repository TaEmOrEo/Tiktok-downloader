import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';

void main() {
  runApp(const DownloaderApp());
}

const String apiKey = 'b7a226349dmshe6962f8400d6eedp1d6c1ejsne5229da5f4cc';
const String apiHost = 'tiktok-video-no-watermark2.p.rapidapi.com';

class DownloaderApp extends StatelessWidget {
  const DownloaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101014),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF3040),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = TextEditingController();
  final dio = Dio();

  Map<String, dynamic>? video;

  bool loading = false;
  bool downloading = false;
  double progress = 0;
  String status = '';

  Future<void> extractVideo() async {
    final url = controller.text.trim();

    if (!url.contains('tiktok.com')) {
      showMessage('أدخل رابط TikTok صحيحاً');
      return;
    }

    if (apiKey == 'b7a226349dmshe6962f8400d6eedp1d6c1ejsne5229da5f4cc') {
      showMessage('ضع المفتاح في الداله');
      return;
    }

    setState(() {
      loading = true;
      video = null;
      status = 'جاري استخراج الفيديو...';
    });

    try {
      final response = await http.post(
        Uri.parse('https://$apiHost'),
        headers: {
          'User-Agent': 'okhttp/3.12.0',
          'Accept-Encoding': 'gzip',
          'X-RapidAPI-Host': apiHost,
          'X-RapidAPI-Key': apiKey,
        },
        body: {
          'url': url,
          'hd': '0',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('API Error: ${response.statusCode}');
      }

      final result = jsonDecode(response.body);

      if (result['code'] != 0 ||
          result['data'] == null ||
          result['data']['play'] == null) {
        throw Exception(result['msg'] ?? 'تعذر استخراج الفيديو');
      }

      if (!mounted) return;

      setState(() {
        video = Map<String, dynamic>.from(result['data']);
        status = 'تم استخراج الفيديو بنجاح';
      });
    } catch (e) {
      showMessage('حدث خطأ: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> downloadVideo() async {
    if (video == null) return;

    final videoUrl = video!['play']?.toString() ?? '';

    if (videoUrl.isEmpty) {
      showMessage('رابط الفيديو غير متوفر');
      return;
    }

    setState(() {
      downloading = true;
      progress = 0;
      status = 'جاري تنزيل الفيديو...';
    });

    try {
      final directory = Directory.systemTemp;
      final filePath =
          '${directory.path}/tiktok_${DateTime.now().millisecondsSinceEpoch}.mp4';

      await dio.download(
        videoUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() {
              progress = received / total;
            });
          }
        },
      );

      await Gal.putVideo(filePath);

      if (!mounted) return;

      setState(() {
        status = 'تم حفظ الفيديو في المعرض';
      });

      showMessage('تم تنزيل الفيديو بنجاح');
    } catch (e) {
      showMessage('فشل التنزيل: $e');
    } finally {
      if (mounted) {
        setState(() => downloading = false);
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    dio.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final author = video?['author']?['nickname'] ?? '';
    final title = video?['title'] ?? '';
    final cover = video?['cover'] ?? '';
    final duration = video?['duration']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'DANY Downloader',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  height: 90,
                  width: 90,
                  decoration: BoxDecoration(
                    color: const Color(0xFF24242C),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: const Icon(
                    Icons.download_rounded,
                    size: 52,
                    color: Color(0xFFFF3040),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Center(
                child: Text(
                  'TikTok Downloader',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Download your favorite videos',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
              const SizedBox(height: 38),
              const Text(
                'TikTok Video URL',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Paste video link here',
                  prefixIcon: const Icon(Icons.link),
                  filled: true,
                  fillColor: const Color(0xFF202027),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: loading || downloading
                      ? null
                      : extractVideo,
                  icon: const Icon(Icons.search),
                  label: Text(
                    loading ? 'Extracting...' : 'Extract Video',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3040),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              if (loading) ...[
                const SizedBox(height: 20),
                const LinearProgressIndicator(),
              ],
              if (video != null) ...[
                const SizedBox(height: 30),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: cover.toString().isNotEmpty
                      ? Image.network(
                          cover.toString(),
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox(
                            height: 150,
                            child: Icon(Icons.video_file, size: 60),
                          ),
                        )
                      : const SizedBox(
                          height: 150,
                          child: Icon(Icons.video_file, size: 60),
                        ),
                ),
                const SizedBox(height: 18),
                Text(
                  title.toString(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Author: $author',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 5),
                Text(
                  'Duration: $duration seconds',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: downloading ? null : downloadVideo,
                    icon: const Icon(Icons.download),
                    label: Text(
                      downloading ? 'Downloading...' : 'Download Video',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25B76A),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
              if (downloading) ...[
                const SizedBox(height: 20),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 8),
                Text('${(progress * 100).toStringAsFixed(0)}%'),
              ],
              if (status.isNotEmpty) ...[
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    status,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
