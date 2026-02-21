import 'package:flutter/material.dart';
import 'dart:async';
import 'sound_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Block {
  final List<List<bool>> shape;
  final Color color;
  final String id;

  Block(this.shape, this.color, {String? id}) : id = id ?? _generateId();

  static String _generateId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }

  int get width => shape.isNotEmpty ? shape[0].length : 0;
  int get height => shape.length;

  int get squareCount {
    int count = 0;
    for (int r = 0; r < height; r++) {
      for (int c = 0; c < width; c++) {
        if (shape[r][c]) count++;
      }
    }
    return count;
  }

  int get colorValue {
    final colors = [
      const Color(0xFFe76f51),
      const Color(0xFF2a9d8f),
      const Color(0xFFe9c46a),
      const Color(0xFFf4a261),
      const Color(0xFF264653),
      const Color(0xFF8ac926),
      const Color(0xFFff595e),
      const Color(0xFF7209b7),
      const Color(0xFFf72585),
      const Color(0xFF4cc9f0),
    ];
    final index = colors.indexOf(color);
    return index >= 0 ? index + 1 : 1;
  }

  // Kept in case you want rotation later — currently unused for placement
  Block rotated(int quarters) {
    if (quarters % 4 == 0) return this;

    List<List<bool>> rotatedShape = shape;
    for (int i = 0; i < quarters % 4; i++) {
      rotatedShape = _rotateMatrix(rotatedShape);
    }
    return Block(rotatedShape, color, id: id);
  }

  List<List<bool>> _rotateMatrix(List<List<bool>> matrix) {
    if (matrix.isEmpty) return [];
    final rows = matrix.length;
    final cols = matrix[0].length;
    final newMatrix = List.generate(cols, (i) => List.generate(rows, (j) => false));

    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        newMatrix[j][rows - 1 - i] = matrix[i][j];
      }
    }
    return newMatrix;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Block && other.color == color && _shapesEqual(other.shape, shape);

  bool _shapesEqual(List<List<bool>> a, List<List<bool>> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].length != b[i].length) return false;
      for (int j = 0; j < a[i].length; j++) {
        if (a[i][j] != b[i][j]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(color, shape.toString(), id);
}

// ────────────────────────────────────────────────
//  Enums, Popup, Animation, Match classes
// ────────────────────────────────────────────────

enum PointType {
  placement,
  rowClear,
  columnClear,
  squareClear,
  multiClear,
  combo,
}

class PointPopup {
  final int points;
  final Offset position;
  final DateTime startTime;
  final Duration duration;
  final bool isCombo;
  final PointType type;

  PointPopup({
    required this.points,
    required this.position,
    required this.startTime,
    this.duration = const Duration(milliseconds: 2500),
    this.isCombo = false,
    this.type = PointType.placement,
  });

  double get progress {
    final elapsed = DateTime.now().difference(startTime);
    return (elapsed.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  bool get isComplete => progress >= 1.0;

  double get currentY => position.dy - (progress * 30);

  double get opacity {
    if (progress < 0.2) return progress / 0.2;
    if (progress > 0.7) return 1.0 - ((progress - 0.7) / 0.3);
    return 1.0;
  }

  double get scale {
    if (progress < 0.3) return 0.8 + (progress / 0.3) * 0.4;
    if (progress > 0.6) return 1.2 - ((progress - 0.6) / 0.4) * 0.4;
    return 1.2;
  }
}

class ComboIndicator {
  final int comboCount;
  final Offset position;
  final DateTime startTime;
  final Duration duration;

  ComboIndicator({
    required this.comboCount,
    required this.position,
    required this.startTime,
    this.duration = const Duration(milliseconds: 2200),
  });

  double get progress {
    final elapsed = DateTime.now().difference(startTime);
    return (elapsed.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  bool get isComplete => progress >= 1.0;

  double get scale {
    if (progress < 0.3) return 0.8 + (progress / 0.3) * 0.6;
    if (progress > 0.6) return 1.4 - ((progress - 0.6) / 0.4) * 0.6;
    return 1.4;
  }

  double get opacity {
    if (progress < 0.2) return progress / 0.2;
    if (progress > 0.7) return 1.0 - ((progress - 0.7) / 0.3);
    return 1.0;
  }
}

enum MatchType { row, column, subGrid }

class Match {
  final MatchType type;
  final int position;
  final int? subGridRow;
  final int? subGridCol;
  final List<Offset> affectedCells;

  Match.row(this.position)
      : type = MatchType.row,
        subGridRow = null,
        subGridCol = null,
        affectedCells = List.generate(GameLogic.boardSize,
            (index) => Offset(position.toDouble(), index.toDouble()));

  Match.column(this.position)
      : type = MatchType.column,
        subGridRow = null,
        subGridCol = null,
        affectedCells = List.generate(GameLogic.boardSize,
            (index) => Offset(index.toDouble(), position.toDouble()));

  Match.subGrid(this.subGridRow, this.subGridCol)
      : type = MatchType.subGrid,
        position = -1,
        affectedCells = _generateSubGridCells(subGridRow!, subGridCol!);

  static List<Offset> _generateSubGridCells(int startRow, int startCol) {
    final cells = <Offset>[];
    for (int r = startRow; r < startRow + GameLogic.subGridSize; r++) {
      for (int c = startCol; c < startCol + GameLogic.subGridSize; c++) {
        cells.add(Offset(r.toDouble(), c.toDouble()));
      }
    }
    return cells;
  }

  void clear(List<List<int>> board) {
    switch (type) {
      case MatchType.row:
        for (int col = 0; col < GameLogic.boardSize; col++) {
          board[position][col] = 0;
        }
        break;
      case MatchType.column:
        for (int row = 0; row < GameLogic.boardSize; row++) {
          board[row][position] = 0;
        }
        break;
      case MatchType.subGrid:
        for (int r = subGridRow!;
            r < subGridRow! + GameLogic.subGridSize;
            r++) {
          for (int c = subGridCol!;
              c < subGridCol! + GameLogic.subGridSize;
              c++) {
            board[r][c] = 0;
          }
        }
        break;
    }
  }
}

class Placement {
  final int row;
  final int col;
  final int rotation;

  const Placement(this.row, this.col, this.rotation);
}

class PlacementHint {
  final Block block;
  final Placement placement;
  final int potentialScore;

  const PlacementHint({
    required this.block,
    required this.placement,
    required this.potentialScore,
  });

  factory PlacementHint.empty() {
    return PlacementHint(
      block: Block([
        [true]
      ], Colors.transparent),
      placement: Placement(0, 0, 0),
      potentialScore: 0,
    );
  }
}

class ClearAnimation {
  final List<Offset> cells;
  final List<Color> colors;
  final Duration duration;
  final DateTime startTime;

  ClearAnimation({
    required this.cells,
    required this.colors,
    required this.duration,
  }) : startTime = DateTime.now();

  double get progress {
    final elapsed = DateTime.now().difference(startTime);
    return (elapsed.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  bool get isComplete => progress >= 1.0;
}

class _SeededRandom {
  int _seed;

  _SeededRandom(this._seed);

  int nextInt(int max) {
    _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
    return _seed % max;
  }

  double nextDouble() {
    return nextInt(1000000) / 1000000.0;
  }
}

// ────────────────────────────────────────────────
//  Main GameLogic Class
// ────────────────────────────────────────────────

class GameLogic extends ChangeNotifier {
  static const int boardSize = 9;
  static const int subGridSize = 3;
  static const int nextBlocksCount = 3;

  List<List<int>> _board;
  List<Block> _nextBlocks;
  int _score = 0;
  int _bestScore = 0;
  bool _hasMatch = false;
  final List<Block> _availableBlocks;

  int _comboCount = 0;
  bool _lastMoveWasClear = false;

  List<ClearAnimation> _activeAnimations = [];
  final List<Match> _lastMatches = [];
  Timer? _animationTimer;

  bool _pendingClear = false;
  bool _isCheckingGameOver = false;

  List<Match> _potentialMatches = [];
  bool _showPreview = false;
  int _previewRow = -1;
  int _previewCol = -1;
  int _previewRotation = 0;
  Block? _previewBlock;

  List<PointPopup> _pointPopups = [];
  List<ComboIndicator> _comboIndicators = [];

  bool _isGameOver = false;

  List<Match> _clearancePreview = [];

  static final List<Color> _blockColors = [
    const Color(0xFFe76f51),
    const Color(0xFF2a9d8f),
    const Color(0xFFe9c46a),
    const Color(0xFFf4a261),
    const Color(0xFF264653),
    const Color(0xFF8ac926),
    const Color(0xFFff595e),
    const Color(0xFF7209b7),
    const Color(0xFFf72585),
    const Color(0xFF4cc9f0),
  ];

  static List<Block> get _defaultBlocks => [
        Block([
          [true, true],
          [true, true]
        ], _blockColors[1]),
        Block([
          [true, true, true]
        ], _blockColors[2]),
        Block([
          [true],
          [true],
          [true]
        ], _blockColors[3]),
        Block([
          [true, true, true, true]
        ], _blockColors[4]),
        Block([
          [true],
          [true],
          [true],
          [true]
        ], _blockColors[5]),
        Block([
          [true, true],
          [true, false]
        ], _blockColors[6]),
        Block([
          [true, false],
          [true, true]
        ], _blockColors[7]),
        Block([
          [false, true],
          [true, true]
        ], _blockColors[8]),
        Block([
          [true, true],
          [false, true]
        ], _blockColors[9]),
        Block([
          [true, true, false],
          [false, true, true]
        ], _blockColors[0]),
        Block([
          [false, true, true],
          [true, true, false]
        ], _blockColors[1]),
        Block([
          [true, true, true],
          [false, true, false]
        ], _blockColors[2]),
        Block([
          [false, true, false],
          [true, true, true]
        ], _blockColors[3]),
        Block([
          [true, true]
        ], _blockColors[4]),
        Block([
          [true],
          [true]
        ], _blockColors[5]),
        Block([
          [true]
        ], _blockColors[6]),
        Block([
          [false, true, false],
          [true, true, true],
          [false, true, false]
        ], _blockColors[7]),
        Block([
          [true, true],
          [true, false],
          [true, false]
        ], _blockColors[8]),
        Block([
          [true, true],
          [false, true],
          [false, true]
        ], _blockColors[9]),
        Block([
          [true, true, true],
          [false, true, false],
          [false, true, false]
        ], _blockColors[0]),
        Block([
          [false, false, true],
          [true, true, true],
          [false, false, true]
        ], _blockColors[1]),
        Block([
          [false, true, false],
          [false, true, false],
          [true, true, true]
        ], _blockColors[2]),
        Block([
          [true, false, false],
          [true, true, true],
          [true, false, false]
        ], _blockColors[3]),
        Block([
          [true, false, false],
          [true, false, false],
          [true, true, true]
        ], _blockColors[5]),
        Block([
          [false, false, true],
          [false, false, true],
          [true, true, true]
        ], _blockColors[6]),
        Block([
          [true, true, true],
          [true, false, false],
          [true, false, false]
        ], _blockColors[7]),
        Block([
          [true, true, true],
          [false, false, true],
          [false, false, true]
        ], _blockColors[8]),
        Block([
          [true, true, true],
          [true, false, true]
        ], _blockColors[9]),
        Block([
          [true, true],
          [true, false],
          [true, true]
        ], _blockColors[0]),
        Block([
          [true, true],
          [false, true],
          [true, true]
        ], _blockColors[1]),
        Block([
          [true, false, true],
          [true, true, true]
        ], _blockColors[2]),
      ];

  GameLogic({
    List<Block>? availableBlocks,
  })  : _board = List.generate(boardSize, (_) => List.filled(boardSize, 0)),
        _nextBlocks = [],
        _availableBlocks = availableBlocks ?? _defaultBlocks {
    _generateNextBlocks(silent: true);
    _updateAnimationTimer();
    _loadBestScore();
  }

  // ─── Getters ────────────────────────────────────────────────
  List<List<int>> get board => List.unmodifiable(_board);
  List<Block> get nextBlocks => List.unmodifiable(_nextBlocks);
  int get score => _score;
  int get bestScore => _bestScore;
  bool get hasMatch => _hasMatch;
  bool get isGameOver => _isGameOver;
  List<ClearAnimation> get activeAnimations => List.unmodifiable(_activeAnimations);
  List<PointPopup> get pointPopups => List.unmodifiable(_pointPopups);
  List<ComboIndicator> get comboIndicators => List.unmodifiable(_comboIndicators);
  int get comboCount => _comboCount; // IMPORTANT: Added this getter for UI
  List<Match> get clearancePreview => List.unmodifiable(_clearancePreview);
  List<Match> get potentialMatches => List.unmodifiable(_potentialMatches);
  bool get showPreview => _showPreview;
  int get previewRow => _previewRow;
  int get previewCol => _previewCol;
  int get previewRotation => _previewRotation;
  Block? get previewBlock => _previewBlock;

  // ─── GAME OVER LOGIC — FIXED (no rotation!) ─────────────────────────────
  bool _hasAnyValidMove() {
    if (_nextBlocks.isEmpty) return false;

    for (final block in _nextBlocks) {
      bool canPlaceThisBlock = false;

      for (int r = 0; r <= boardSize - block.height; r++) {
        for (int c = 0; c <= boardSize - block.width; c++) {
          if (canPlaceBlock(block, r, c)) {  // ← no rotation!
            canPlaceThisBlock = true;
            break;
          }
        }
        if (canPlaceThisBlock) break;
      }

      if (!canPlaceThisBlock) {
        // At least one upcoming piece has NO valid position
        print("→ Cannot place block ${block.height}×${block.width} (${block.squareCount} cells)");
        return false;
      }
    }

    return true; // All next blocks can be placed somewhere
  }

  void _forceGameOverCheck() {
    if (_isGameOver || _pendingClear || _activeAnimations.isNotEmpty || _isCheckingGameOver) {
      return;
    }

    _isCheckingGameOver = true;

    try {
      final canContinue = _hasAnyValidMove();

      print("Game-over check → can continue: $canContinue   |  next: ${_nextBlocks.length}");

      if (!canContinue) {
        print("  → GAME OVER triggered");
        print("  Filled cells: ${_board.expand((r) => r).where((v) => v != 0).length}/81");
        _isGameOver = true;
        SoundManager().playGameOverSound();
        notifyListeners();
      }
    } catch (e) {
      print("GameOver check error: $e");
    } finally {
      _isCheckingGameOver = false;
    }
  }

  // ─── Block generation ───────────────────────────────────────
  void _generateNextBlocks({bool silent = false}) {
    _nextBlocks.clear();
    final random = DateTime.now().millisecondsSinceEpoch;
    final randomGenerator = _SeededRandom(random);

    for (int i = 0; i < nextBlocksCount; i++) {
      final index = randomGenerator.nextInt(_availableBlocks.length);
      _nextBlocks.add(_availableBlocks[index]);
    }

    if (!silent) notifyListeners();

    Future.microtask(_forceGameOverCheck);
  }

  // ─── Placement ───────────────────────────────────────────────
  bool canPlaceBlock(Block block, int startRow, int startCol) {
    if (startRow < 0 || startCol < 0) return false;
    if (startRow + block.height > boardSize) return false;
    if (startCol + block.width > boardSize) return false;

    for (int r = 0; r < block.height; r++) {
      for (int c = 0; c < block.width; c++) {
        if (block.shape[r][c] && _board[startRow + r][startCol + c] != 0) {
          return false;
        }
      }
    }
    return true;
  }

  void placeBlock(Block block, int startRow, int startCol) {
    if (_isGameOver || !canPlaceBlock(block, startRow, startCol)) return;

    _awardPlacementPoints(block);

    for (int r = 0; r < block.height; r++) {
      for (int c = 0; c < block.width; c++) {
        if (block.shape[r][c]) {
          _board[startRow + r][startCol + c] = block.colorValue;
        }
      }
    }

    SoundManager().playPlaceSound();
    _nextBlocks.remove(block);

    if (_nextBlocks.isEmpty) {
      _generateNextBlocks(silent: true);
    }

    _checkAndProcessMatches();

    Future.microtask(_forceGameOverCheck);
    notifyListeners();
  }

  void _awardPlacementPoints(Block block) {
    _score += block.squareCount;
    if (!_lastMoveWasClear) _comboCount = 0;
    _lastMoveWasClear = false;
  }

  // ─── Clearance Preview ───────────────────────────────────────
  List<Match> getClearancePreview(Block block, int row, int col) {
    if (!canPlaceBlock(block, row, col)) {
      return [];
    }

    // Create a temporary board to simulate placement
    final tempBoard =
        List.generate(boardSize, (i) => List<int>.from(_board[i]));

    // Place the block temporarily
    for (int r = 0; r < block.height; r++) {
      for (int c = 0; c < block.width; c++) {
        if (block.shape[r][c]) {
          tempBoard[row + r][col + c] = block.colorValue;
        }
      }
    }

    // Check for matches on the temporary board
    return _checkMatchesOnBoard(tempBoard);
  }

  void updateClearancePreview(Block block, int row, int col) {
    _clearancePreview = getClearancePreview(block, row, col);
    notifyListeners();
  }

  void clearClearancePreview() {
    _clearancePreview.clear();
    notifyListeners();
  }

  List<Match> _checkMatchesOnBoard(List<List<int>> boardState) {
    final matches = <Match>[];

    // Check rows
    for (int row = 0; row < boardSize; row++) {
      if (_isRowCompleteInState(boardState, row)) {
        matches.add(Match.row(row));
      }
    }

    // Check columns
    for (int col = 0; col < boardSize; col++) {
      if (_isColumnCompleteInState(boardState, col)) {
        matches.add(Match.column(col));
      }
    }

    // Check subgrids
    for (int startRow = 0; startRow < boardSize; startRow += subGridSize) {
      for (int startCol = 0; startCol < boardSize; startCol += subGridSize) {
        if (_isSubGridCompleteInState(boardState, startRow, startCol)) {
          matches.add(Match.subGrid(startRow, startCol));
        }
      }
    }

    return matches;
  }

  // ─── Preview ─────────────────────────────────────────────────
  void updatePreview(Block block, int startRow, int startCol, int rotation) {
    // Since rotation is not used, we ignore the rotation parameter
    if (!canPlaceBlock(block, startRow, startCol)) {
      _clearPreview();
      return;
    }

    _previewBlock = block;
    _previewRow = startRow;
    _previewCol = startCol;
    _previewRotation = 0; // Always 0
    _showPreview = true;

    // Calculate potential matches for this placement
    _potentialMatches = _findPotentialMatches(block, startRow, startCol);

    notifyListeners();
  }

  void clearPreview() {
    _clearPreview();
    notifyListeners();
  }

  void _clearPreview() {
    _showPreview = false;
    _previewRow = -1;
    _previewCol = -1;
    _previewRotation = 0;
    _previewBlock = null;
    _potentialMatches.clear();
    _clearancePreview.clear();
  }

  List<Match> _findPotentialMatches(Block block, int startRow, int startCol) {
    // Create a temporary board with the block placed
    final tempBoard = _copyBoard();

    for (int r = 0; r < block.height; r++) {
      for (int c = 0; c < block.width; c++) {
        if (block.shape[r][c]) {
          tempBoard[startRow + r][startCol + c] = _colorToValue(block.color);
        }
      }
    }

    return _findAllMatchesInState(tempBoard);
  }

  List<Match> _findAllMatchesInState(List<List<int>> boardState) {
    final matches = <Match>[];

    for (int row = 0; row < boardSize; row++) {
      if (_isRowCompleteInState(boardState, row)) {
        matches.add(Match.row(row));
      }
    }

    for (int col = 0; col < boardSize; col++) {
      if (_isColumnCompleteInState(boardState, col)) {
        matches.add(Match.column(col));
      }
    }

    for (int startRow = 0; startRow < boardSize; startRow += subGridSize) {
      for (int startCol = 0; startCol < boardSize; startCol += subGridSize) {
        if (_isSubGridCompleteInState(boardState, startRow, startCol)) {
          matches.add(Match.subGrid(startRow, startCol));
        }
      }
    }

    return matches;
  }

  // ─── Matches ─────────────────────────────────────────────────
  void _checkAndProcessMatches() {
    final matches = _findAllMatches();

    if (matches.isEmpty) {
      _forceGameOverCheck();
      return;
    }

    _pendingClear = true;
    _updateComboSystem();
    _playMatchTypeSounds(matches);

    for (final match in matches) {
      final colors = _getMatchColors(match);
      _activeAnimations.add(ClearAnimation(
        cells: match.affectedCells,
        colors: colors,
        duration: Duration(milliseconds: 800),
      ));
    }

    Future.delayed(const Duration(milliseconds: 400), () {
      _clearMatches(matches);
      _calculateScore(matches);
      _pendingClear = false;
      
      Future.delayed(const Duration(milliseconds: 120), () {
        _forceGameOverCheck();
      });
      
      notifyListeners();
    });
  }

  List<Match> _findAllMatches() {
    final matches = <Match>[];

    for (int r = 0; r < boardSize; r++) {
      if (_board[r].every((e) => e != 0)) matches.add(Match.row(r));
    }

    for (int c = 0; c < boardSize; c++) {
      if (_board.every((row) => row[c] != 0)) matches.add(Match.column(c));
    }

    for (int sr = 0; sr < boardSize; sr += subGridSize) {
      for (int sc = 0; sc < boardSize; sc += subGridSize) {
        bool full = true;
        for (int r = sr; r < sr + subGridSize; r++) {
          for (int c = sc; c < sc + subGridSize; c++) {
            if (_board[r][c] == 0) full = false;
          }
        }
        if (full) matches.add(Match.subGrid(sr, sc));
      }
    }

    return matches;
  }

  void _clearMatches(List<Match> matches) {
    for (final m in matches) {
      m.clear(_board);
    }
  }

  void _calculateScore(List<Match> matches) {
    int total = 0;
    Map<PointType, int> matchesByType = {
      PointType.rowClear: 0,
      PointType.columnClear: 0,
      PointType.squareClear: 0,
    };

    // Calculate points for each match type and count matches
    for (final match in matches) {
      int matchPoints = 0;
      PointType type;

      switch (match.type) {
        case MatchType.row:
          matchPoints = 20;
          type = PointType.rowClear;
          matchesByType[PointType.rowClear] =
              matchesByType[PointType.rowClear]! + 1;
          break;
        case MatchType.column:
          matchPoints = 20;
          type = PointType.columnClear;
          matchesByType[PointType.columnClear] =
              matchesByType[PointType.columnClear]! + 1;
          break;
        case MatchType.subGrid:
          matchPoints = 30;
          type = PointType.squareClear;
          matchesByType[PointType.squareClear] =
              matchesByType[PointType.squareClear]! + 1;
          break;
      }

      // Apply combo multiplier
      matchPoints *= _comboCount;
      total += matchPoints;
    }

    _score += total;

    // Add combo indicator if we have a combo
    if (_comboCount > 1) {
      _comboIndicators.add(ComboIndicator(
        comboCount: _comboCount,
        position: Offset(GameLogic.boardSize / 2, GameLogic.boardSize / 2),
        startTime: DateTime.now(),
      ));
    }

    // Create a single point popup for all matches combined
    if (matches.isNotEmpty) {
      Offset position = _calculateCombinedPopupPosition(matches);
      PointType displayType = _getDominantMatchType(matchesByType);

      _pointPopups.add(PointPopup(
        points: total,
        position: position,
        startTime: DateTime.now(),
        isCombo: _comboCount > 1,
        type: displayType,
      ));
    }

    if (_comboCount > 1) {
      print('Chain Combo x$_comboCount! +$total points (${matches.length} clears)');
    } else {
      print('Cleared ${matches.length} lines: +$total points');
    }
  }

  // Helper method to calculate position for combined popup
  Offset _calculateCombinedPopupPosition(List<Match> matches) {
    if (matches.isEmpty)
      return Offset(GameLogic.boardSize / 2, GameLogic.boardSize / 2);

    double totalX = 0;
    double totalY = 0;
    int count = 0;

    for (final match in matches) {
      Offset matchPosition;
      switch (match.type) {
        case MatchType.row:
          matchPosition =
              Offset(GameLogic.boardSize / 2, match.position.toDouble());
          break;
        case MatchType.column:
          matchPosition =
              Offset(match.position.toDouble(), GameLogic.boardSize / 2);
          break;
        case MatchType.subGrid:
          matchPosition = Offset(
            match.subGridCol! + GameLogic.subGridSize / 2,
            match.subGridRow! + GameLogic.subGridSize / 2,
          );
          break;
      }
      totalX += matchPosition.dx;
      totalY += matchPosition.dy;
      count++;
    }

    return Offset(totalX / count, totalY / count);
  }

  // Helper method to determine the dominant match type for display
  PointType _getDominantMatchType(Map<PointType, int> matchesByType) {
    if (matchesByType[PointType.squareClear]! > 0) {
      return PointType.squareClear;
    }
    if (matchesByType[PointType.rowClear]! > 0 ||
        matchesByType[PointType.columnClear]! > 0) {
      if (matchesByType[PointType.rowClear]! > 0 &&
          matchesByType[PointType.columnClear]! > 0) {
        return PointType.rowClear;
      }
      return matchesByType[PointType.rowClear]! > 0
          ? PointType.rowClear
          : PointType.columnClear;
    }
    return PointType.rowClear;
  }

  void _updateComboSystem() {
    if (_lastMoveWasClear) {
      _comboCount++;
    } else {
      _comboCount = 1;
    }
    _lastMoveWasClear = true;
  }

  void _playMatchTypeSounds(List<Match> matches) {
    for (final m in matches) {
      switch (m.type) {
        case MatchType.row:
          SoundManager().playRowClearSound();
          break;
        case MatchType.column:
          SoundManager().playColumnClearSound();
          break;
        case MatchType.subGrid:
          SoundManager().playSquareClearSound();
          break;
      }
    }
  }

  List<Color> _getMatchColors(Match match) {
    final colors = <Color>[];
    for (final cell in match.affectedCells) {
      final row = cell.dx.toInt();
      final col = cell.dy.toInt();
      if (row >= 0 && row < boardSize && col >= 0 && col < boardSize) {
        final cellValue = _board[row][col];
        if (cellValue > 0) {
          colors.add(_valueToColor(cellValue));
        }
      }
    }
    return colors;
  }

  // ─── Timer ───────────────────────────────────────────────────
  void _updateAnimationTimer() {
    _animationTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      bool hadAnimations = _activeAnimations.isNotEmpty;
      
      _pointPopups.removeWhere((e) => e.isComplete);
      _comboIndicators.removeWhere((e) => e.isComplete);
      _activeAnimations.removeWhere((animation) => animation.isComplete);

      if (_pointPopups.isNotEmpty ||
          _comboIndicators.isNotEmpty ||
          _activeAnimations.isNotEmpty) {
        notifyListeners();
      } else {
        // When all animations are complete, force a game over check
        if (hadAnimations && !_isGameOver) {
          Future.delayed(Duration(milliseconds: 100), () {
            _forceGameOverCheck();
          });
        }
      }
    });
  }

  // ─── Persistence ─────────────────────────────────────────────
  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    _bestScore = prefs.getInt('bestScore') ?? 0;
  }

  Future<void> _saveBestScore() async {
    if (_score > _bestScore) {
      _bestScore = _score;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('bestScore', _bestScore);
      notifyListeners();
    }
  }

  // ─── Utility Methods ─────────────────────────────────────────
  List<Placement> getValidPlacements(Block block, int rotation) {
    final placements = <Placement>[];
    // No rotation — only default orientation
    for (int row = 0; row <= boardSize - block.height; row++) {
      for (int col = 0; col <= boardSize - block.width; col++) {
        if (canPlaceBlock(block, row, col)) {
          placements.add(Placement(row, col, 0));
        }
      }
    }
    return placements;
  }

  int calculatePotentialScore(Block block, int rotation, int row, int col) {
    final tempBoard = _copyBoard();
    // No rotation — use block as is

    for (int r = 0; r < block.height; r++) {
      for (int c = 0; c < block.width; c++) {
        if (block.shape[r][c]) {
          tempBoard[row + r][col + c] = _colorToValue(block.color);
        }
      }
    }

    return _countPotentialMatches(tempBoard);
  }

  int _countPotentialMatches(List<List<int>> boardState) {
    int matches = 0;

    for (int row = 0; row < boardSize; row++) {
      if (_isRowCompleteInState(boardState, row)) matches++;
    }

    for (int col = 0; col < boardSize; col++) {
      if (_isColumnCompleteInState(boardState, col)) matches++;
    }

    for (int startRow = 0; startRow < boardSize; startRow += subGridSize) {
      for (int startCol = 0; startCol < boardSize; startCol += subGridSize) {
        if (_isSubGridCompleteInState(boardState, startRow, startCol))
          matches++;
      }
    }

    return matches * 10;
  }

  PlacementHint getBestPlacementHint() {
    PlacementHint? bestHint;

    for (final block in _nextBlocks) {
      // No rotation — only default orientation
      for (int row = 0; row <= boardSize - block.height; row++) {
        for (int col = 0; col <= boardSize - block.width; col++) {
          if (canPlaceBlock(block, row, col)) {
            final score = calculatePotentialScore(block, 0, row, col);
            if (bestHint == null || score > bestHint.potentialScore) {
              bestHint = PlacementHint(
                block: block,
                placement: Placement(row, col, 0),
                potentialScore: score,
              );
            }
          }
        }
      }
    }

    return bestHint ?? PlacementHint.empty();
  }

  bool _isRowCompleteInState(List<List<int>> state, int row) {
    for (int col = 0; col < boardSize; col++) {
      if (state[row][col] == 0) return false;
    }
    return true;
  }

  bool _isColumnCompleteInState(List<List<int>> state, int col) {
    for (int row = 0; row < boardSize; row++) {
      if (state[row][col] == 0) return false;
    }
    return true;
  }

  bool _isSubGridCompleteInState(
      List<List<int>> state, int startRow, int startCol) {
    for (int r = startRow; r < startRow + subGridSize; r++) {
      for (int c = startCol; c < startCol + subGridSize; c++) {
        if (state[r][c] == 0) return false;
      }
    }
    return true;
  }

  List<List<int>> _copyBoard() {
    return _board.map((row) => List<int>.from(row)).toList();
  }

  int _colorToValue(Color color) {
    final index = _blockColors.indexOf(color);
    return index >= 0 ? index + 1 : 1;
  }

  Color _valueToColor(int value) {
    final index = (value - 1) % _blockColors.length;
    return _blockColors[index];
  }

  // ─── Debug Methods ───────────────────────────────────────────
  Map<String, dynamic> debugGameState() {
    return {
      'isGameOver': _isGameOver,
      'pendingClear': _pendingClear,
      'activeAnimations': _activeAnimations.length,
      'nextBlocks': _nextBlocks.length,
      'boardFilled': _board.expand((row) => row).where((cell) => cell != 0).length,
      'hasValidPlacements': _hasAnyValidMove(),
      'comboCount': _comboCount,
      'score': _score,
    };
  }

  void debugCheckGameOver() {
    print('========== DEBUG GAME STATE ==========');
    final state = debugGameState();
    state.forEach((key, value) {
      print('$key: $value');
    });
    print('======================================');
    _forceGameOverCheck();
  }

  // ─── Reset ───────────────────────────────────────────────────
  void resetGame() {
    _board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
    _score = 0;
    _comboCount = 0;
    _isGameOver = false;
    _pendingClear = false;
    _isCheckingGameOver = false;
    _activeAnimations.clear();
    _lastMatches.clear();
    _pointPopups.clear();
    _comboIndicators.clear();
    _clearPreview();
    _generateNextBlocks(silent: true);
    notifyListeners();
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    super.dispose();
  }
}