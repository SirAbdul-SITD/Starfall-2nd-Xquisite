class Puzzle {
  final int id;
  final String tier;
  final int n;
  final List<List<int>> regions; // region id per cell
  final List<List<bool>> solution; // true = star

  Puzzle({
    required this.id,
    required this.tier,
    required this.n,
    required this.regions,
    required this.solution,
  });

  factory Puzzle.fromJson(Map<String, dynamic> j) {
    final n = j['n'] as int;
    final rf = (j['regions'] as List).map((e) => e as int).toList();
    final sf = (j['solution'] as List).map((e) => e as int).toList();
    return Puzzle(
      id: j['id'] as int,
      tier: j['tier'] as String,
      n: n,
      regions: List.generate(n, (r) => List.generate(n, (c) => rf[r * n + c])),
      solution:
          List.generate(n, (r) => List.generate(n, (c) => sf[r * n + c] == 1)),
    );
  }
}
