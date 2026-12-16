import 'package:flutter/material.dart';

void main() => runApp(const ChessApp());

class ChessApp extends StatelessWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Chess Offline',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF58CC02),
      ),
      home: const BoardScreen(),
    );
  }
}

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key});

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  // Uppercase = white, lowercase = black, '' = empty.
  late List<List<String>> board;
  int? selR;
  int? selC;
  bool whiteTurn = true;

  static const Color lightSq = Color(0xFFEBF0D6);
  static const Color darkSq = Color(0xFF7FB069);
  static const Color selColor = Color(0xFFFFE066);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    board = [
      'rnbqkbnr'.split(''),
      'pppppppp'.split(''),
      List.filled(8, ''),
      List.filled(8, ''),
      List.filled(8, ''),
      List.filled(8, ''),
      'PPPPPPPP'.split(''),
      'RNBQKBNR'.split(''),
    ];
    selR = null;
    selC = null;
    whiteTurn = true;
  }

  bool _isWhite(String p) => p == p.toUpperCase();

  String _glyph(String p) {
    const map = {
      'k': '\u265A',
      'q': '\u265B',
      'r': '\u265C',
      'b': '\u265D',
      'n': '\u265E',
      'p': '\u265F',
    };
    return '${map[p.toLowerCase()]}\uFE0E';
  }

  void _onTap(int r, int c) {
    setState(() {
      final piece = board[r][c];
      final hasSel = selR != null && selC != null;

      if (piece.isNotEmpty && _isWhite(piece) == whiteTurn) {
        selR = r;
        selC = c;
        return;
      }
      if (hasSel) {
        board[r][c] = board[selR!][selC!];
        board[selR!][selC!] = '';
        selR = null;
        selC = null;
        whiteTurn = !whiteTurn;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF131F24),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131F24),
        foregroundColor: Colors.white,
        title: const Text('Chess Offline'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(_reset),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              whiteTurn ? 'Giliran: Putih' : 'Giliran: Hitam',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final cell = box.maxWidth / 8;
                      return GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                        ),
                        itemCount: 64,
                        itemBuilder: (context, i) {
                          final r = i ~/ 8;
                          final c = i % 8;
                          final isLight = (r + c) % 2 == 0;
                          final selected = selR == r && selC == c;
                          final p = board[r][c];
                          return GestureDetector(
                            onTap: () => _onTap(r, c),
                            child: Container(
                              color: selected
                                  ? selColor
                                  : (isLight ? lightSq : darkSq),
                              alignment: Alignment.center,
                              child: p.isEmpty
                                  ? null
                                  : Text(
                                      _glyph(p),
                                      style: TextStyle(
                                        fontSize: cell * 0.78,
                                        height: 1.0,
                                        color: _isWhite(p)
                                            ? Colors.white
                                            : const Color(0xFF1B2B1B),
                                        shadows: _isWhite(p)
                                            ? const [
                                                Shadow(
                                                  color: Color(0xFF1B2B1B),
                                                  blurRadius: 2,
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Prototype v0.1 - belum ada aturan catur, bot, suara, atau haptic.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
