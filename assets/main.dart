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
        brightness: Brightness.dark,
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
  int points = 0;
  String botExpr = 'neutral';
  String botLine = 'Giliran lu. Jalan, jangan kelamaan.';

  static const Color bg = Color(0xFF131F24);
  static const Color sqLight = Color(0xFF283942);
  static const Color sqDark = Color(0xFF151E25);
  static const Color frame = Color(0xFF34404C);
  static const Color border = Color(0xFF37464F);
  static const Color selColor = Color(0x6658CC02);
  static const Color green = Color(0xFF58CC02);
  static const Color yellow = Color(0xFFFFC800);

  static const Map<String, String> pieceNames = {
    'k': 'king',
    'q': 'queen',
    'r': 'rook',
    'b': 'bishop',
    'n': 'knight',
    'p': 'pawn',
  };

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
    points = 0;
    botExpr = 'neutral';
    botLine = 'Giliran lu. Jalan, jangan kelamaan.';
  }

  bool _isWhite(String p) => p == p.toUpperCase();

  int _value(String p) {
    switch (p.toLowerCase()) {
      case 'p':
        return 1;
      case 'n':
      case 'b':
        return 3;
      case 'r':
        return 5;
      case 'q':
        return 9;
      default:
        return 0;
    }
  }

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
        final moving = board[selR!][selC!];
        final captured = board[r][c];
        board[r][c] = moving;
        board[selR!][selC!] = '';
        selR = null;
        selC = null;

        if (captured.isNotEmpty) {
          if (whiteTurn) points += _value(captured);
          botExpr = whiteTurn ? 'shocked' : 'smug';
          botLine = whiteTurn
              ? 'Eh, bidak gw! Curang lu.'
              : 'Satu bidak lu gw ambil.';
        } else {
          botExpr = whiteTurn ? 'thinking' : 'neutral';
          botLine =
              whiteTurn ? 'Hmm... boleh juga langkah itu.' : 'Giliran lu lagi.';
        }
        whiteTurn = !whiteTurn;
      }
    });
  }

  Widget _hudCell(IconData icon, Color color, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hud() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.close, color: Colors.white54, size: 30),
          onPressed: () => setState(_reset),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: border, width: 2),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _hudCell(Icons.trending_up, green, '$points POINTS'),
                ),
                Container(width: 2, height: 32, color: border),
                Expanded(
                  child: _hudCell(Icons.timer, yellow, '15:00'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _botPanel() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 130,
          height: 116,
          child: Image.asset(
            'assets/trickster_$botExpr.png',
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (ctx, err, st) =>
                const Icon(Icons.face, size: 80, color: Colors.white54),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: border, width: 2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              botLine,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _piece(String p, double cell) {
    final name = pieceNames[p.toLowerCase()]!;
    final side = _isWhite(p) ? 'w' : 'b';
    return Padding(
      padding: EdgeInsets.all(cell * 0.02),
      child: Image.asset(
        'assets/${side}_$name.png',
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (ctx, err, st) => Center(
          child: Text(
            _glyph(p),
            style: TextStyle(
              fontSize: cell * 0.7,
              height: 1.0,
              color: _isWhite(p) ? Colors.white : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _boardWidget() {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: frame,
          borderRadius: BorderRadius.circular(14),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = box.maxWidth / 8;
              return GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                ),
                itemCount: 64,
                itemBuilder: (context, i) {
                  final r = i ~/ 8;
                  final c = i % 8;
                  final isLight = (r + c) % 2 == 1;
                  final selected = selR == r && selC == c;
                  final p = board[r][c];
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _onTap(r, c),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(color: isLight ? sqLight : sqDark),
                        if (selected) Container(color: selColor),
                        if (p.isNotEmpty) _piece(p, cell),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hud(),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Play Chess',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _botPanel(),
              const SizedBox(height: 12),
              _boardWidget(),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  whiteTurn ? 'Giliran: Putih' : 'Giliran: Hitam',
                  style: const TextStyle(color: Colors.white54, fontSize: 15),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'v0.2 - aturan catur, bot AI, suara, dan haptic belum ada.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white30, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
