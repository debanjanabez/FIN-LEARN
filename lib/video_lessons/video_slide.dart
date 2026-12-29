import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'models.dart';

class VideoSlide extends StatefulWidget {
  final VideoItem item;
  final bool isActive; // true only for the page currently on screen
  final VoidCallback onCompleted;

  const VideoSlide({
    super.key,
    required this.item,
    required this.isActive,
    required this.onCompleted,
  });

  @override
  State<VideoSlide> createState() => _VideoSlideState();
}

class _VideoSlideState extends State<VideoSlide> with WidgetsBindingObserver {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _failed = false;
  bool _muted = false;
  bool _finished = false;
  bool _foreground = true;
  bool get _canPlay => mounted && _foreground && widget.isActive;
  Future<void> _playIfActive() async {
    if (!_canPlay || !_ready) return;
    try {
      await _controller.play();
      if (!_canPlay && mounted) await _controller.pause();
    } catch (_) {
      // Chrome may block autoplay until the learner taps the video.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && _ready) _controller.pause();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _controller = VideoPlayerController.asset(widget.item.lesson.videoAsset);
    _controller.addListener(_onTick);
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _playIfActive();
    }).catchError((Object e) {
      if (mounted) setState(() => _failed = true);
    });
  }

  void _onTick() {
    if (!mounted) return;
    if (_controller.value.hasError) {
      setState(() => _failed = true);
      return;
    }
    if (_controller.value.isCompleted && !_finished) {
      _finished = true;
      widget.onCompleted();
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant VideoSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;
    if (widget.isActive && !oldWidget.isActive) {
      // The page just came on screen: start from the beginning.
      _controller.seekTo(Duration.zero).then((_) {
        if (!_canPlay) return;
        setState(() => _finished = false);
        _playIfActive();
      });
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _replay() async {
    await _controller.seekTo(Duration.zero);
    if (!_canPlay) return;
    setState(() => _finished = false);
    await _playIfActive();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _controller.setVolume(_muted ? 0 : 1);
  }

  void _togglePlay() {
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      _playIfActive();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child: Text(
          'Could not load this video',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }
    final size = _controller.value.size;
    final playing = _controller.value.isPlaying;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: _togglePlay,
          child: ClipRect(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(_controller),
              ),
            ),
          ),
        ),
        if (!playing && !_finished)
          const IgnorePointer(
            child: Center(
              child: Icon(Icons.play_arrow, size: 96, color: Colors.white70),
            ),
          ),
        if (_finished)
          Container(
            color: Colors.black54,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, size: 64, color: Colors.greenAccent),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _replay,
                    icon: const Icon(Icons.replay),
                    label: const Text('Replay'),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Swipe up for the next one',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 32),
                ],
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 90,
          child: IconButton(
            onPressed: _toggleMute,
            icon: Icon(
              _muted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white,
            ),
            style: IconButton.styleFrom(backgroundColor: Colors.black45),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 28,
          child: VideoProgressIndicator(_controller, allowScrubbing: true),
        ),
      ],
    );
  }
}