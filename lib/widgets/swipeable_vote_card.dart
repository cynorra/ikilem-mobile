import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SwipeableVoteCard extends StatefulWidget {
  final String optionA;
  final String optionB;
  final ValueChanged<String> onVoted;

  const SwipeableVoteCard({
    super.key,
    required this.optionA,
    required this.optionB,
    required this.onVoted,
  });

  @override
  State<SwipeableVoteCard> createState() => _SwipeableVoteCardState();
}

class _SwipeableVoteCardState extends State<SwipeableVoteCard> {
  Offset _dragOffset = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Center(
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _dragOffset += details.delta;
          });
        },
        onPanEnd: (details) {
          if (_dragOffset.dx > screenWidth * 0.3) {
            HapticFeedback.mediumImpact();
            widget.onVoted('B');
          } else if (_dragOffset.dx < -screenWidth * 0.3) {
            HapticFeedback.mediumImpact();
            widget.onVoted('A');
          } else {
            setState(() {
              _dragOffset = Offset.zero;
            });
          }
        },
        child: Transform.translate(
          offset: _dragOffset,
          child: Transform.rotate(
            angle: _dragOffset.dx / 1000,
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                width: screenWidth * 0.85,
                height: 380,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Text(
                      'A: ${widget.optionA}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color:
                            _dragOffset.dx < 0 ? Colors.blue : Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const Divider(thickness: 1.5),
                    Text(
                      'B: ${widget.optionB}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color:
                            _dragOffset.dx > 0 ? Colors.purple : Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
