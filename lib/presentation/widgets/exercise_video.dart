import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme.dart';
import '../../domain/entities/exercise.dart';
import 'common.dart';

/// Looping, muted demo video from Cloud Storage. Falls back to the image (then an icon)
/// while media for an exercise has not been uploaded yet.
class ExerciseVideo extends StatefulWidget {
  final Exercise exercise;
  final double height;
  const ExerciseVideo(this.exercise, {super.key, this.height = 220});
  @override
  State<ExerciseVideo> createState() => _ExerciseVideoState();
}

class _ExerciseVideoState extends State<ExerciseVideo> {
  static final _urls = <String, String?>{};
  VideoPlayerController? _ctrl;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.exercise.id;
    try {
      final url = _urls.containsKey(id)
          ? _urls[id]
          : (_urls[id] = await FirebaseStorage.instance.ref(widget.exercise.videoPath).getDownloadURL());
      if (url == null) throw StateError('no video');
      final c = VideoPlayerController.networkUrl(Uri.parse(url), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (!mounted) return c.dispose();
      setState(() => _ctrl = c);
    } catch (_) {
      _urls.putIfAbsent(id, () => null);
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _ctrl;
    if (_failed || c == null || !c.value.isInitialized) return ExerciseMedia(widget.exercise, height: widget.height);
    return GestureDetector(
      onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RC.rSmall),
        child: Container(
          height: widget.height,
          width: double.infinity,
          color: RC.surface2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
              ),
              if (!c.value.isPlaying)
                const CircleAvatar(radius: 26, backgroundColor: Colors.black54, child: Icon(Icons.play_arrow, color: RC.text)),
            ],
          ),
        ),
      ),
    );
  }
}
