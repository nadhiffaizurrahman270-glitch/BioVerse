/// Periode papan peringkat (nilai [apiValue] sama dengan parameter backend).
enum LeaderboardPeriod {
  all('all', 'Semua waktu'),
  week('week', 'Minggu ini'),
  month('month', '30 hari');

  const LeaderboardPeriod(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Satu baris papan peringkat dari `GET /leaderboard`.
class LeaderboardEntry {
  final int rank;
  final int userId;
  final String name;
  final int avatarIndex;
  final int totalScore;
  final int quizzesDone;

  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.name,
    this.avatarIndex = 0,
    this.totalScore = 0,
    this.quizzesDone = 0,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    int number(dynamic v) => v is num ? v.toInt() : 0;
    final rawName = json['nama'] ?? json['name'];
    return LeaderboardEntry(
      rank: number(json['rank']),
      userId: number(json['user_id'] ?? json['userId']),
      name: (rawName is String && rawName.trim().isNotEmpty)
          ? rawName.trim()
          : 'Explorer',
      avatarIndex: number(json['avatar_index'] ?? json['avatarIndex']),
      totalScore: number(json['total_score'] ?? json['totalScore']),
      quizzesDone: number(json['quizzes_done'] ?? json['quizzesDone']),
    );
  }
}

/// Peringkat pengguna yang sedang login, dari `GET /leaderboard/me`.
class MyRank {
  /// null = belum punya skor pada periode ini.
  final int? rank;
  final int totalScore;
  final int quizzesDone;
  final int totalPlayers;

  const MyRank({
    this.rank,
    this.totalScore = 0,
    this.quizzesDone = 0,
    this.totalPlayers = 0,
  });

  factory MyRank.fromJson(Map<String, dynamic> json) {
    int number(dynamic v) => v is num ? v.toInt() : 0;
    final rank = json['rank'];
    return MyRank(
      rank: rank is num ? rank.toInt() : null,
      totalScore: number(json['total_score']),
      quizzesDone: number(json['quizzes_done']),
      totalPlayers: number(json['total_players']),
    );
  }
}
