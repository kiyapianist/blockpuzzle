import 'package:flutter/material.dart';
import '../game_logic.dart';

class BlockWidget extends StatelessWidget {
  final Block block;
  final double cellSize;
  final VoidCallback? onTap;

  const BlockWidget({
    Key? key,
    required this.block,
    required this.cellSize,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: block.width * cellSize,
        maxHeight: block.height * cellSize,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int row = 0; row < block.height; row++)
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int col = 0; col < block.width; col++)
                  Container(
                    width: cellSize - 1,
                    height: cellSize - 1,
                    margin: EdgeInsets.all(0.5),
                    decoration: BoxDecoration(
                      color: block.shape[row][col] ? block.color : Colors.transparent,
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: block.shape[row][col] 
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 2,
                                offset: Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}