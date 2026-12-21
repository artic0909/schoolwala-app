import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../constants/app_constants.dart';
import '../screens/myvideos_screen.dart';
import '../screens/practice_test_screen.dart';
import '../services/student_service.dart';
import '../utils/toast_helper.dart';

class PlayVideoScreen extends StatefulWidget {
  final VideoData video;
  final String videoUrl;

  const PlayVideoScreen({
    super.key,
    required this.video,
    required this.videoUrl,
  });

  @override
  State<PlayVideoScreen> createState() => _PlayVideoScreenState();
}

class _PlayVideoScreenState extends State<PlayVideoScreen> {
  late YoutubePlayerController _controller;
  String? _videoId;

  @override
  void initState() {
    super.initState();
    _videoId = _extractVideoId(widget.videoUrl);
    debugPrint(
      'PlayVideoScreen: URL: ${widget.videoUrl}, Extracted ID: $_videoId',
    );

    if (_videoId != null && _videoId!.isNotEmpty) {
      _controller = YoutubePlayerController(
        initialVideoId: _videoId!,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: false,
        ),
      );
    }
    _loadVideoDetails();
  }

  Future<void> _loadVideoDetails() async {
    try {
      final result = await StudentService.getVideoDetails(widget.video.id);
      if (result['success'] && mounted) {
        // Future updates based on response data
      }
    } catch (e) {
      debugPrint('Error loading video details: $e');
    }
  }

  String? _extractVideoId(String url) {
    // 1. Try standard extractor first
    String? id = YoutubePlayer.convertUrlToId(url);
    if (id != null && id.isNotEmpty) return id;

    // 2. Custom extraction for embed links
    try {
      if (url.contains('/embed/')) {
        final parts = url.split('/embed/');
        if (parts.length > 1) {
          final idPart = parts[1];
          // Remove query parameters
          final cleanId = idPart.split('?').first;
          if (cleanId.isNotEmpty) return cleanId;
        }
      }
    } catch (e) {
      debugPrint('Error extracting video ID: $e');
    }

    // 3. Fallback: return empty string if nothing found (handled by player error)
    return null;
  }

  @override
  void dispose() {
    if (_videoId != null && _videoId!.isNotEmpty) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: AppColors.primaryOrange,
        progressColors: const ProgressBarColors(
          playedColor: AppColors.primaryOrange,
          handleColor: AppColors.primaryOrange,
        ),
        onReady: () {
          _controller.addListener(() {});
        },
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: Colors.white,
          extendBody: true,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.darkNavy),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: const Text(
              'Video Player',
              style: TextStyle(
                color: AppColors.darkNavy,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Bottom background image with fade
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.white],
                    ).createShader(
                      Rect.fromLTRB(0, 0, rect.width, rect.height),
                    );
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/1.jpeg',
                    fit: BoxFit.cover,
                    height: 450,
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // YouTube Player
                    player,

                    // Video Information Section
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Video Title
                          Text(
                            widget.video.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkNavy,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Video Stats
                          Row(
                            children: [
                              const Icon(
                                Icons.remove_red_eye_outlined,
                                size: 16,
                                color: AppColors.textGray,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.video.views} views',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textGray,
                                ),
                              ),
                              const SizedBox(width: 24),
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: AppColors.textGray,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.video.duration,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Notes & Practice Test Buttons
                          _buildActionButtonsSection(),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleDownloadNotes() async {
    final String? noteUrl = widget.video.noteUrl;
    if (noteUrl == null || noteUrl.isEmpty) {
      ToastHelper.showError(context, 'No notes available for this video.');
      return;
    }

    final Uri uri = Uri.parse(noteUrl);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          ToastHelper.showError(context, 'Could not launch notes link: $noteUrl');
        }
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError(context, 'Error launching link: $e');
      }
    }
  }

  void _handlePracticeTest() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => PracticeTestScreen(
              videoId: widget.video.id,
              videoTitle: widget.video.title,
            ),
      ),
    );
  }

  Widget _buildActionButtonsSection() {
    final hasNotes =
        widget.video.noteUrl != null && widget.video.noteUrl!.isNotEmpty;
    final hasTest = widget.video.hasPracticeTest;

    if (!hasNotes && !hasTest) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        if (hasNotes)
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _handleDownloadNotes,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B9EFF), Color(0xFF2563EB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.download_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Notes',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (hasNotes && hasTest) const SizedBox(width: 12),
        if (hasTest)
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _handlePracticeTest,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors:
                          widget.video.hasSubmittedTest
                              ? const [Color(0xFFFFB300), Color(0xFFF57C00)]
                              : const [Color(0xFF22C55E), Color(0xFF16A34A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.video.hasSubmittedTest
                                ? const Color(0xFFF57C00)
                                : const Color(0xFF16A34A))
                            .withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.video.hasSubmittedTest
                            ? Icons.emoji_events_rounded
                            : Icons.quiz_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.video.hasSubmittedTest
                            ? 'View Results'
                            : 'Practice Test',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
