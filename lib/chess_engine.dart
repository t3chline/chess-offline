// Chess rules engine (pure Dart, no Flutter dependency).
// Board index = row * 8 + col. Row 0 = rank 8 (black side), row 7 = rank 1 (white side).
// Pieces: uppercase = white (K Q R B N P), lowercase = black, '' = empty.

class Move {
  final int from;
  final int to;
  final String promo; // '' or one of q r b n (lowercase)
  final bool capture;
  final bool enPassant;
  final bool castle;

  const Move(
    this.from,
    this.to, {
    this.promo = '',
    this.capture = false,
    this.enPassant = false,
    this.castle = false,
  });
}

enum GameResult {
  ongoing,
  checkmate,
  stalemate,
  insufficient,
  fiftyMove,
  repetition,
}

bool isWhitePiece(String p) => p == p.toUpperCase();

class Game {
  List<String> sq;
  bool whiteToMove;
  bool wK;
  bool wQ;
  bool bK;
  bool bQ;
  int ep; // en passant target square, -1 if none
  int half; // half-move clock for the 50-move rule
  int full;
  final Map<String, int> _seen = {};
  List<Move> legalMoves = [];
  GameResult result = GameResult.ongoing;

  static const List<List<int>> _nOff = [
    [-2, -1], [-2, 1], [-1, -2], [-1, 2], [1, -2], [1, 2], [2, -1], [2, 1],
  ];
  static const List<List<int>> _kOff = [
    [-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1],
  ];
  static const List<List<int>> _bDir = [
    [-1, -1], [-1, 1], [1, -1], [1, 1],
  ];
  static const List<List<int>> _rDir = [
    [-1, 0], [1, 0], [0, -1], [0, 1],
  ];

  Game()
      : sq = _initial(),
        whiteToMove = true,
        wK = true,
        wQ = true,
        bK = true,
        bQ = true,
        ep = -1,
        half = 0,
        full = 1 {
    _refresh();
  }

  Game._copy(Game o)
      : sq = List<String>.from(o.sq),
        whiteToMove = o.whiteToMove,
        wK = o.wK,
        wQ = o.wQ,
        bK = o.bK,
        bQ = o.bQ,
        ep = o.ep,
        half = o.half,
        full = o.full;

  static List<String> _initial() {
    final l = <String>[];
    l.addAll('rnbqkbnr'.split(''));
    l.addAll(List<String>.filled(8, 'p'));
    l.addAll(List<String>.filled(32, ''));
    l.addAll(List<String>.filled(8, 'P'));
    l.addAll('RNBQKBNR'.split(''));
    return l;
  }

  String pieceAt(int i) => sq[i];

  bool get inCheck => _attacked(_kingIdx(whiteToMove), !whiteToMove);

  int get kingSquare => _kingIdx(whiteToMove);

  bool _in(int r, int c) => r >= 0 && r < 8 && c >= 0 && c < 8;

  int _kingIdx(bool white) => sq.indexOf(white ? 'K' : 'k');

  bool _attacked(int idx, bool byWhite) {
    final r = idx ~/ 8;
    final c = idx % 8;

    final pr = byWhite ? r + 1 : r - 1;
    final pawn = byWhite ? 'P' : 'p';
    for (final dc in const [-1, 1]) {
      final nc = c + dc;
      if (_in(pr, nc) && sq[pr * 8 + nc] == pawn) return true;
    }

    final knight = byWhite ? 'N' : 'n';
    for (final o in _nOff) {
      final nr = r + o[0];
      final nc = c + o[1];
      if (_in(nr, nc) && sq[nr * 8 + nc] == knight) return true;
    }

    final king = byWhite ? 'K' : 'k';
    for (final o in _kOff) {
      final nr = r + o[0];
      final nc = c + o[1];
      if (_in(nr, nc) && sq[nr * 8 + nc] == king) return true;
    }

    final bishop = byWhite ? 'B' : 'b';
    final rook = byWhite ? 'R' : 'r';
    final queen = byWhite ? 'Q' : 'q';

    for (final d in _bDir) {
      var nr = r + d[0];
      var nc = c + d[1];
      while (_in(nr, nc)) {
        final p = sq[nr * 8 + nc];
        if (p.isNotEmpty) {
          if (p == bishop || p == queen) return true;
          break;
        }
        nr += d[0];
        nc += d[1];
      }
    }

    for (final d in _rDir) {
      var nr = r + d[0];
      var nc = c + d[1];
      while (_in(nr, nc)) {
        final p = sq[nr * 8 + nc];
        if (p.isNotEmpty) {
          if (p == rook || p == queen) return true;
          break;
        }
        nr += d[0];
        nc += d[1];
      }
    }
    return false;
  }

