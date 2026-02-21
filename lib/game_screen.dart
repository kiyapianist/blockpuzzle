import 'dart:math';
import 'package:flutter/material.dart';
import 'game_logic.dart';
import 'menu_screen.dart';
import 'widgets/board_widget.dart';
import 'widgets/block_widget.dart';
import 'sound_manager.dart';

class GameScreen extends StatefulWidget {
  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late GameLogic gameLogic;
  late AnimationController _animationController;
  
  Block? _draggingBlock;
  Offset _dragPosition = Offset.zero;
  bool _isDragging = false;
  List<List<bool>>? _previewShape;
  int _previewRow = -1;
  int _previewCol = -1;
  bool _isValidPlacement = false;
  GlobalKey _boardKey = GlobalKey();
  Offset _dragOffset = Offset.zero;

  String _currentBackground = '';
  final List<String> _backgrounds = [
    'assets2/background/game_bg_1.jpg',
    'assets2/background/game_bg_2.jpg',
    'assets2/background/game_bg_3.jpg',
    'assets2/background/game_bg_4.jpg',
  ];

  bool _gameOverDialogShown = false;
  final Set<Block> _draggingBlocks = {};

  @override
  void initState() {
    super.initState();
    gameLogic = GameLogic();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 200),
    );
    gameLogic.addListener(_onGameUpdate);
    
    // Initialize sound system first
    SoundManager().init().then((_) {
      _selectRandomBackground();
      _startBackgroundMusic();
    });
  }

  void _selectRandomBackground() {
    final random = Random();
    _currentBackground = _backgrounds[random.nextInt(_backgrounds.length)];
  }

  void _startBackgroundMusic() {
    // Ensure music starts playing and doesn't get interrupted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !gameLogic.isGameOver) {
        SoundManager().playBackgroundMusic();
      }
    });
  }

  void _ensureBackgroundMusic() {
    if (!SoundManager().isPlaying && SoundManager().musicEnabled && !gameLogic.isGameOver) {
      SoundManager().playBackgroundMusic();
    }
  }

  void _onGameUpdate() {
    if (mounted) {
      setState(() {});
    }
    
    // Ensure background music continues playing
    _ensureBackgroundMusic();
    
    if (gameLogic.hasMatch) {
      _animationController.forward(from: 0);
    }
    
    // Check for game over - use the new isGameOver property
    if (gameLogic.isGameOver && !_gameOverDialogShown && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showGameOverDialog();
      });
    }
  }

  @override
  void dispose() {
    gameLogic.removeListener(_onGameUpdate);
    _animationController.dispose();
    SoundManager().stopBackgroundMusic();
    _gameOverDialogShown = false;
    _draggingBlocks.clear();
    super.dispose();
  }

  void _resetGame() {
    if (mounted) {
      setState(() {
        gameLogic.resetGame();
        _resetDragState();
        _gameOverDialogShown = false;
        _selectRandomBackground();
      });
    }
    // Restart music after a short delay to ensure game is reset
    Future.delayed(Duration(milliseconds: 300), () {
      _ensureBackgroundMusic();
    });
  }

  void _startDrag(Block block, Offset localPosition, Size blockSize) {
    // Don't allow dragging if game is over
    if (gameLogic.isGameOver) return;
    
    if (mounted) {
      setState(() {
        _draggingBlock = block;
        _isDragging = true;
        _draggingBlocks.add(block);
        _dragOffset = Offset(
          localPosition.dx - blockSize.width / 2,
          localPosition.dy - blockSize.height / 2,
        );
        _updatePlacementPreview(localPosition);
      });
    }
  }

  void _updateDragPosition(Offset position) {
    // Don't update if game is over or not dragging
    if (!_isDragging || !mounted || gameLogic.isGameOver) return;
    
    setState(() {
      _dragPosition = position;
      _updatePlacementPreview(position);
    });
  }

  void _updatePlacementPreview(Offset globalPosition) {
    // Don't update preview if game is over
    if (gameLogic.isGameOver) {
      _clearPreview();
      return;
    }
    
    try {
      final boardRenderBox = _boardKey.currentContext!.findRenderObject() as RenderBox;
      
      // Check if position is within board bounds with proper tolerance
      final boardLocalPosition = boardRenderBox.globalToLocal(globalPosition);
      final boardSize = boardRenderBox.size;
      
      if (boardLocalPosition.dx < 0 || boardLocalPosition.dy < 0 ||
          boardLocalPosition.dx >= boardSize.width || 
          boardLocalPosition.dy >= boardSize.height) {
        _clearPreview();
        return;
      }
      
      final cellSize = boardSize.width / GameLogic.boardSize;
      
      final centerRow = (boardLocalPosition.dy / cellSize).floor();
      final centerCol = (boardLocalPosition.dx / cellSize).floor();
      
      if (_draggingBlock != null) {
        // Calculate top-left position for the block
        final row = centerRow - (_draggingBlock!.height ~/ 2);
        final col = centerCol - (_draggingBlock!.width ~/ 2);
        
        // Ensure preview coordinates are valid
        _previewRow = row.clamp(0, GameLogic.boardSize - _draggingBlock!.height);
        _previewCol = col.clamp(0, GameLogic.boardSize - _draggingBlock!.width);
        _previewShape = _draggingBlock!.shape;
        
        final fitsInBoard = _previewRow >= 0 && 
            _previewCol >= 0 && 
            _previewRow + _draggingBlock!.height <= GameLogic.boardSize && 
            _previewCol + _draggingBlock!.width <= GameLogic.boardSize;
        
        if (fitsInBoard) {
          _isValidPlacement = gameLogic.canPlaceBlock(_draggingBlock!, _previewRow, _previewCol);
          
          if (_isValidPlacement) {
            gameLogic.updateClearancePreview(_draggingBlock!, _previewRow, _previewCol);
          } else {
            gameLogic.clearClearancePreview();
          }
        } else {
          _isValidPlacement = false;
          gameLogic.clearClearancePreview();
        }
      }
    } catch (e) {
      print('Preview update error: $e');
      _clearPreview();
    }
    
    if (mounted) {
      setState(() {});
    }
  }

  void _clearPreview() {
    _previewShape = null;
    _previewRow = -1;
    _previewCol = -1;
    _isValidPlacement = false;
    gameLogic.clearClearancePreview();
  }

  void _placeBlock() {
    // Don't allow placing blocks if game is over
    if (gameLogic.isGameOver) {
      _cancelDrag();
      return;
    }
    
    if (_draggingBlock == null) {
      _cancelDrag();
      return;
    }

    if (_previewRow >= 0 && _previewCol >= 0 && _previewShape != null) {
      final fitsInBoard = _previewRow >= 0 && 
          _previewCol >= 0 && 
          _previewRow + _draggingBlock!.height <= GameLogic.boardSize && 
          _previewCol + _draggingBlock!.width <= GameLogic.boardSize;
      
      if (fitsInBoard && gameLogic.canPlaceBlock(_draggingBlock!, _previewRow, _previewCol)) {
        if (mounted) {
          setState(() {
            gameLogic.placeBlock(_draggingBlock!, _previewRow, _previewCol);
            _resetDragState();
          });
        }
        return;
      }
    }

    final nearestPosition = _findNearestValidPosition();
    if (nearestPosition != null) {
      if (mounted) {
        setState(() {
          gameLogic.placeBlock(_draggingBlock!, nearestPosition.$1, nearestPosition.$2);
          _resetDragState();
        });
      }
      return;
    }

    _cancelDrag();
  }

  (int, int)? _findNearestValidPosition() {
    if (_draggingBlock == null) return null;
    
    final boardRenderBox = _boardKey.currentContext!.findRenderObject() as RenderBox;
    final cellSize = boardRenderBox.size.width / GameLogic.boardSize;
    
    final boardLocalPosition = boardRenderBox.globalToLocal(_dragPosition);
    final centerRow = (boardLocalPosition.dy / cellSize).floor();
    final centerCol = (boardLocalPosition.dx / cellSize).floor();
    
    for (int rowOffset = -1; rowOffset <= 1; rowOffset++) {
      for (int colOffset = -1; colOffset <= 1; colOffset++) {
        final row = centerRow - (_draggingBlock!.height ~/ 2) + rowOffset;
        final col = centerCol - (_draggingBlock!.width ~/ 2) + colOffset;
        
        if (row >= 0 && 
            col >= 0 && 
            row + _draggingBlock!.height <= GameLogic.boardSize && 
            col + _draggingBlock!.width <= GameLogic.boardSize &&
            gameLogic.canPlaceBlock(_draggingBlock!, row, col)) {
          return (row, col);
        }
      }
    }
    
    return null;
  }

  void _resetDragState() {
    if (_draggingBlock != null) {
      _draggingBlocks.remove(_draggingBlock!);
    }
    _draggingBlock = null;
    _isDragging = false;
    _previewShape = null;
    _previewRow = -1;
    _previewCol = -1;
    _dragOffset = Offset.zero;
    _isValidPlacement = false;
    gameLogic.clearClearancePreview();
  }

  void _cancelDrag() {
    if (mounted) {
      setState(() {
        _resetDragState();
      });
    }
  }

  // Build Score Section (formerly ScoreWidget)
  Widget _buildScoreSection(Gradient currentGradient) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: currentGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 5,
          ),
        ],
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          _buildScoreContent(currentGradient),
          if (gameLogic.comboCount > 1)
            Container(
              margin: EdgeInsets.only(top: 8),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.withOpacity(0.4),
                    Colors.orange.withOpacity(0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.amber.withOpacity(0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, color: Colors.amber, size: 18),
                SizedBox(width: 6),
                Text(
                  'COMBO x${gameLogic.comboCount}!',
                  style: TextStyle(
                    color: Colors.amber,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 2,
                        offset: Offset(1, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreContent(Gradient? backgroundGradient) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: backgroundGradient,
        color: backgroundGradient == null ? Colors.black.withOpacity(0.05) : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildScoreCard(
            title: 'SCORE',
            value: gameLogic.score.toString(),
            valueColor: Colors.white,
          ),
          
          _buildScoreCard(
            title: 'BEST SCORE',
            value: gameLogic.bestScore.toString(),
            valueColor: Colors.amber,
          ),
          
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.15),
                  Colors.white.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              onPressed: _resetGame,
              icon: Icon(Icons.refresh, color: Colors.white.withOpacity(0.9)),
              tooltip: 'Restart Game',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreCard({
    required String title,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 3,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build Next Blocks Section (formerly NextBlocksWidget) - FIXED OVERFLOW
  Widget _buildNextBlocksSection(Gradient currentGradient) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: currentGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 5,
          ),
        ],
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: _buildNextBlocksContent(currentGradient),
    );
  }

  Widget _buildNextBlocksContent(Gradient? backgroundGradient) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: backgroundGradient,
        color: backgroundGradient == null ? Colors.black.withOpacity(0.05) : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: 200),
            child: Text(
              'Next Blocks', 
              style: TextStyle(
                color: Colors.white.withOpacity(0.9), 
                fontSize: 16, 
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    color: Colors.black,
                    blurRadius: 2,
                    offset: Offset(1, 1),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          SizedBox(height: 8),
          // FIXED: Use flexible height for the blocks row
          Container(
            height: 100, // Fixed height for consistency
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (int i = 0; i < gameLogic.nextBlocks.length; i++)
                  if (i < gameLogic.nextBlocks.length)
                    _buildDraggableBlock(gameLogic.nextBlocks[i], i),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraggableBlock(Block block, int index) {
    // FIXED: Use standard cell size for all blocks in the next blocks section
    final standardCellSize = 20.0; // Standard size for next blocks
    final isDragging = _draggingBlocks.contains(block);
    
    // Calculate block dimensions based on its shape
    final blockWidth = block.width * standardCellSize;
    final blockHeight = block.height * standardCellSize;
    
    // Determine container size - make it proportional to the block
    final maxDimension = max(blockWidth, blockHeight);
    final containerSize = maxDimension + 20; // Add padding
    
    return Container(
      key: ValueKey('next_block_${block.hashCode}_$index'),
      width: containerSize,
      height: containerSize,
      margin: EdgeInsets.symmetric(horizontal: 4),
      child: Draggable<Block>(
        data: block,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Container(),
        onDragStarted: () {
          setState(() {
            _draggingBlocks.add(block);
          });
          
          final RenderBox renderBox = context.findRenderObject() as RenderBox;
          final localPosition = renderBox.globalToLocal(Offset.zero);
          _startDrag(block, localPosition, Size(containerSize, containerSize));
        },
        onDragEnd: (details) {
          setState(() {
            _draggingBlocks.remove(block);
          });
          _placeBlock();
        },
        onDraggableCanceled: (velocity, offset) {
          setState(() {
            _draggingBlocks.remove(block);
          });
          _cancelDrag();
        },
        childWhenDragging: Opacity(
          opacity: 0.2,
          child: Container(
            width: containerSize,
            height: containerSize,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.arrow_upward,
                color: Colors.white.withOpacity(0.5),
                size: 24,
              ),
            ),
          ),
        ),
        child: AnimatedOpacity(
          duration: Duration(milliseconds: 200),
          opacity: isDragging ? 0.3 : 1.0,
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Container(
              width: containerSize,
              height: containerSize,
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.15),
                    Colors.white.withOpacity(0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: BlockWidget(
                  block: block,
                  cellSize: standardCellSize, // Use standard size
                  onTap: null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showGameOverDialog() {
    if (_gameOverDialogShown) return;
    
    _gameOverDialogShown = true;
    
    SoundManager().playGameOverSound();
    SoundManager().pauseBackgroundMusic();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(20),
        child: Container(
          width: double.maxFinite,
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Color(0xFF1a1a2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Text(
                'Week\'s New Best Score',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              
              SizedBox(height: 16),
              
              // Main Score
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: Color(0xFF16213e),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.blueAccent.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Text(
                  '${gameLogic.score}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
              
              SizedBox(height: 24),
              
              // Score Breakdown
              _buildScoreRow('Best Score', '${gameLogic.bestScore}'),
              SizedBox(height: 12),
              
              _buildScoreRow('Today', '${gameLogic.score}'),
              SizedBox(height: 12),
              
              _buildScoreRow('This Week', '${gameLogic.score}'),
              SizedBox(height: 12),
              
              _buildScoreRow('This Month', '${gameLogic.score}'),
              SizedBox(height: 12),
              
              _buildScoreRow('All Time', '${gameLogic.bestScore}'),
              
              SizedBox(height: 30),
              
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0ea5e9), Color(0xFF0284c7)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.3),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _resetGameWithDialogCleanup();
                        },
                        child: Text(
                          'NEW GAME',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF475569), Color(0xFF334155)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _goToMainMenu();
                        },
                        child: Text(
                          'MAIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              // New High Score Indicator
              if (gameLogic.score > gameLogic.bestScore)
                Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.green,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.emoji_events, color: Colors.yellow, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'New High Score!',
                          style: TextStyle(
                            color: Colors.yellow,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ).then((value) {
      _gameOverDialogShown = false;
    });
  }

  Widget _buildScoreRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _resetGameWithDialogCleanup() {
    _gameOverDialogShown = false;
    _resetGame();
  }

  void _goToMainMenu() {
    _gameOverDialogShown = false;
    SoundManager().stopBackgroundMusic();
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => MenuScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentGradient = _getBackgroundGradient();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: currentGradient,
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Score section with theme matching
                  _buildScoreSection(currentGradient),
                  
                  // Game board section
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.black.withOpacity(0.5),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.6),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(2),
                          child: DragTarget<Block>(
                            onWillAccept: (block) => _isDragging && !gameLogic.isGameOver,
                            onAcceptWithDetails: (details) {
                              _placeBlock();
                            },
                            onMove: (details) {
                              _updateDragPosition(details.offset);
                            },
                            onLeave: (data) {
                              if (mounted) {
                                setState(() {
                                  _previewShape = null;
                                  _previewRow = -1;
                                  _previewCol = -1;
                                  _isValidPlacement = false;
                                  gameLogic.clearClearancePreview();
                                });
                              }
                            },
                            builder: (context, candidateData, rejectedData) {
                              return MouseRegion(
                                cursor: _isDragging && !gameLogic.isGameOver 
                                    ? SystemMouseCursors.grabbing 
                                    : SystemMouseCursors.basic,
                                onHover: (event) {
                                  if (_isDragging && !gameLogic.isGameOver) {
                                    _updateDragPosition(event.position);
                                  }
                                },
                                child: GestureDetector(
                                  onPanUpdate: (details) {
                                    if (_isDragging && !gameLogic.isGameOver) {
                                      _updateDragPosition(details.globalPosition);
                                    }
                                  },
                                  onPanEnd: (details) {
                                    if (_isDragging && !gameLogic.isGameOver) {
                                      _placeBlock();
                                    }
                                  },
                                  child: Stack(
                                    children: [
                                      BoardWidget(
                                        key: _boardKey,
                                        board: gameLogic.board,
                                        animationController: _animationController,
                                        previewShape: _previewShape,
                                        previewRow: _previewRow,
                                        previewCol: _previewCol,
                                        isValidPlacement: _isValidPlacement,
                                        previewColor: _draggingBlock?.color,
                                        activeAnimations: gameLogic.activeAnimations,
                                        potentialMatches: gameLogic.potentialMatches,
                                        showPreview: gameLogic.showPreview,
                                        pointPopups: gameLogic.pointPopups,        
                                        comboIndicators: gameLogic.comboIndicators,
                                        clearancePreview: gameLogic.clearancePreview,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // Next blocks section with theme matching
                  _buildNextBlocksSection(currentGradient),
                ],
              ),
            ),
          ),
        ],
      ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.7),
                Colors.transparent,
              ],
            ),
          ),
        ),
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            child: Icon(Icons.arrow_back, color: Colors.white),
          ),
          onPressed: () {
            _showExitConfirmation();
          },
        ),
        title: Text(
          'Block Puzzle',
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold,
            fontSize: 20,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 4,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            child: IconButton(
              icon: Icon(
                SoundManager().musicEnabled ? Icons.music_note : Icons.music_off,
                color: Colors.white,
              ),
              onPressed: () {
                _showMusicSelectionDialog();
              },
            ),
          ),
          Container(
            margin: EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            child: IconButton(
              icon: Icon(Icons.wallpaper, color: Colors.white),
              onPressed: () {
                _changeBackground();
              },
            ),
          ),
        ],
      ),
    );
  }

  Gradient _getBackgroundGradient() {
    switch (_currentBackground) {
      case 'assets2/background/game_bg_1.jpg':
        return LinearGradient(
          colors: [
            Color(0xFF0f0c29),
            Color(0xFF302b63),
            Color(0xFF24243e),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.5, 1.0],
        );
      case 'assets2/background/game_bg_2.jpg':
        return LinearGradient(
          colors: [
            Color(0xFF1a2a6c),
            Color(0xFFb21f1f),
            Color(0xFFfdbb2d),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.6, 1.0],
        );
      case 'assets2/background/game_bg_3.jpg':
        return LinearGradient(
          colors: [
            Color(0xFF141E30),
            Color(0xFF243B55),
            Color(0xFF0F2027),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.7, 1.0],
        );
      case 'assets2/background/game_bg_4.jpg':
        return LinearGradient(
          colors: [
            Color(0xFF3a1c71),
            Color(0xFFd76d77),
            Color(0xFFffaf7b),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.5, 1.0],
        );
      default:
        return LinearGradient(
          colors: [
            Color(0xFF0f0c29),
            Color(0xFF302b63),
            Color(0xFF24243e),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  void _changeBackground() {
    setState(() {
      _selectRandomBackground();
    });
  }

  void _showExitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF16213e).withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.3), width: 2),
        ),
        title: Text(
          'Exit Game?',
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 3,
                offset: Offset(1, 1),
              ),
            ],
          ),
        ),
        content: Text(
          'Your current progress will be lost. Are you sure you want to return to the main menu?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'CANCEL', 
                style: TextStyle(color: Colors.white70)
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.red, Colors.redAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () {
                SoundManager().stopBackgroundMusic();
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => MenuScreen()),
                );
              },
              child: Text(
                'EXIT', 
                style: TextStyle(color: Colors.white)
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMusicSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Color(0xFF16213e).withOpacity(0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.white.withOpacity(0.3), width: 2),
            ),
            title: Text(
              'Music Settings',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    color: Colors.black,
                    blurRadius: 3,
                    offset: Offset(1, 1),
                  ),
                ],
              ),
            ),
            content: Container(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(
                      SoundManager().musicEnabled ? Icons.music_note : Icons.music_off,
                      color: SoundManager().musicEnabled ? Colors.green : Colors.red,
                    ),
                    title: Text(
                      'Music',
                      style: TextStyle(color: Colors.white),
                    ),
                    trailing: Switch(
                      value: SoundManager().musicEnabled,
                      onChanged: (value) {
                        setDialogState(() {
                          SoundManager().toggleMusic(value);
                        });
                        setState(() {});
                      },
                      activeColor: Colors.green,
                      inactiveThumbColor: Colors.red,
                    ),
                  ),
                  
                  Divider(color: Colors.white.withOpacity(0.3)),
                  
                  if (SoundManager().musicEnabled) ...[
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        'Select Track:',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    
                    Container(
                      height: 200,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: SoundManager().musicTracks.length,
                        itemBuilder: (context, index) {
                          final isCurrentTrack = index == SoundManager().currentMusicIndex;
                          
                          return Card(
                            color: isCurrentTrack ? Colors.blue.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
                            margin: EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: Icon(
                                isCurrentTrack ? Icons.play_arrow : Icons.music_note,
                                color: isCurrentTrack ? Colors.amber : Colors.white70,
                              ),
                              title: Text(
                                'Track ${index + 1}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: isCurrentTrack ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              subtitle: Text(
                                _getTrackName(SoundManager().musicTracks[index]),
                                style: TextStyle(color: Colors.white70),
                              ),
                              trailing: isCurrentTrack 
                                  ? Icon(Icons.check, color: Colors.green)
                                  : null,
                              onTap: () {
                                setDialogState(() {
                                  SoundManager().switchMusicTrack(index);
                                });
                                setState(() {});
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ] else ...[
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Text(
                        'Enable music to select tracks',
                        style: TextStyle(
                          color: Colors.white54,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue, Colors.blueAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'CLOSE',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _getTrackName(String trackPath) {
    final fileName = trackPath.split('/').last;
    final nameWithoutExtension = fileName.split('.').first;
    
    final words = nameWithoutExtension.split(RegExp(r'[_\-\s]+'));
    final formattedName = words.map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
    
    return formattedName;
  }
}