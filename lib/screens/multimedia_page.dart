import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';

class MultimediaPage extends StatefulWidget {
  const MultimediaPage({super.key});

  @override
  State<MultimediaPage> createState() => _MultimediaPageState();
}

class _MultimediaPageState extends State<MultimediaPage> {
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  XFile? _image;
  int? _imageSize; // Bonus 2 : taille du fichier en octets
  String? _audioPath;
  bool _recording = false;
  bool _busy = false;
  Timer? _timer; // Bonus 3 : compteur de durée
  int _seconds = 0;

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // Bonus 5 : permission définitivement refusée -> bouton vers les réglages.
  // On propose, on n'ouvre pas les réglages automatiquement.
  void _showSettingsMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Microphone refusé définitivement. Activez-le dans les réglages.',
        ),
        action: SnackBarAction(
          label: 'Réglages',
          onPressed: () => openAppSettings(),
        ),
      ),
    );
  }

  Future<void> _chooseImage(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final XFile? selected = await _picker.pickImage(
        source: source,
        imageQuality: 75,
      );
      if (!mounted) return;
      if (selected == null) {
        _message('Sélection annulée.');
      } else {
        final size = await selected.length(); // Bonus 2
        if (!mounted) return;
        setState(() {
          _image = selected;
          _imageSize = size;
        });
      }
    } catch (e) {
      _message('Impossible de récupérer l’image : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Bonus 1 : effacer l'image.
  void _clearImage() {
    setState(() {
      _image = null;
      _imageSize = null;
    });
  }

  // Bonus 3 : démarre le compteur (une seconde à la fois).
  void _startTimer() {
    _timer?.cancel();
    _seconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  String get _duration {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _startRecording() async {
    if (_busy || _recording) return;
    setState(() => _busy = true);
    try {
      // Sur mobile, permission_handler permet de gérer le refus.
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        final status = await Permission.microphone.request();
        if (status.isPermanentlyDenied) {
          _showSettingsMessage(); // Bonus 5
          return;
        }
        if (!status.isGranted) {
          _message('Microphone non autorisé.');
          return;
        }
      }
      if (!await _recorder.hasPermission()) {
        _message('Autorisation microphone indisponible.');
        return;
      }
      // Sur le Web, record utilise une autre gestion du média.
      if (kIsWeb) {
        _message('Enregistrement à tester sur Android/iOS.');
        return;
      }
      final path = '${Directory.systemTemp.path}/question_emsi.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (mounted) {
        setState(() => _recording = true);
        _startTimer(); // Bonus 3
      }
    } catch (e) {
      _message('Enregistrement impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    _timer?.cancel();
    try {
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _audioPath = path;
      });
      _message(path == null
          ? 'Aucun fichier enregistré.'
          : 'Question vocale enregistrée ($_duration).');
    } catch (e) {
      _message('Erreur lors de l’arrêt : $e');
      if (mounted) setState(() => _recording = false);
    }
  }

  Future<void> _playAudio() async {
    if (_audioPath == null) return;
    try {
      await _player.stop();
      await _player.play(DeviceFileSource(_audioPath!));
    } catch (e) {
      _message('Lecture impossible : $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Bonus 4 : pendant un enregistrement, le retour arrête proprement
    // l'enregistrement avant de quitter la page.
    return PopScope(
      canPop: !_recording,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _stopRecording();
        if (!context.mounted) return;
        Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Espace multimédia')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Image', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ElevatedButton.icon(
                onPressed:
                    _busy ? null : () => _chooseImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Prendre une photo'),
              ),
              OutlinedButton.icon(
                onPressed:
                    _busy ? null : () => _chooseImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galerie'),
              ),
              if (_image != null)
                TextButton.icon(
                  onPressed: _clearImage,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Effacer l’image'),
                ),
            ]),
            const SizedBox(height: 12),
            if (_image != null) ...[
              kIsWeb
                  ? Image.network(_image!.path, height: 190)
                  : Image.file(File(_image!.path), height: 190),
              const SizedBox(height: 8),
              Text('Fichier : ${_image!.name}'),
              if (_imageSize != null) Text('Taille : $_imageSize octets'),
            ],
            const Divider(height: 40),
            const Text('Question vocale', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _busy
                  ? null
                  : (_recording ? _stopRecording : _startRecording),
              icon: Icon(_recording ? Icons.stop : Icons.mic),
              label: Text(_recording ? 'Arrêter' : 'Enregistrer'),
            ),
            if (_recording)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Enregistrement en cours : $_duration',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            if (_audioPath != null)
              OutlinedButton.icon(
                onPressed: _playAudio,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Écouter l’enregistrement'),
              ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
