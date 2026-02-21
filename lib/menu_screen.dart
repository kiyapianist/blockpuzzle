import 'package:flutter/material.dart';
import 'dart:math';
import 'game_screen.dart';
import 'sound_manager.dart';

// ----------------------------------------------------------
// MENU SCREEN
// ----------------------------------------------------------
class MenuScreen extends StatefulWidget {
  @override
  _MenuScreenState createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with SingleTickerProviderStateMixin {
  bool _soundEffectsEnabled = true;
  bool _musicEnabled = true;

  @override
  void initState() {
    super.initState();
    _soundEffectsEnabled = SoundManager().soundsEnabled;
    _musicEnabled = SoundManager().musicEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0A0E21), // Deep space blue instead of pure black
      body: Stack(
        children: [
          const FloatingBlocksBackground(),
          // Gradient overlay for better contrast
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A0E21).withOpacity(0.7),
                  Color(0xFF1A237E).withOpacity(0.4),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildTitle(),
                  const SizedBox(height: 70),
                  _buildButton(
                    label: "Play Game",
                    icon: Icons.play_arrow_rounded,
                    color: Color(0xFF00E5FF), // Bright cyan
                    glowColor: Color(0xFF00E5FF).withOpacity(0.6),
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => GameScreen(),
                          transitionsBuilder: (_, anim, __, child) =>
                              FadeTransition(opacity: anim, child: child),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  _buildButton(
                    label: "Settings",
                    icon: Icons.settings_rounded,
                    color: Color(0xFFFF4081), // Bright pink
                    glowColor: Color(0xFFFF4081).withOpacity(0.6),
                    onTap: () => _showSettingsDialog(context),
                  ),
                  const SizedBox(height: 18),
                  _buildButton(
                    label: "How to Play",
                    icon: Icons.help_outline_rounded,
                    color: Color(0xFF76FF03), // Bright lime green
                    glowColor: Color(0xFF76FF03).withOpacity(0.6),
                    onTap: () => _showHowToPlayDialog(context),
                  ),
                  const SizedBox(height: 70),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // TITLE
  // ----------------------------------------------------------
  Widget _buildTitle() {
    return Column(
      children: [
        Text(
          "BLOCK",
          style: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 8,
            shadows: [
              Shadow(
                color: Color(0xFF00E5FF).withOpacity(0.8),
                blurRadius: 20,
                offset: Offset(0, 0),
              ),
            ],
          ),
        ),
        Text(
          "PUZZLE",
          style: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: Color(0xFF00E5FF), // Bright cyan
            letterSpacing: 8,
            shadows: [
              Shadow(
                color: Color(0xFF00E5FF).withOpacity(0.6),
                blurRadius: 25,
                offset: Offset(0, 0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 4,
          width: 140,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF00E5FF), Color(0xFFFF4081)],
              stops: [0.3, 0.7],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // BUTTON
  // ----------------------------------------------------------
  Widget _buildButton({
    required String label,
    required IconData icon,
    required Color color,
    required Color glowColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 70, // Slightly taller for better presence
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
          Colors.white.withOpacity(0.15),
          Colors.white.withOpacity(0.05),
        ]),
        borderRadius: BorderRadius.circular(25), // More rounded
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: glowColor,
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onTap,
          splashColor: color.withOpacity(0.3),
          highlightColor: color.withOpacity(0.1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 28),
              SizedBox(width: 15),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: Offset(1, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // FOOTER
  // ----------------------------------------------------------
  Widget _buildFooter() {
    return Column(
      children: [
        Text(
          "Strategic block matching for maximum points",
          style: TextStyle(
            color: Colors.white70, 
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: 100,
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF00E5FF), Color(0xFFFF4081)],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 12),
        Text("v1.0.0", style: TextStyle(color: Colors.white54, fontSize: 14)),
      ],
    );
  }

  // ----------------------------------------------------------
  // SETTINGS DIALOG
  // ----------------------------------------------------------
  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Color(0xFF1A237E).withOpacity(0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: BorderSide(color: Color(0xFFFF4081).withOpacity(0.5), width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(25.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFFFF4081).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.settings_rounded, color: Color(0xFFFF4081), size: 36),
              ),
              const SizedBox(height: 15),
              Text("SETTINGS",
                  style: TextStyle(
                    color: Colors.white, 
                    fontSize: 24, 
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  )),
              const SizedBox(height: 25),
              _buildSwitch("Sound Effects", _soundEffectsEnabled, (val) {
                setState(() => _soundEffectsEnabled = val);
                SoundManager().toggleSounds(val);
              }),
              const SizedBox(height: 18),
              _buildSwitch("Background Music", _musicEnabled, (val) {
                setState(() => _musicEnabled = val);
                SoundManager().toggleMusic(val);
              }),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFFF4081),
                  foregroundColor: Colors.white,
                  elevation: 8,
                  shadowColor: Color(0xFFFF4081).withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text("APPLY", 
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitch(String title, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, 
            style: TextStyle(
              color: Colors.white, 
              fontSize: 16,
              fontWeight: FontWeight.w600,
            )),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Color(0xFFFF4081),
            activeTrackColor: Color(0xFFFF4081).withOpacity(0.5),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // HOW TO PLAY DIALOG
  // ----------------------------------------------------------
  void _showHowToPlayDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Color(0xFF1A237E).withOpacity(0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: BorderSide(color: Color(0xFF76FF03).withOpacity(0.5), width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(25.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(0xFF76FF03).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.help_outline_rounded, color: Color(0xFF76FF03), size: 36),
                ),
                const SizedBox(height: 15),
                Text("HOW TO PLAY",
                    style: TextStyle(
                      color: Colors.white, 
                      fontSize: 24, 
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    )),
                const SizedBox(height: 25),
                _buildInstruction("1. Select blocks from the bottom panel."),
                _buildInstruction("2. Place them strategically on the grid."),
                _buildInstruction("3. Clear rows, columns, or 3x3 areas to score."),
                _buildInstruction("4. The game ends when no moves remain."),
                const SizedBox(height: 30),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF76FF03),
                    foregroundColor: Colors.black,
                    elevation: 8,
                    shadowColor: Color(0xFF76FF03).withOpacity(0.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text("GOT IT", 
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstruction(String text) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF76FF03), size: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white, 
                fontSize: 15, 
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------
// FLOATING BLOCKS BACKGROUND (Enhanced)
// ----------------------------------------------------------

class _FloatingBlock {
  Offset position;
  Offset velocity;
  double size;
  Color color;
  double rotationSpeed;
  double angle;

  _FloatingBlock({
    required this.position,
    required this.velocity,
    required this.size,
    required this.color,
    required this.rotationSpeed,
    required this.angle,
  });
}

class FloatingBlocksBackground extends StatefulWidget {
  const FloatingBlocksBackground({super.key});

  @override
  _FloatingBlocksBackgroundState createState() => _FloatingBlocksBackgroundState();
}

class _FloatingBlocksBackgroundState extends State<FloatingBlocksBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final Random _random = Random();
  final List<_FloatingBlock> _blocks = [];
  final int _blockCount = 18;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Duration(milliseconds: 16))
      ..addListener(_updatePositions)
      ..repeat();

    // More vibrant colors for the floating blocks
    final vibrantColors = [
      Color(0xFF00E5FF).withOpacity(0.25), // Cyan
      Color(0xFFFF4081).withOpacity(0.25), // Pink
      Color(0xFF76FF03).withOpacity(0.25), // Lime
      Color(0xFFFFD600).withOpacity(0.25), // Yellow
      Color(0xFF651FFF).withOpacity(0.25), // Purple
    ];

    for (int i = 0; i < _blockCount; i++) {
      _blocks.add(_FloatingBlock(
        position: Offset(_random.nextDouble() * 400, _random.nextDouble() * 800),
        velocity: Offset((_random.nextDouble() - 0.5) * 1.5, (_random.nextDouble() - 0.5) * 1.5),
        size: 25 + _random.nextDouble() * 40,
        color: vibrantColors[i % vibrantColors.length],
        rotationSpeed: (_random.nextDouble() - 0.5) * 0.02,
        angle: _random.nextDouble() * pi * 2,
      ));
    }
  }

  void _updatePositions() {
    final screenSize = MediaQuery.of(context).size;

    setState(() {
      for (var b in _blocks) {
        b.position += b.velocity;
        b.angle += b.rotationSpeed;

        // bounce at edges
        if (b.position.dx < 0 || b.position.dx > screenSize.width - b.size) {
          b.velocity = Offset(-b.velocity.dx, b.velocity.dy);
        }
        if (b.position.dy < 0 || b.position.dy > screenSize.height - b.size) {
          b.velocity = Offset(b.velocity.dx, -b.velocity.dy);
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BlocksPainter(_blocks),
      child: Container(),
    );
  }
}

class _BlocksPainter extends CustomPainter {
  final List<_FloatingBlock> blocks;
  _BlocksPainter(this.blocks);

  @override
  void paint(Canvas canvas, Size size) {
    for (var b in blocks) {
      // Outer glow
      final glowPaint = Paint()
        ..color = b.color.withOpacity(0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12);

      // Main block
      final blockPaint = Paint()
        ..color = b.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4);

      canvas.save();
      canvas.translate(b.position.dx + b.size / 2, b.position.dy + b.size / 2);
      canvas.rotate(b.angle);
      
      // Draw glow first
      final glowRect = Rect.fromCenter(center: Offset(0, 0), width: b.size * 1.3, height: b.size * 1.3);
      canvas.drawRRect(RRect.fromRectAndRadius(glowRect, Radius.circular(8)), glowPaint);
      
      // Then draw main block
      final rect = Rect.fromCenter(center: Offset(0, 0), width: b.size, height: b.size);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(6)), blockPaint);
      
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}