  List<Move> _pseudo() {
    final out = <Move>[];
    final white = whiteToMove;

    for (var i = 0; i < 64; i++) {
      final p = sq[i];
      if (p.isEmpty || isWhitePiece(p) != white) continue;
      final r = i ~/ 8;
      final c = i % 8;
      final t = p.toLowerCase();

      if (t == 'p') {
        final dr = white ? -1 : 1;
        final startRow = white ? 6 : 1;
        final promoRow = white ? 0 : 7;
        final nr = r + dr;
        if (nr >= 0 && nr < 8) {
          if (sq[nr * 8 + c].isEmpty) {
            if (nr == promoRow) {
              for (final pr in const ['q', 'r', 'b', 'n']) {
                out.add(Move(i, nr * 8 + c, promo: pr));
              }
            } else {
              out.add(Move(i, nr * 8 + c));
              if (r == startRow) {
                final two = (r + 2 * dr) * 8 + c;
                if (sq[two].isEmpty) out.add(Move(i, two));
              }
            }
          }
          for (final dc in const [-1, 1]) {
            final nc = c + dc;
            if (nc < 0 || nc > 7) continue;
            final ti = nr * 8 + nc;
            final tp = sq[ti];
            if (tp.isNotEmpty && isWhitePiece(tp) != white) {
              if (nr == promoRow) {
                for (final pr in const ['q', 'r', 'b', 'n']) {
                  out.add(Move(i, ti, promo: pr, capture: true));
                }
              } else {
                out.add(Move(i, ti, capture: true));
              }
            } else if (tp.isEmpty && ti == ep) {
              out.add(Move(i, ti, capture: true, enPassant: true));
            }
          }
        }
      } else if (t == 'n' || t == 'k') {
        final offs = t == 'n' ? _nOff : _kOff;
        for (final o in offs) {
          final nr = r + o[0];
          final nc = c + o[1];
          if (!_in(nr, nc)) continue;
          final ti = nr * 8 + nc;
          final tp = sq[ti];
          if (tp.isEmpty) {
            out.add(Move(i, ti));
          } else if (isWhitePiece(tp) != white) {
            out.add(Move(i, ti, capture: true));
          }
        }
      } else {
        final dirs = <List<int>>[];
        if (t == 'b' || t == 'q') dirs.addAll(_bDir);
        if (t == 'r' || t == 'q') dirs.addAll(_rDir);
        for (final d in dirs) {
          var nr = r + d[0];
          var nc = c + d[1];
          while (_in(nr, nc)) {
            final ti = nr * 8 + nc;
            final tp = sq[ti];
            if (tp.isEmpty) {
              out.add(Move(i, ti));
            } else {
              if (isWhitePiece(tp) != white) {
                out.add(Move(i, ti, capture: true));
              }
              break;
            }
            nr += d[0];
            nc += d[1];
          }
        }
      }
    }

    // Castling
    if (white && sq[60] == 'K' && !_attacked(60, false)) {
      if (wK &&
          sq[61].isEmpty &&
          sq[62].isEmpty &&
          sq[63] == 'R' &&
          !_attacked(61, false) &&
          !_attacked(62, false)) {
        out.add(const Move(60, 62, castle: true));
      }
      if (wQ &&
          sq[59].isEmpty &&
          sq[58].isEmpty &&
          sq[57].isEmpty &&
          sq[56] == 'R' &&
          !_attacked(59, false) &&
          !_attacked(58, false)) {
        out.add(const Move(60, 58, castle: true));
      }
    }
    if (!white && sq[4] == 'k' && !_attacked(4, true)) {
      if (bK &&
          sq[5].isEmpty &&
          sq[6].isEmpty &&
          sq[7] == 'r' &&
          !_attacked(5, true) &&
          !_attacked(6, true)) {
        out.add(const Move(4, 6, castle: true));
      }
      if (bQ &&
          sq[3].isEmpty &&
          sq[2].isEmpty &&
          sq[1].isEmpty &&
          sq[0] == 'r' &&
          !_attacked(3, true) &&
          !_attacked(2, true)) {
        out.add(const Move(4, 2, castle: true));
      }
    }
    return out;
  }

