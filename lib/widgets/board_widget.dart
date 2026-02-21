import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:math';
import '../game_logic.dart';

class BoardWidget extends StatelessWidget {
  final List<List<int>> board;
  final AnimationController animationController;
  final List<List<bool>>? previewShape;
  final int previewRow;
  final int previewCol;
  final bool isValidPlacement;
  final Color? previewColor;
  final List<ClearAnimation> activeAnimations;
  final List<Match> potentialMatches;
  final bool showPreview;
  final List<PointPopup> pointPopups;
  final List<ComboIndicator> comboIndicators;
  final List<Match>? clearancePreview;

  const BoardWidget({
    Key? key,
    required this.board,
    required this.animationController,
    this.previewShape,
    this.previewRow = -1,
    this.previewCol = -1,
    this.isValidPlacement = false,
    this.previewColor,
    required this.activeAnimations,
    required this.potentialMatches,
    required this.showPreview,
    required this.pointPopups,
    required this.comboIndicators,
    this.clearancePreview,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 0.5,
          ),
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _BoardPainter(
              board: board,
              previewShape: previewShape,
              previewRow: previewRow,
              previewCol: previewCol,
              isValidPlacement: isValidPlacement,
              previewColor: previewColor,
              activeAnimations: activeAnimations,
              potentialMatches: potentialMatches,
              showPreview: showPreview,
              pointPopups: pointPopups,
              comboIndicators: comboIndicators,
              clearancePreview: clearancePreview,
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  final List<List<int>> board;
  final List<List<bool>>? previewShape;
  final int previewRow;
  final int previewCol;
  final bool isValidPlacement;
  final Color? previewColor;
  final List<ClearAnimation> activeAnimations;
  final List<Match> potentialMatches;
  final bool showPreview;
  final List<PointPopup> pointPopups;
  final List<ComboIndicator> comboIndicators;
  final List<Match>? clearancePreview;

  _BoardPainter({
    required this.board,
    this.previewShape,
    this.previewRow = -1,
    this.previewCol = -1,
    this.isValidPlacement = false,
    this.previewColor,
    required this.activeAnimations,
    required this.potentialMatches,
    required this.showPreview,
    required this.pointPopups,
    required this.comboIndicators,
    this.clearancePreview,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = size.width / GameLogic.boardSize;
    
    _drawSubGridBackgrounds(canvas, size, cellSize);
    _drawBackgroundGrid(canvas, size, cellSize);
    _drawGameCells(canvas, cellSize);
    _drawSubGridBorders(canvas, size, cellSize);
    _drawPlacementPreview(canvas, cellSize);
    _drawClearancePreview(canvas, cellSize);
    _drawClearAnimations(canvas, cellSize);
    _drawPreviewHighlights(canvas, cellSize);
    _drawPointPopups(canvas, size, cellSize);
    _drawComboIndicators(canvas, size, cellSize);
  }

  void _drawSubGridBackgrounds(Canvas canvas, Size size, double cellSize) {
    const Color lightColor = Color(0xFF2A2D3E);
    const Color darkColor = Color(0xFF1F2233);
    
    for (int gridRow = 0; gridRow < 3; gridRow++) {
      for (int gridCol = 0; gridCol < 3; gridCol++) {
        final bool isLightColor = (gridRow + gridCol) % 2 == 0;
        final Color gridColor = isLightColor ? lightColor : darkColor;
        
        final gridPaint = Paint()
          ..color = gridColor
          ..style = PaintingStyle.fill;
        
        final gridRect = Rect.fromLTWH(
          gridCol * 3 * cellSize,
          gridRow * 3 * cellSize,
          3 * cellSize,
          3 * cellSize,
        );
        
        canvas.drawRect(gridRect, gridPaint);
      }
    }
  }

  void _drawBackgroundGrid(Canvas canvas, Size size, double cellSize) {
    final thinPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.3;

    final mediumPaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 0; i <= GameLogic.boardSize; i++) {
      final x = i * cellSize;
      final y = i * cellSize;
      
      final paint = (i % 3 == 0) ? mediumPaint : thinPaint;
      
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
      
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  void _drawGameCells(Canvas canvas, double cellSize) {
    for (int row = 0; row < GameLogic.boardSize; row++) {
      for (int col = 0; col < GameLogic.boardSize; col++) {
        final cellValue = board[row][col];
        if (cellValue > 0) {
          final bool willBeCleared = _isCellInClearancePreview(row, col);
          _drawCell(canvas, row, col, cellSize, _getCellColor(cellValue), willBeCleared);
        }
      }
    }
  }

  void _drawCell(Canvas canvas, int row, int col, double cellSize, Color color, bool willBeCleared) {
    final rect = Rect.fromLTWH(
      col * cellSize + 1,
      row * cellSize + 1,
      cellSize - 2,
      cellSize - 2,
    );

    // Enhanced brightness for clearance preview
    final baseColor = willBeCleared ? _brightenColor(color, 0.6) : color;
    final borderColor = willBeCleared ? _brightenColor(color, 0.8) : Colors.white.withOpacity(0.4);
    
    final fillPaint = Paint()
      ..color = baseColor.withOpacity(willBeCleared ? 1.0 : 0.9)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = willBeCleared ? 3.0 : 1.0;

    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    // Draw shadow first (slightly offset)
    final shadowRect = Rect.fromLTWH(
      col * cellSize + 1.5,
      row * cellSize + 1.5,
      cellSize - 2,
      cellSize - 2,
    );
    final shadowRRect = RRect.fromRectAndRadius(shadowRect, const Radius.circular(4));
    canvas.drawRRect(shadowRRect, shadowPaint);

    // Draw main cell
    const borderRadius = Radius.circular(4);
    final rrect = RRect.fromRectAndRadius(rect, borderRadius);

    canvas.drawRRect(rrect, fillPaint);
    canvas.drawRRect(rrect, borderPaint);

    // Enhanced glow effect for cells that will be cleared
    if (willBeCleared) {
      final glowPaint = Paint()
        ..color = color.withOpacity(0.6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8.0);

      final glowRect = Rect.fromLTWH(
        col * cellSize - 2,
        row * cellSize - 2,
        cellSize + 4,
        cellSize + 4,
      );
      final glowRRect = RRect.fromRectAndRadius(glowRect, const Radius.circular(6));
      canvas.drawRRect(glowRRect, glowPaint);

      // Add inner shine effect
      final shinePaint = Paint()
        ..color = Colors.white.withOpacity(0.3)
        ..style = PaintingStyle.fill;

      final shineRect = Rect.fromLTWH(
        col * cellSize + 3,
        row * cellSize + 3,
        cellSize * 0.4,
        cellSize * 0.4,
      );
      final shineRRect = RRect.fromRectAndRadius(shineRect, const Radius.circular(2));
      canvas.drawRRect(shineRRect, shinePaint);
    }

    // Add highlight effect
    final highlightPaint = Paint()
      ..color = Colors.white.withOpacity(willBeCleared ? 0.6 : 0.2)
      ..style = PaintingStyle.fill;

    final highlightPath = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right - rect.width * 0.3, rect.top + rect.height * 0.3)
      ..lineTo(rect.left + rect.width * 0.3, rect.top + rect.height * 0.3)
      ..close();

    canvas.drawPath(highlightPath, highlightPaint);
  }

  void _drawPlacementPreview(Canvas canvas, double cellSize) {
    if (previewShape == null || previewRow < 0 || previewCol < 0) return;

    final previewColor = _getPreviewColor();

    for (int r = 0; r < previewShape!.length; r++) {
      for (int c = 0; c < previewShape![0].length; c++) {
        if (previewShape![r][c]) {
          final row = previewRow + r;
          final col = previewCol + c;

          if (row < GameLogic.boardSize && col < GameLogic.boardSize) {
            _drawPreviewCell(canvas, row, col, cellSize, previewColor);
          }
        }
      }
    }
  }

  void _drawPreviewCell(Canvas canvas, int row, int col, double cellSize, Color color) {
    final rect = Rect.fromLTWH(
      col * cellSize + 1.5,
      row * cellSize + 1.5,
      cellSize - 3,
      cellSize - 3,
    );

    final paint = Paint()
      ..color = color.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    const borderRadius = Radius.circular(4);
    final rrect = RRect.fromRectAndRadius(rect, borderRadius);

    canvas.drawRRect(rrect, paint);
    canvas.drawRRect(rrect, borderPaint);

    // Draw dashed border for better visibility
    _drawDashedRect(canvas, rect, dashPaint, 2, 2);
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint, double dashWidth, double dashSpace) {
    final path = Path();
    
    // Top line
    for (double x = rect.left; x < rect.right; x += dashWidth + dashSpace) {
      path.moveTo(x, rect.top);
      path.lineTo(x + dashWidth, rect.top);
    }
    
    // Right line
    for (double y = rect.top; y < rect.bottom; y += dashWidth + dashSpace) {
      path.moveTo(rect.right, y);
      path.lineTo(rect.right, y + dashWidth);
    }
    
    // Bottom line
    for (double x = rect.left; x < rect.right; x += dashWidth + dashSpace) {
      path.moveTo(x, rect.bottom);
      path.lineTo(x + dashWidth, rect.bottom);
    }
    
    // Left line
    for (double y = rect.top; y < rect.bottom; y += dashWidth + dashSpace) {
      path.moveTo(rect.left, y);
      path.lineTo(rect.left, y + dashWidth);
    }
    
    canvas.drawPath(path, paint);
  }

  void _drawSubGridBorders(Canvas canvas, Size size, double cellSize) {
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = 0; i <= GameLogic.boardSize; i++) {
      if (i % 3 == 0) {
        final x = i * cellSize;
        final y = i * cellSize;
        
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, size.height),
          borderPaint,
        );
        canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          borderPaint,
        );
      }
    }
  }

  void _drawClearancePreview(Canvas canvas, double cellSize) {
    if (clearancePreview == null || clearancePreview!.isEmpty) return;

    for (final match in clearancePreview!) {
      _drawClearanceHighlight(canvas, cellSize, match);
    }
  }

  void _drawClearanceHighlight(Canvas canvas, double cellSize, Match match) {
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0);

    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0);

    switch (match.type) {
      case MatchType.row:
        _drawRowClearance(canvas, cellSize, match.position, glowPaint, pulsePaint);
        break;
      case MatchType.column:
        _drawColumnClearance(canvas, cellSize, match.position, glowPaint, pulsePaint);
        break;
      case MatchType.subGrid:
        _drawSubGridClearance(canvas, cellSize, match.subGridRow!, match.subGridCol!, glowPaint, pulsePaint);
        break;
    }
  }

  void _drawRowClearance(Canvas canvas, double cellSize, int row, Paint glowPaint, Paint pulsePaint) {
    // Get dominant colors from the row for gradient effect
    final rowColors = _getRowColors(row);
    
    // Draw animated glow border
    final time = DateTime.now().millisecondsSinceEpoch / 1000;
    final pulse = (sin(time * 6) + 1) / 2; // 0 to 1 pulse
    
    final rect = Rect.fromLTWH(
      0,
      row * cellSize,
      GameLogic.boardSize * cellSize,
      cellSize,
    );

    // Draw gradient glow based on row colors
    if (rowColors.isNotEmpty) {
      final gradient = _createGradientFromColors(rowColors, rect);
      glowPaint..shader = gradient.createShader(rect);
      pulsePaint..shader = gradient.createShader(rect);
    } else {
      glowPaint..color = Colors.white.withOpacity(0.8);
      pulsePaint..color = Colors.white.withOpacity(0.6);
    }

    // Outer glow
    final glowRect = Rect.fromLTWH(
      -4,
      row * cellSize - 4,
      GameLogic.boardSize * cellSize + 8,
      cellSize + 8,
    );
    canvas.drawRect(glowRect, glowPaint);

    // Inner pulse
    final pulseRect = Rect.fromLTWH(
      -2 + pulse * 2,
      row * cellSize - 2 + pulse * 2,
      GameLogic.boardSize * cellSize + 4 - pulse * 4,
      cellSize + 4 - pulse * 4,
    );
    canvas.drawRect(pulseRect, pulsePaint);
  }

  void _drawColumnClearance(Canvas canvas, double cellSize, int col, Paint glowPaint, Paint pulsePaint) {
    // Get dominant colors from the column for gradient effect
    final columnColors = _getColumnColors(col);
    
    // Draw animated glow border
    final time = DateTime.now().millisecondsSinceEpoch / 1000;
    final pulse = (sin(time * 6) + 1) / 2; // 0 to 1 pulse
    
    final rect = Rect.fromLTWH(
      col * cellSize,
      0,
      cellSize,
      GameLogic.boardSize * cellSize,
    );

    // Draw gradient glow based on column colors
    if (columnColors.isNotEmpty) {
      final gradient = _createGradientFromColors(columnColors, rect, isVertical: true);
      glowPaint..shader = gradient.createShader(rect);
      pulsePaint..shader = gradient.createShader(rect);
    } else {
      glowPaint..color = Colors.white.withOpacity(0.8);
      pulsePaint..color = Colors.white.withOpacity(0.6);
    }

    // Outer glow
    final glowRect = Rect.fromLTWH(
      col * cellSize - 4,
      -4,
      cellSize + 8,
      GameLogic.boardSize * cellSize + 8,
    );
    canvas.drawRect(glowRect, glowPaint);

    // Inner pulse
    final pulseRect = Rect.fromLTWH(
      col * cellSize - 2 + pulse * 2,
      -2 + pulse * 2,
      cellSize + 4 - pulse * 4,
      GameLogic.boardSize * cellSize + 4 - pulse * 4,
    );
    canvas.drawRect(pulseRect, pulsePaint);
  }

  void _drawSubGridClearance(Canvas canvas, double cellSize, int startRow, int startCol, Paint glowPaint, Paint pulsePaint) {
  // Get dominant colors from the subgrid for gradient effect
  final subgridColors = _getSubgridColors(startRow, startCol);
  
  // Draw animated glow border
  final time = DateTime.now().millisecondsSinceEpoch / 1000;
  final pulse = (sin(time * 6) + 1) / 2; // 0 to 1 pulse
  
  final rect = Rect.fromLTWH(
    startCol * cellSize,
    startRow * cellSize,
    GameLogic.subGridSize * cellSize,
    GameLogic.subGridSize * cellSize,
  );

  // Draw gradient glow based on subgrid colors
  if (subgridColors.isNotEmpty) {
    final gradient = _createRadialGradientFromColors(subgridColors, rect);
    glowPaint..shader = gradient.createShader(rect);
    pulsePaint..shader = gradient.createShader(rect);
  } else {
    glowPaint..color = Colors.white.withOpacity(0.8);
    pulsePaint..color = Colors.white.withOpacity(0.6);
  }

  // Outer glow
  final glowRect = Rect.fromLTWH(
    startCol * cellSize - 4,
    startRow * cellSize - 4,
    GameLogic.subGridSize * cellSize + 8,
    GameLogic.subGridSize * cellSize + 8,
  );
  canvas.drawRect(glowRect, glowPaint);

  // Inner pulse
  final pulseRect = Rect.fromLTWH(
    startCol * cellSize - 2 + pulse * 2,
    startRow * cellSize - 2 + pulse * 2,
    GameLogic.subGridSize * cellSize + 4 - pulse * 4,
    GameLogic.subGridSize * cellSize + 4 - pulse * 4,
  );
  canvas.drawRect(pulseRect, pulsePaint);
}


  List<Color> _getRowColors(int row) {
    final colors = <Color>[];
    for (int col = 0; col < GameLogic.boardSize; col++) {
      if (board[row][col] > 0) {
        colors.add(_getCellColor(board[row][col]));
      }
    }
    return colors;
  }

  List<Color> _getColumnColors(int col) {
    final colors = <Color>[];
    for (int row = 0; row < GameLogic.boardSize; row++) {
      if (board[row][col] > 0) {
        colors.add(_getCellColor(board[row][col]));
      }
    }
    return colors;
  }

  List<Color> _getSubgridColors(int startRow, int startCol) {
    final colors = <Color>[];
    for (int row = startRow; row < startRow + GameLogic.subGridSize; row++) {
      for (int col = startCol; col < startCol + GameLogic.subGridSize; col++) {
        if (board[row][col] > 0) {
          colors.add(_getCellColor(board[row][col]));
        }
      }
    }
    return colors;
  }

  Gradient _createGradientFromColors(List<Color> colors, Rect rect, {bool isVertical = false}) {
    if (colors.length == 1) {
      return LinearGradient(
        colors: [colors.first, _brightenColor(colors.first, 0.3)],
      );
    }

    return LinearGradient(
      colors: colors,
      begin: isVertical ? Alignment.topCenter : Alignment.centerLeft,
      end: isVertical ? Alignment.bottomCenter : Alignment.centerRight,
    );
  }

  Gradient _createRadialGradientFromColors(List<Color> colors, Rect rect) {
    if (colors.length == 1) {
      return RadialGradient(
        colors: [colors.first.withOpacity(0.8), _brightenColor(colors.first, 0.4).withOpacity(0.6)],
      );
    }

    return RadialGradient(
      colors: colors.map((color) => color.withOpacity(0.7)).toList(),
      stops: List.generate(colors.length, (index) => index / (colors.length - 1)),
    );
  }

  void _drawClearAnimations(Canvas canvas, double cellSize) {
    for (final animation in activeAnimations) {
      _drawAnimation(canvas, cellSize, animation);
    }
  }

  void _drawAnimation(Canvas canvas, double cellSize, ClearAnimation animation) {
    final progress = animation.progress;
    
    for (int i = 0; i < animation.cells.length; i++) {
      final cell = animation.cells[i];
      final color = i < animation.colors.length ? animation.colors[i] : Colors.white;
      
      final row = cell.dx;
      final col = cell.dy;
      
      _drawAnimatedCell(canvas, cellSize, row, col, color, progress);
    }
  }

  void _drawAnimatedCell(Canvas canvas, double cellSize, double row, double col, Color color, double progress) {
    final centerX = (col + 0.5) * cellSize;
    final centerY = (row + 0.5) * cellSize;
    
    const particleCount = 6;
    final maxDistance = cellSize * 2.0;
    
    for (int i = 0; i < particleCount; i++) {
      final angle = (i * 2 * pi) / particleCount + progress * 2 * pi;
      final distance = progress * maxDistance;
      
      final particleX = centerX + cos(angle) * distance;
      final particleY = centerY + sin(angle) * distance;
      
      final particleSize = cellSize * 0.2 * (1 - progress * 0.5);
      final alpha = (255 * (1 - progress * 0.8)).toInt();
      
      final particlePaint = Paint()
        ..color = color.withAlpha(alpha.clamp(0, 255))
        ..style = PaintingStyle.fill;
      
      final particleRect = Rect.fromCenter(
        center: Offset(particleX, particleY),
        width: particleSize,
        height: particleSize,
      );
      
      final particleRRect = RRect.fromRectAndRadius(particleRect, Radius.circular(particleSize / 2));
      canvas.drawRRect(particleRRect, particlePaint);
    }
  }

  void _drawPreviewHighlights(Canvas canvas, double cellSize) {
    if (!showPreview || potentialMatches.isEmpty) return;

    for (final match in potentialMatches) {
      _drawMatchHighlight(canvas, cellSize, match);
    }
  }

  void _drawMatchHighlight(Canvas canvas, double cellSize, Match match) {
    final highlightPaint = Paint()
      ..color = Colors.yellow.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.yellow.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    switch (match.type) {
      case MatchType.row:
        _drawRowHighlight(canvas, cellSize, match.position, highlightPaint, borderPaint);
        break;
      case MatchType.column:
        _drawColumnHighlight(canvas, cellSize, match.position, highlightPaint, borderPaint);
        break;
      case MatchType.subGrid:
        _drawSubGridHighlight(canvas, cellSize, match.subGridRow!, match.subGridCol!, highlightPaint, borderPaint);
        break;
    }
  }

  void _drawRowHighlight(Canvas canvas, double cellSize, int row, Paint fillPaint, Paint borderPaint) {
    final rect = Rect.fromLTWH(
      0,
      row * cellSize,
      GameLogic.boardSize * cellSize,
      cellSize,
    );

    canvas.drawRect(rect, fillPaint);
    canvas.drawRect(rect, borderPaint);

    final pulsePaint = Paint()
      ..color = Colors.yellow.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final pulseRect = Rect.fromLTWH(
      1,
      row * cellSize + 1,
      GameLogic.boardSize * cellSize - 2,
      cellSize - 2,
    );
    canvas.drawRect(pulseRect, pulsePaint);
  }

  void _drawColumnHighlight(Canvas canvas, double cellSize, int col, Paint fillPaint, Paint borderPaint) {
    final rect = Rect.fromLTWH(
      col * cellSize,
      0,
      cellSize,
      GameLogic.boardSize * cellSize,
    );

    canvas.drawRect(rect, fillPaint);
    canvas.drawRect(rect, borderPaint);

    final pulsePaint = Paint()
      ..color = Colors.yellow.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final pulseRect = Rect.fromLTWH(
      col * cellSize + 1,
      1,
      cellSize - 2,
      GameLogic.boardSize * cellSize - 2,
    );
    canvas.drawRect(pulseRect, pulsePaint);
  }

  void _drawSubGridHighlight(Canvas canvas, double cellSize, int startRow, int startCol, Paint fillPaint, Paint borderPaint) {
    final rect = Rect.fromLTWH(
      startCol * cellSize,
      startRow * cellSize,
      GameLogic.subGridSize * cellSize,
      GameLogic.subGridSize * cellSize,
    );

    canvas.drawRect(rect, fillPaint);
    canvas.drawRect(rect, borderPaint);

    final diagonalPaint = Paint()
      ..color = Colors.orange.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawLine(
      Offset(startCol * cellSize, startRow * cellSize),
      Offset((startCol + GameLogic.subGridSize) * cellSize, (startRow + GameLogic.subGridSize) * cellSize),
      diagonalPaint,
    );

    canvas.drawLine(
      Offset((startCol + GameLogic.subGridSize) * cellSize, startRow * cellSize),
      Offset(startCol * cellSize, (startRow + GameLogic.subGridSize) * cellSize),
      diagonalPaint,
    );
  }

  void _drawPointPopups(Canvas canvas, Size size, double cellSize) {
    for (final popup in pointPopups) {
      _drawPointPopup(canvas, size, cellSize, popup);
    }
  }

  void _drawPointPopup(Canvas canvas, Size size, double cellSize, PointPopup popup) {
    final progress = popup.progress;
    final currentY = popup.currentY;
    final opacity = popup.opacity;
    final scale = popup.scale;
    
    final text = '+${popup.points}';
    
    Color backgroundColor;
    Color textColor;
    switch (popup.type) {
      case PointType.rowClear:
        backgroundColor = const Color(0xFF4CAF50);
        textColor = Colors.white;
        break;
      case PointType.columnClear:
        backgroundColor = const Color(0xFF2196F3);
        textColor = Colors.white;
        break;
      case PointType.squareClear:
        backgroundColor = const Color(0xFF9C27B0);
        textColor = Colors.white;
        break;
      case PointType.combo:
        backgroundColor = const Color(0xFFFF9800);
        textColor = Colors.white;
        break;
      case PointType.placement:
        backgroundColor = Colors.grey;
        textColor = Colors.white;
        break;
      case PointType.multiClear:
        backgroundColor = const Color(0xFFFF6B35);
        textColor = Colors.white;
        break;
    }
    
    if (popup.isCombo) {
      backgroundColor = const Color(0xFFFF5722);
      textColor = Colors.white;
    }
    
    final textStyle = TextStyle(
      color: textColor,
      fontSize: 18 * scale,
      fontWeight: FontWeight.bold,
      shadows: [
        Shadow(
          color: Colors.black.withOpacity(0.8),
          blurRadius: 4,
          offset: const Offset(2, 2),
        ),
      ],
    );
    
    final textSpan = TextSpan(text: text, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    
    final centerX = popup.position.dx * cellSize;
    final centerY = currentY;
    
    final textWidth = textPainter.width;
    final textHeight = textPainter.height;
    
    final backgroundRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: textWidth + 24 * scale,
      height: textHeight + 16 * scale,
    );
    
    final backgroundPaint = Paint()
      ..color = backgroundColor.withOpacity(opacity * 0.95)
      ..style = PaintingStyle.fill;
    
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale;
    
    final backgroundRRect = RRect.fromRectAndRadius(backgroundRect, Radius.circular(16 * scale));
    canvas.drawRRect(backgroundRRect, backgroundPaint);
    canvas.drawRRect(backgroundRRect, borderPaint);
    
    final textOffset = Offset(
      centerX - textWidth / 2,
      centerY - textHeight / 2,
    );
    
    textPainter.paint(canvas, textOffset);
    
    if (popup.isCombo) {
      final glowPaint = Paint()
        ..color = Colors.orange.withOpacity(opacity * 0.4 * (0.7 + 0.3 * sin(progress * 4 * pi)))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12 * scale);
      
      final glowRect = Rect.fromCenter(
        center: Offset(centerX, centerY),
        width: textWidth + 40 * scale,
        height: textHeight + 24 * scale,
      );
      
      final glowRRect = RRect.fromRectAndRadius(glowRect, Radius.circular(20 * scale));
      canvas.drawRRect(glowRRect, glowPaint);
    }
    
    if (popup.points >= 50) {
      _drawSparkles(canvas, centerX, centerY, progress, scale);
    }
  }

  void _drawSparkles(Canvas canvas, double centerX, double centerY, double progress, double scale) {
    final sparklePaint = Paint()
      ..color = Colors.yellow.withOpacity((1.0 - progress).clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;
    
    const sparkleCount = 8;
    final radius = 20 * scale;
    
    for (int i = 0; i < sparkleCount; i++) {
      final angle = (i * 2 * pi / sparkleCount) + progress * 2 * pi;
      final distance = radius * (0.5 + 0.5 * sin(progress * 4 * pi + i));
      
      final sparkleX = centerX + cos(angle) * distance;
      final sparkleY = centerY + sin(angle) * distance;
      
      final sparkleSize = 3 * scale * (0.5 + 0.5 * sin(progress * 6 * pi + i));
      
      final sparkleRect = Rect.fromCenter(
        center: Offset(sparkleX, sparkleY),
        width: sparkleSize,
        height: sparkleSize,
      );
      
      canvas.drawRect(sparkleRect, sparklePaint);
    }
  }

  void _drawComboIndicators(Canvas canvas, Size size, double cellSize) {
    for (final indicator in comboIndicators) {
      _drawComboIndicator(canvas, size, cellSize, indicator);
    }
  }

  void _drawComboIndicator(Canvas canvas, Size size, double cellSize, ComboIndicator indicator) {
    final progress = indicator.progress;
    final scale = indicator.scale;
    final opacity = indicator.opacity;
    
    final text = '${indicator.comboCount}x COMBO!';
    
    final textStyle = TextStyle(
      color: Colors.white,
      fontSize: 20 * scale,
      fontWeight: FontWeight.bold,
      shadows: [
        Shadow(
          color: Colors.black.withOpacity(0.8),
          blurRadius: 6,
          offset: const Offset(2, 2),
        ),
      ],
    );
    
    final textSpan = TextSpan(text: text, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    
    final textWidth = textPainter.width;
    final textHeight = textPainter.height;
    
    final backgroundRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: textWidth + 40 * scale,
      height: textHeight + 20 * scale,
    );
    
    final gradient = LinearGradient(
      colors: [
        const Color(0xFFFF5722).withOpacity(opacity),
        const Color(0xFFFF9800).withOpacity(opacity),
        const Color(0xFFFFC107).withOpacity(opacity),
      ],
    );
    
    final backgroundPaint = Paint()
      ..shader = gradient.createShader(backgroundRect)
      ..style = PaintingStyle.fill;
    
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 * scale;
    
    final backgroundRRect = RRect.fromRectAndRadius(backgroundRect, Radius.circular(25 * scale));
    canvas.drawRRect(backgroundRRect, backgroundPaint);
    canvas.drawRRect(backgroundRRect, borderPaint);
    
    final boltPaint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    
    final boltSize = textHeight * 0.8;
    final boltLeft = centerX - textWidth / 2 - boltSize / 2;
    final boltTop = centerY - boltSize / 2;
    
    _drawLightningBolt(canvas, boltLeft, boltTop, boltSize, boltPaint);
    
    final textOffset = Offset(
      centerX - textWidth / 2 + boltSize,
      centerY - textHeight / 2,
    );
    
    textPainter.paint(canvas, textOffset);
    
    final glowPaint = Paint()
      ..color = Colors.orange.withOpacity(opacity * 0.5 * (0.5 + 0.5 * sin(progress * 3 * pi)))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20 * scale);
    
    final glowRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: textWidth + 80 * scale,
      height: textHeight + 40 * scale,
    );
    
    final glowRRect = RRect.fromRectAndRadius(glowRect, Radius.circular(30 * scale));
    canvas.drawRRect(glowRRect, glowPaint);
  }

  void _drawLightningBolt(Canvas canvas, double left, double top, double size, Paint paint) {
    final path = Path();
    
    path.moveTo(left + size * 0.4, top);
    path.lineTo(left + size * 0.6, top + size * 0.35);
    path.lineTo(left + size * 0.5, top + size * 0.35);
    path.lineTo(left + size * 0.7, top + size);
    path.lineTo(left + size * 0.6, top + size * 0.65);
    path.lineTo(left + size * 0.8, top + size * 0.65);
    path.close();
    
    canvas.drawPath(path, paint);
  }

  Color _getPreviewColor() {
    if (previewColor != null) {
      return isValidPlacement 
          ? previewColor!.withOpacity(0.8)
          : Colors.red.withOpacity(0.6);
    }
    return isValidPlacement 
        ? Colors.green.withOpacity(0.8)
        : Colors.red.withOpacity(0.6);
  }

  Color _getCellColor(int value) {
    if (value == 0) return Colors.transparent;
    
    const colors = [
      Color(0xFFe76f51),
      Color(0xFF2a9d8f),
      Color(0xFFe9c46a),
      Color(0xFFf4a261),
      Color(0xFF264653),
      Color(0xFF8ac926),
      Color(0xFFff595e),
      Color(0xFF7209b7),
      Color(0xFFf72585),
      Color(0xFF4cc9f0),
    ];
    
    return colors[(value - 1) % colors.length];
  }

  bool _isCellInClearancePreview(int row, int col) {
    if (clearancePreview == null) return false;
    
    for (final match in clearancePreview!) {
      switch (match.type) {
        case MatchType.row:
          if (row == match.position) return true;
          break;
        case MatchType.column:
          if (col == match.position) return true;
          break;
        case MatchType.subGrid:
          final subGridRow = match.subGridRow!;
          final subGridCol = match.subGridCol!;
          if (row >= subGridRow && row < subGridRow + GameLogic.subGridSize &&
              col >= subGridCol && col < subGridCol + GameLogic.subGridSize) {
            return true;
          }
          break;
      }
    }
    return false;
  }

  Color _brightenColor(Color color, double factor) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + factor).clamp(0.0, 1.0)).toColor();
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) {
    return board != oldDelegate.board ||
        previewShape != oldDelegate.previewShape ||
        previewRow != oldDelegate.previewRow ||
        previewCol != oldDelegate.previewCol ||
        isValidPlacement != oldDelegate.isValidPlacement ||
        previewColor != oldDelegate.previewColor ||
        activeAnimations != oldDelegate.activeAnimations ||
        potentialMatches != oldDelegate.potentialMatches ||
        showPreview != oldDelegate.showPreview ||
        pointPopups != oldDelegate.pointPopups ||
        comboIndicators != oldDelegate.comboIndicators ||
        clearancePreview != oldDelegate.clearancePreview;
  }
}