import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pag_flutter_plus/pag_flutter_plus.dart';

void main() => runApp(const PagExampleApp());

class PagExampleApp extends StatelessWidget {
  const PagExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'pag_flutter_plus demo',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const PagDemoPage(),
    );
  }
}

class PagDemoPage extends StatefulWidget {
  const PagDemoPage({super.key});

  @override
  State<PagDemoPage> createState() => _PagDemoPageState();
}

class _PagDemoPageState extends State<PagDemoPage> {
  final PagController _controller = PagController();
  double _progress = 0;
  int _duration = 0;
  String _status = 'loading';
  Uint8List? _snapshot;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _control(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      _updateStatus('error: $error');
    }
  }

  void _updateStatus(String value) {
    if (!mounted) {
      return;
    }
    setState(() => _status = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('pag_flutter_plus demo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            Container(
              width: 320,
              height: 320,
              color: const Color(0xfff2f2f2),
              child: PagView(
                controller: _controller,
                asset: 'assets/like.pag',
                repeatCount: -1,
                reportAnimationUpdate: true,
                onAnimationStart: () => _updateStatus('start'),
                onAnimationEnd: () => _updateStatus('end'),
                onAnimationRepeat: () => _updateStatus('repeat'),
                onAnimationCancel: () => _updateStatus('cancel'),
                onAnimationUpdate: (double value) {
                  if (mounted) {
                    setState(() => _progress = value);
                  }
                },
                onError: (String message) => _updateStatus(message),
              ),
            ),
            const SizedBox(height: 16),
            Text('Status: $_status   Duration: $_duration us'),
            Slider(
              value: _progress.clamp(0.0, 1.0),
              onChanged: (double value) {
                setState(() => _progress = value);
                _control(() => _controller.setProgress(value));
              },
            ),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ElevatedButton(
                  onPressed: () => _control(_controller.play),
                  child: const Text('play'),
                ),
                ElevatedButton(
                  onPressed: () => _control(_controller.pause),
                  child: const Text('pause'),
                ),
                ElevatedButton(
                  onPressed: () => _control(_controller.stop),
                  child: const Text('stop'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      final Uint8List? png = await _controller.makeSnapshot();
                      if (png != null && mounted) {
                        setState(() => _snapshot = png);
                      }
                    } catch (error) {
                      _updateStatus('snapshot error: $error');
                    }
                  },
                  child: const Text('snapshot'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      final int duration = await _controller.getDuration();
                      if (mounted) {
                        setState(() => _duration = duration);
                      }
                    } catch (error) {
                      _updateStatus('duration error: $error');
                    }
                  },
                  child: const Text('duration'),
                ),
              ],
            ),
            if (_snapshot != null) ...<Widget>[
              const SizedBox(height: 16),
              const Text('Snapshot'),
              Image.memory(_snapshot!, height: 160),
            ],
          ],
        ),
      ),
    );
  }
}