  void _apply(Move m) {
    final p = sq[m.from];
    final white = isWhitePiece(p);
    final captured = sq[m.to];

    if (p.toLowerCase() == 'p' || captured.isNotEmpty || m.enPassant) {
      half = 0;
    } else {
      half += 1;
    }

    sq[m.to] = p;
    sq[m.from] = '';

    if (m.enPassant) {
      sq[m.to + (white ? 8 : -8)] = '';
    }
    if (m.promo.isNotEmpty) {
      sq[m.to] = white ? m.promo.toUpperCase() : m.promo.toLowerCase();
    }
    if (m.castle) {
      if (m.to == 62) {
        sq[61] = sq[63];
        sq[63] = '';
      } else if (m.to == 58) {
        sq[59] = sq[56];
        sq[56] = '';
      } else if (m.to == 6) {
        sq[5] = sq[7];
        sq[7] = '';
      } else if (m.to == 2) {
        sq[3] = sq[0];
        sq[0] = '';
      }
    }

    if (p == 'K') {
      wK = false;
      wQ = false;
    }
    if (p == 'k') {
      bK = false;
      bQ = false;
    }
    for (final x in [m.from, m.to]) {
      if (x == 63) wK = false;
      if (x == 56) wQ = false;
      if (x == 7) bK = false;
      if (x == 0) bQ = false;
    }

    if (p.toLowerCase() == 'p' && (m.to - m.from).abs() == 16) {
      ep = (m.from + m.to) ~/ 2;
    } else {
      ep = -1;
    }

    if (!white) full += 1;
    whiteToMove = !white;
  }

  List<Move> _computeLegal() {
    final out = <Move>[];
    final mover = whiteToMove;
    for (final m in _pseudo()) {
      final g = Game._copy(this);
      g._apply(m);
      if (!g._attacked(g._kingIdx(mover), !mover)) out.add(m);
    }
    return out;
  }

  bool _insufficient() {
    final others = <int>[];
    for (var i = 0; i < 64; i++) {
      final p = sq[i];
      if (p.isEmpty) continue;
      final t = p.toLowerCase();
      if (t == 'k') continue;
      if (t == 'p' || t == 'r' || t == 'q') return false;
      others.add(i);
    }
    if (others.isEmpty) return true;
    if (others.length == 1) return true; // K + single minor piece vs K
    // Only bishops left, all on the same colour of square.
    var allBishops = true;
    for (final i in others) {
      if (sq[i].toLowerCase() != 'b') allBishops = false;
    }
    if (!allBishops) return false;
    final color = ((others.first ~/ 8) + (others.first % 8)) % 2;
    for (final i in others) {
      if (((i ~/ 8) + (i % 8)) % 2 != color) return false;
    }
    return true;
  }

  String _key() {
    final b = StringBuffer();
    for (final p in sq) {
      b.write(p.isEmpty ? '.' : p);
    }
    b.write(whiteToMove ? 'w' : 'b');
    b.write(wK ? 'K' : '-');
    b.write(wQ ? 'Q' : '-');
    b.write(bK ? 'k' : '-');
    b.write(bQ ? 'q' : '-');
    b.write(ep);
    return b.toString();
  }

  GameResult _computeResult() {
    if (legalMoves.isEmpty) {
      return inCheck ? GameResult.checkmate : GameResult.stalemate;
    }
    if (_insufficient()) return GameResult.insufficient;
    if (half >= 100) return GameResult.fiftyMove;
    if ((_seen[_key()] ?? 0) >= 3) return GameResult.repetition;
    return GameResult.ongoing;
  }

  void _refresh() {
    legalMoves = _computeLegal();
    final k = _key();
    _seen[k] = (_seen[k] ?? 0) + 1;
    result = _computeResult();
  }

  /// Legal moves for the piece standing on [from].
  List<Move> movesFrom(int from) {
    return legalMoves.where((m) => m.from == from).toList();
  }

  /// Plays a legal move (must come from [legalMoves]).
  void makeMove(Move m) {
    _apply(m);
    _refresh();
  }
}
