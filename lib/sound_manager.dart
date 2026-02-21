import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();
  factory SoundManager() => _instance;
  SoundManager._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();
  bool _soundsEnabled = true;
  bool _musicEnabled = true;
  bool _isInitialized = false;
  
  // Music management variables
  int _currentMusicIndex = 0;
  static const List<String> _musicFiles = [
    'sounds/CalmPuzzleIntro.mp3',
    'sounds/cinematic.mp3',
    'sounds/inside-you.mp3',
    'sounds/spring-game.mp3',
  ];

  // Sound effect files
  static const List<String> _soundFiles = [
    'sounds/bubble-pop-02-293341.mp3',    // 0: Place sound
    'sounds/clear-combo-1-394489.mp3',    // 1: Row clear
    'sounds/clear-combo-5-394488.mp3',    // 2: Column clear
    'sounds/clear-combo-7-394494.mp3',    // 3: Square clear
    'sounds/negative_beeps-6008.mp3',     // 4: Game over
    'sounds/christmas-holidays-short-266637.mp3', // 5: High score
  ];

  // Add these getters for UI
  List<String> get musicTracks => _musicFiles;
  int get currentMusicIndex => _currentMusicIndex;
  bool get soundsEnabled => _soundsEnabled;
  bool get musicEnabled => _musicEnabled;
  bool get isInitialized => _isInitialized;
  
  // Add isPlaying property with safe check
  bool get isPlaying {
    try {
      return _musicPlayer.state == PlayerState.playing;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking music player state: $e');
      }
      return false;
    }
  }

  Future<void> init() async {
    if (_isInitialized) return;
    
    try {
      // Set reasonable default volumes
      await _audioPlayer.setVolume(0.7);
      await _musicPlayer.setVolume(0.5);
      
      // Set up music completion listener - FIXED API
      _musicPlayer.onPlayerComplete.listen((event) {
        if (kDebugMode) {
          print('Music track finished, playing next track...');
        }
        _playNextTrack();
      });
      
      // Set up error handlers - FIXED: Use onError instead of onPlayerError
      _audioPlayer.onLog.listen((event) {
        if (kDebugMode) {
          print('Audio player log: $event');
        }
      });
      
      _musicPlayer.onLog.listen((event) {
        if (kDebugMode) {
          print('Music player log: $event');
        }
      });
      
      _isInitialized = true;
      
      if (kDebugMode) {
        print('SoundManager initialized with ${_musicFiles.length} music tracks and ${_soundFiles.length} sound effects');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing SoundManager: $e');
      }
      _isInitialized = false;
    }
  }

  // Play specific music track by index
  Future<void> playMusicTrack(int trackIndex) async {
    if (!_musicEnabled || !_isInitialized) return;
    
    if (trackIndex < 0 || trackIndex >= _musicFiles.length) {
      if (kDebugMode) {
        print('Invalid track index: $trackIndex');
      }
      return;
    }

    try {
      _currentMusicIndex = trackIndex;
      await _musicPlayer.stop();
      await _musicPlayer.setReleaseMode(ReleaseMode.release);
      
      final source = AssetSource(_musicFiles[trackIndex]);
      await _musicPlayer.play(source);
      
      if (kDebugMode) {
        print('Playing music track: ${_getMusicName(trackIndex)}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error playing music track $trackIndex: $e');
      }
    }
  }

  // Play next track automatically when current finishes
  void _playNextTrack() {
    final nextIndex = (_currentMusicIndex + 1) % _musicFiles.length;
    Future.delayed(Duration.zero, () {
      playMusicTrack(nextIndex);
    });
  }

  // Switch to next music track manually
  Future<void> playNextMusic() async {
    final nextIndex = (_currentMusicIndex + 1) % _musicFiles.length;
    await playMusicTrack(nextIndex);
  }

  // Switch to previous music track manually
  Future<void> playPreviousMusic() async {
    final prevIndex = (_currentMusicIndex - 1) % _musicFiles.length;
    await playMusicTrack(prevIndex < 0 ? _musicFiles.length - 1 : prevIndex);
  }

  // Get user-friendly music name
  String _getMusicName(int index) {
    try {
      final fileName = _musicFiles[index].split('/').last;
      final nameWithoutExtension = fileName.split('.').first;
      
      final words = nameWithoutExtension.split(RegExp(r'[_\-\s]+'));
      final formattedName = words.map((word) {
        if (word.isEmpty) return word;
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      }).join(' ');
      
      return formattedName;
    } catch (e) {
      return 'Track ${index + 1}';
    }
  }

  // Get current music name for UI
  String get currentMusicName => _getMusicName(_currentMusicIndex);

  // Background music methods
  Future<void> playBackgroundMusic() async {
    if (!_musicEnabled || !_isInitialized) return;
    
    try {
      if (!isPlaying) {
        await playMusicTrack(_currentMusicIndex);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error playing background music: $e');
      }
    }
  }

  Future<void> stopBackgroundMusic() async {
    if (!_isInitialized) return;
    
    try {
      await _musicPlayer.stop();
      if (kDebugMode) {
        print('Background music stopped');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping background music: $e');
      }
    }
  }

  Future<void> pauseBackgroundMusic() async {
    if (!_isInitialized) return;
    
    try {
      await _musicPlayer.pause();
      if (kDebugMode) {
        print('Background music paused');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error pausing background music: $e');
      }
    }
  }

  Future<void> resumeBackgroundMusic() async {
    if (!_musicEnabled || !_isInitialized) return;
    
    try {
      if (_musicPlayer.state == PlayerState.paused) {
        await _musicPlayer.resume();
        if (kDebugMode) {
          print('Background music resumed');
        }
      } else {
        await playBackgroundMusic();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error resuming background music: $e');
      }
      await playBackgroundMusic();
    }
  }

  // Safe sound playing with fallback
  Future<void> _playSafeSound(int soundIndex) async {
    if (!_soundsEnabled || !_isInitialized || soundIndex < 0 || soundIndex >= _soundFiles.length) {
      return;
    }
    
    try {
      await _audioPlayer.stop(); // Stop any currently playing sound
      await _audioPlayer.play(AssetSource(_soundFiles[soundIndex]));
    } catch (e) {
      if (kDebugMode) {
        print('Error playing sound index $soundIndex: $e');
      }
    }
  }

  // Sound effects methods
  Future<void> playRowClearSound() async {
    await _playSafeSound(1);
  }

  Future<void> playColumnClearSound() async {
    await _playSafeSound(2);
  }

  Future<void> playSquareClearSound() async {
    await _playSafeSound(3);
  }

  Future<void> playPlaceSound() async {
    await _playSafeSound(0);
  }

  Future<void> playGameOverSound() async {
    await _playSafeSound(4);
  }

  Future<void> playHighScoreSound() async {
    await _playSafeSound(5);
  }

  // Toggle methods
  void toggleSounds(bool enabled) {
    _soundsEnabled = enabled;
    if (kDebugMode) {
      print('Sounds ${enabled ? 'enabled' : 'disabled'}');
    }
  }

  void toggleMusic(bool enabled) {
    _musicEnabled = enabled;
    if (!enabled) {
      stopBackgroundMusic();
    } else if (_isInitialized) {
      Future.delayed(Duration.zero, () {
        playBackgroundMusic();
      });
    }
    if (kDebugMode) {
      print('Music ${enabled ? 'enabled' : 'disabled'}');
    }
  }

  // Method to switch music without stopping (for UI)
  void switchMusicTrack(int trackIndex) {
    if (trackIndex >= 0 && trackIndex < _musicFiles.length) {
      if (_musicEnabled && _isInitialized) {
        Future.delayed(Duration.zero, () {
          playMusicTrack(trackIndex);
        });
      } else {
        _currentMusicIndex = trackIndex;
      }
    }
  }

  // Volume control methods
  Future<void> setMusicVolume(double volume) async {
    if (!_isInitialized) return;
    
    try {
      await _musicPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      if (kDebugMode) {
        print('Error setting music volume: $e');
      }
    }
  }

  Future<void> setSoundVolume(double volume) async {
    if (!_isInitialized) return;
    
    try {
      await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      if (kDebugMode) {
        print('Error setting sound volume: $e');
      }
    }
  }

  void dispose() {
    _isInitialized = false;
    _audioPlayer.dispose();
    _musicPlayer.dispose();
  }
}