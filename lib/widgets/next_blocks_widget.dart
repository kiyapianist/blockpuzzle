/*import 'package:flutter/material.dart';
import 'dart:ui';
import '../game_logic.dart';
import 'block_widget.dart';

class NextBlocksWidget extends StatefulWidget {
  final List<Block> nextBlocks;
  final Function(Block, Offset, Size) onBlockDragStart;
  final Function() onBlockDragEnd;
  final Gradient? backgroundGradient;

  const NextBlocksWidget({
    Key? key,
    required this.nextBlocks,
    required this.onBlockDragStart,
    required this.onBlockDragEnd,
    this.backgroundGradient,
  }) : super(key: key);

  @override
  State<NextBlocksWidget> createState() => _NextBlocksWidgetState();
}

class _NextBlocksWidgetState extends State<NextBlocksWidget> {
  // Track which blocks are currently being dragged
  final Set<Block> _draggingBlocks = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160, // Increased height to accommodate larger blocks
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: widget.backgroundGradient,
        color: widget.backgroundGradient == null ? Colors.black.withOpacity(0.05) : null,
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
          Text(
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
          ),
          SizedBox(height: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (int i = 0; i < widget.nextBlocks.length; i++)
                  if (i < widget.nextBlocks.length)
                    _buildDraggableBlock(context, widget.nextBlocks[i], i),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraggableBlock(BuildContext context, Block block, int index) {
    final cellSize = 18.0; // Increased from 12.0 to 18.0
    final maxBlockSize = 90.0; // Increased from 70.0 to 90.0
    final isDragging = _draggingBlocks.contains(block);
    
    // Calculate the actual block size
    final blockWidth = block.width * cellSize;
    final blockHeight = block.height * cellSize;
    
    return Container(
      key: ValueKey('next_block_${block.hashCode}_$index'),
      constraints: BoxConstraints(
        maxWidth: maxBlockSize,
        maxHeight: maxBlockSize,
      ),
      child: Draggable<Block>(
        data: block,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        // Use a properly sized feedback that matches the board preview
        feedback: Material(
          type: MaterialType.transparency,
          child: Container(
            width: blockWidth,
            height: blockHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: BlockWidget(
              block: block,
              cellSize: cellSize, // Use the same cell size for consistency
              onTap: null,
            ),
          ),
        ),
        onDragStarted: () {
          setState(() {
            _draggingBlocks.add(block);
          });
          
          final RenderBox renderBox = context.findRenderObject() as RenderBox;
          final localPosition = renderBox.globalToLocal(Offset.zero);
          widget.onBlockDragStart(block, localPosition, Size(blockWidth, blockHeight));
        },
        onDragEnd: (details) {
          setState(() {
            _draggingBlocks.remove(block);
          });
          widget.onBlockDragEnd();
        },
        onDraggableCanceled: (velocity, offset) {
          setState(() {
            _draggingBlocks.remove(block);
          });
          widget.onBlockDragEnd();
        },
        childWhenDragging: Opacity(
          opacity: 0.2,
          child: Container(
            width: maxBlockSize,
            height: maxBlockSize,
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
              width: maxBlockSize,
              height: maxBlockSize,
              padding: EdgeInsets.all(10), // Increased padding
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
                  cellSize: cellSize,
                  onTap: null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _draggingBlocks.clear();
    super.dispose();
  }
}*/