import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class VoiceRecorderSheet extends StatefulWidget {
  const VoiceRecorderSheet({super.key});

  @override
  State<VoiceRecorderSheet> createState() => _VoiceRecorderSheetState();
}

class _VoiceRecorderSheetState extends State<VoiceRecorderSheet> {
  bool _isRecording = false;
  int _seconds = 0;
  Timer? _timer;
  final List<double> _waveValues = List.filled(30, 2.0);
  final Random _random = Random();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRecording() {
    HapticFeedback.heavyImpact();
    setState(() {
      _isRecording = true;
      _seconds = 0;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _seconds++;
        // Update waveform randomly for simulated live sound input
        for (int i = 0; i < _waveValues.length; i++) {
          _waveValues[i] = _random.nextDouble() * 35.0 + 5.0;
        }
      });
    });
  }

  void _stopRecording() async {
    HapticFeedback.mediumImpact();
    _timer?.cancel();
    setState(() {
      _isRecording = false;
    });

    if (_seconds < 1) {
      Navigator.of(context).pop();
      return;
    }

    // Generate a dummy/mock audio file
    final tempDir = await getTemporaryDirectory();
    final filename = 'voice_${const Uuid().v4()}.m4a';
    final file = File('${tempDir.path}/$filename');
    await file.writeAsString('Simulated Voice Note duration: $_seconds seconds');

    if (mounted) {
      Navigator.of(context).pop({
        'path': file.path,
        'duration': _seconds,
      });
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF0C1327),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _isRecording ? 'Recording Voice Note...' : 'Voice Recorder',
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isRecording ? 'Speak now, tapping again saves' : 'Tap mic to start recording',
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                color: Colors.white54,
              ),
            ),
            const SizedBox(height: 32),

            // Waveform simulation
            SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: _waveValues.map((value) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 2.0),
                    width: 3.5,
                    height: _isRecording ? value : 4.0,
                    decoration: BoxDecoration(
                      color: _isRecording ? const Color(0xFF6C63FF) : Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),
            Text(
              _formatDuration(_seconds),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 32),

            // Record Button
            GestureDetector(
              onTap: _isRecording ? _stopRecording : _startRecording,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isRecording ? const Color(0xFFEF5350) : const Color(0xFF6C63FF),
                  boxShadow: [
                    BoxShadow(
                      color: (_isRecording ? const Color(0xFFEF5350) : const Color(0xFF6C63FF)).withAlpha(80),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
