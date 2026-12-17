import 'package:flutter/material.dart';

import 'chess_engine.dart';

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

/// Game events. v0.6 will hook sound + haptic feedback onto these.
enum GameEvent {
  select,
  move,
  capture,
  castle,
  promote,
  check,
  checkmate,
  draw,
}

/// One piece on screen. Keeps its identity so it can slide between squares.
class PieceView {
  final int id;
  String ch;
  int idx;
  bool dying = false;

  PieceView(this.id, this.ch, this.idx);
}

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key});

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late Game game;
  late List<PieceView> views;
  int _nextId = 0;
  int? selIdx;
  List<Move> selMoves = [];
  bool busy = false;
  int points = 0;
  String botExpr = 'neutral';
  String botLine = 'Giliran lu. Jalan, jangan kelamaan.';

  static const Color bg = Color(0xFF131F24);
  static const Color sqLight = Color(0xFF283942);
  static const Color sqDark = Color(0xFF151E25);
  static const Color frame = Color(0xFF34404C);
  static const Color border = Color(0xFF37464F);
  static const Color dotColor = Color(0xFF6E7F89);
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
    game = Game();
    views = [];
    for (var i = 0; i < 64; i++) {
      final p = game.pieceAt(i);
      if (p.isNotEmpty) {
        views.add(PieceView(_nextId++, p, i));
      }
    }
    selIdx = null;
    selMoves = [];
    busy = false;
    points = 0;
    botExpr = 'neutral';
    botLine = 'Giliran lu. Jalan, jangan kelamaan.';
  }

  // Hook for sound + haptic (v0.6). Fired for every move, whoever plays it.
  void _onEvent(GameEvent e) {}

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

  PieceView? _viewAt(int idx) {
    for (final v in views) {
      if (!v.dying && v.idx == idx) return v;
    }
    return null;
  }

  // ---------- input ----------

  void _onBoardTap(Offset pos, double size) {
    final cell = size / 8;
    var c = (pos.dx / cell).floor();
    var r = (pos.dy / cell).floor();
    if (c < 0) c = 0;
    if (c > 7) c = 7;
    if (r < 0) r = 0;
    if (r > 7) r = 7;
    _handleTap(r * 8 + c);
  }

  Future<void> _handleTap(int idx) async {
    if (game.result != GameResult.ongoing || busy) return;
    final p = game.pieceAt(idx);

    if (p.isNotEmpty && isWhitePiece(p) == game.whiteToMove) {
      if (selIdx == idx) {
        setState(() {
          selIdx = null;
          selMoves = [];
        });
        return;
      }
      setState(() {
        selIdx = idx;
        selMoves = game.movesFrom(idx);
      });
      _onEvent(GameEvent.select);
      return;
    }

    if (selIdx == null) return;

    final candidates = selMoves.where((m) => m.to == idx).toList();
    if (candidates.isEmpty) {
      setState(() {
        selIdx = null;
        selMoves = [];
      });
      return;
    }

    var move = candidates.first;
    if (candidates.length > 1) {
      busy = true;
      final choice = await _askPromotion(game.whiteToMove);
      busy = false;
      if (choice == null) return;
      move = candidates.firstWhere((m) => m.promo == choice);
    }
    _playMove(move);
  }

  Future<String?> _askPromotion(bool white) {
    final side = white ? 'w' : 'b';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1F2C33),
        title: const Text('Promosi pion'),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final k in const ['q', 'r', 'b', 'n'])
              InkWell(
                onTap: () => Navigator.of(ctx).pop(k),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Image.asset(
                      'assets/${side}_${pieceNames[k]}.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------- playing a move ----------

  void _playMove(Move m) {
    final white = game.whiteToMove;
    var ev = GameEvent.move;
    String? endTitle;
    String? endBody;

    setState(() {
      final moving = _viewAt(m.from);
      if (moving == null) return;

      var captured = false;
      if (m.capture) {
        final capIdx = m.enPassant ? m.to + (white ? 8 : -8) : m.to;
        final victim = _viewAt(capIdx);
        if (victim != null) {
          captured = true;
          victim.dying = true;
          if (white) points += _value(victim.ch);
          Future.delayed(const Duration(milliseconds: 350), () {
            if (mounted) setState(() => views.remove(victim));
          });
        }
      }

      moving.idx = m.to;
      if (m.promo.isNotEmpty) {
        moving.ch = white ? m.promo.toUpperCase() : m.promo.toLowerCase();
      }
      if (m.castle) {
        int rookFrom = -1;
        int rookTo = -1;
        if (m.to == 62) {
          rookFrom = 63;
          rookTo = 61;
        } else if (m.to == 58) {
          rookFrom = 56;
          rookTo = 59;
        } else if (m.to == 6) {
          rookFrom = 7;
          rookTo = 5;
        } else if (m.to == 2) {
          rookFrom = 0;
          rookTo = 3;
        }
        final rook = _viewAt(rookFrom);
        if (rook != null) rook.idx = rookTo;
      }

      // bring the moving piece to the front while it slides
      views.remove(moving);
      views.add(moving);

      game.makeMove(m);
      selIdx = null;
      selMoves = [];

      final res = game.result;
      if (res == GameResult.checkmate) {
        ev = GameEvent.checkmate;
        botExpr = white ? 'crying' : 'win';
        botLine = white ? 'Skakmat... oke, lu menang.' : 'Skakmat! Gw menang.';
        endTitle = 'Skakmat!';
        endBody = white ? 'Putih menang.' : 'Hitam menang.';
      } else if (res != GameResult.ongoing) {
        ev = GameEvent.draw;
        botExpr = 'bored';
        botLine = 'Seri. Gitu doang?';
        endTitle = 'Seri';
        endBody = _drawText(res);
      } else if (game.inCheck) {
        ev = GameEvent.check;
        botExpr = white ? 'nervous' : 'smug';
        botLine = white ? 'Skak! Eh... bentar, gw mikir.' : 'Skak! Raja lu keok.';
      } else if (captured) {
        ev = GameEvent.capture;
        botExpr = white ? 'shocked' : 'smug';
        botLine = white ? 'Eh, bidak gw! Curang lu.' : 'Satu bidak lu gw ambil.';
      } else {
        if (m.castle) {
          ev = GameEvent.castle;
        } else if (m.promo.isNotEmpty) {
          ev = GameEvent.promote;
        }
        botExpr = white ? 'thinking' : 'neutral';
        botLine = white ? 'Hmm... boleh juga langkah itu.' : 'Giliran lu lagi.';
      }
    });

    _onEvent(ev);
    if (endTitle != null) _showEndDialog(endTitle!, endBody ?? '');
  }

  String _drawText(GameResult r) {
    switch (r) {
      case GameResult.stalemate:
        return 'Stalemate: tidak ada langkah legal, tapi raja tidak diskak.';
      case GameResult.insufficient:
        return 'Bidak yang tersisa tidak cukup untuk skakmat.';
      case GameResult.fiftyMove:
        return 'Aturan 50 langkah tanpa makan atau gerak pion.';
      case GameResult.repetition:
        return 'Posisi yang sama muncul 3 kali.';
      default:
        return '';
    }
  }

  void _showEndDialog(String title, String body) {
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1F2C33),
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(_reset);
              },
              child: const Text('Main lagi'),
            ),
          ],
        ),
      );
    });
  }

  // ---------- widgets ----------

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

  Widget _pieceImage(String p, double cell) {
    final name = pieceNames[p.toLowerCase()]!;
    final side = isWhitePiece(p) ? 'w' : 'b';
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
              color: isWhitePiece(p) ? Colors.white : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }

  Color _sqColor(int i, Set<int> captureSquares, int checkIdx) {
    final r = i ~/ 8;
    final c = i % 8;
    var base = (r + c) % 2 == 1 ? sqLight : sqDark;
    if (captureSquares.contains(i)) {
      base = Color.alphaBlend(const Color(0x33FFFFFF), base);
    }
    if (i == checkIdx) {
      base = Color.alphaBlend(const Color(0x55FF4B4B), base);
    }
    return base;
  }

  Widget _boardWidget() {
    final captureSquares = <int>{};
    final emptyTargets = <int>[];
    for (final m in selMoves) {
      if (m.capture) {
        captureSquares.add(m.to);
      } else {
        emptyTargets.add(m.to);
      }
    }
    final checkIdx = game.inCheck ? game.kingSquare : -1;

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
              final size = box.maxWidth;
              final cell = size / 8;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _onBoardTap(d.localPosition, size),
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    children: [
                      for (var i = 0; i < 64; i++)
                        Positioned(
                          left: (i % 8) * cell,
                          top: (i ~/ 8) * cell,
                          width: cell,
                          height: cell,
                          child: ColoredBox(
                            color: _sqColor(i, captureSquares, checkIdx),
                          ),
                        ),
                      for (final v in views)
                        AnimatedPositioned(
                          key: ValueKey(v.id),
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          left: (v.idx % 8) * cell,
                          top: (v.idx ~/ 8) * cell,
                          width: cell,
                          height: cell,
                          child: AnimatedScale(
                            scale: v.dying
                                ? 0.5
                                : (selIdx == v.idx ? 1.14 : 1.0),
                            duration: const Duration(milliseconds: 160),
                            child: AnimatedOpacity(
                              opacity: v.dying ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 260),
                              child: _pieceImage(v.ch, cell),
                            ),
                          ),
                        ),
                      for (final t in emptyTargets)
                        Positioned(
                          key: ValueKey('dot$t'),
                          left: (t % 8) * cell,
                          top: (t ~/ 8) * cell,
                          width: cell,
                          height: cell,
                          child: Center(
                            child: Container(
                              width: cell * 0.22,
                              height: cell * 0.22,
                              decoration: const BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _turnText() {
    final side = game.whiteToMove ? 'Putih' : 'Hitam';
    if (game.result == GameResult.ongoing && game.inCheck) {
      return 'Giliran: $side - SKAK!';
    }
    return 'Giliran: $side';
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
                  _turnText(),
                  style: const TextStyle(color: Colors.white54, fontSize: 15),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'v0.4 - aturan catur lengkap. Bot AI, suara, dan haptic belum ada.',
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
