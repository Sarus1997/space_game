import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_types.dart';

class GameRunRecord {
  const GameRunRecord({
    required this.score,
    required this.wave,
    required this.kills,
    required this.sparksEarned,
    required this.playedAt,
  });

  final int score;
  final int wave;
  final int kills;
  final int sparksEarned;
  final DateTime playedAt;

  Map<String, Object> toJson() => {
    'score': score,
    'wave': wave,
    'kills': kills,
    'sparksEarned': sparksEarned,
    'playedAt': playedAt.toIso8601String(),
  };

  factory GameRunRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid game run record.');
    }

    return GameRunRecord(
      score: GameSaveData._readNonNegativeInt(value, 'score'),
      wave: GameSaveData._readNonNegativeInt(value, 'wave'),
      kills: GameSaveData._readNonNegativeInt(value, 'kills'),
      sparksEarned: GameSaveData._readNonNegativeInt(value, 'sparksEarned'),
      playedAt: DateTime.parse(GameSaveData._readString(value, 'playedAt')),
    );
  }
}

class GameSaveData {
  GameSaveData({
    this.highScore = 0,
    this.sparks = 0,
    this.hullLevel = 0,
    this.dashLevel = 0,
    this.magnetLevel = 0,
    this.rapidLevel = 0,
    this.controlScheme = TouchControlScheme.floatingJoystick,
    this.autoFire = true,
    this.autoAssist = true,
    this.hasSeenTutorial = false,
    this.completedRuns = 0,
    this.totalScore = 0,
    this.totalKills = 0,
    this.totalSparksEarned = 0,
    this.highestWave = 0,
    List<GameRunRecord>? recentRuns,
    List<GameRunRecord>? topScores,
    Set<String>? achievements,
  }) : recentRuns = recentRuns ?? [],
       topScores = topScores ?? [],
       achievements = achievements ?? {};

  static const _schemaVersion = 1;
  static const _maxSavedRuns = 10;

  int highScore;
  int sparks;
  int hullLevel;
  int dashLevel;
  int magnetLevel;
  int rapidLevel;
  TouchControlScheme controlScheme;
  bool autoFire;
  bool autoAssist;
  bool hasSeenTutorial;
  int completedRuns;
  int totalScore;
  int totalKills;
  int totalSparksEarned;
  int highestWave;
  final List<GameRunRecord> recentRuns;
  final List<GameRunRecord> topScores;
  final Set<String> achievements;

  void recordRun(GameRunRecord run) {
    completedRuns++;
    totalScore += run.score;
    totalKills += run.kills;
    totalSparksEarned += run.sparksEarned;
    highScore = highScore < run.score ? run.score : highScore;
    highestWave = highestWave < run.wave ? run.wave : highestWave;

    recentRuns.insert(0, run);
    if (recentRuns.length > _maxSavedRuns) {
      recentRuns.removeRange(_maxSavedRuns, recentRuns.length);
    }

    topScores.add(run);
    topScores.sort((a, b) => b.score.compareTo(a.score));
    if (topScores.length > _maxSavedRuns) {
      topScores.removeRange(_maxSavedRuns, topScores.length);
    }

    if (completedRuns >= 1) achievements.add('first_run');
    if (highestWave >= 5) achievements.add('wave_5');
    if (highestWave >= 10) achievements.add('wave_10');
    if (highScore >= 5000) achievements.add('score_5000');
    if (totalKills >= 100) achievements.add('kills_100');
  }

  Map<String, Object> toJson() => {
    'schemaVersion': _schemaVersion,
    'highScore': highScore,
    'sparks': sparks,
    'hullLevel': hullLevel,
    'dashLevel': dashLevel,
    'magnetLevel': magnetLevel,
    'rapidLevel': rapidLevel,
    'controlScheme': controlScheme.name,
    'autoFire': autoFire,
    'autoAssist': autoAssist,
    'hasSeenTutorial': hasSeenTutorial,
    'completedRuns': completedRuns,
    'totalScore': totalScore,
    'totalKills': totalKills,
    'totalSparksEarned': totalSparksEarned,
    'highestWave': highestWave,
    'recentRuns': recentRuns.map((run) => run.toJson()).toList(),
    'topScores': topScores.map((run) => run.toJson()).toList(),
    'achievements': achievements.toList(),
  };

  String encode() => jsonEncode(toJson());

  factory GameSaveData.decode(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid saved game data.');
    }
    if (_readNonNegativeInt(decoded, 'schemaVersion') != _schemaVersion) {
      throw const FormatException('Unsupported saved game data version.');
    }

    final controlSchemeName = _readString(decoded, 'controlScheme');
    final controlSchemes = TouchControlScheme.values.where(
      (scheme) => scheme.name == controlSchemeName,
    );
    if (controlSchemes.isEmpty) {
      throw const FormatException('Invalid saved control scheme.');
    }
    final controlScheme = controlSchemes.first;

    return GameSaveData(
      highScore: _readNonNegativeInt(decoded, 'highScore'),
      sparks: _readNonNegativeInt(decoded, 'sparks'),
      hullLevel: _readNonNegativeInt(decoded, 'hullLevel'),
      dashLevel: _readNonNegativeInt(decoded, 'dashLevel'),
      magnetLevel: _readNonNegativeInt(decoded, 'magnetLevel'),
      rapidLevel: _readNonNegativeInt(decoded, 'rapidLevel'),
      controlScheme: controlScheme,
      autoFire: _readBool(decoded, 'autoFire'),
      autoAssist: _readBool(decoded, 'autoAssist'),
      hasSeenTutorial: decoded.containsKey('hasSeenTutorial')
          ? _readBool(decoded, 'hasSeenTutorial')
          : false,
      completedRuns: _readNonNegativeInt(decoded, 'completedRuns'),
      totalScore: _readNonNegativeInt(decoded, 'totalScore'),
      totalKills: _readNonNegativeInt(decoded, 'totalKills'),
      totalSparksEarned: _readNonNegativeInt(decoded, 'totalSparksEarned'),
      highestWave: _readNonNegativeInt(decoded, 'highestWave'),
      recentRuns: _readRunList(decoded, 'recentRuns'),
      topScores: _readRunList(decoded, 'topScores'),
      achievements: _readStringSet(decoded, 'achievements'),
    );
  }

  static int _readNonNegativeInt(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || value < 0) {
      throw FormatException('Invalid saved value for $key.');
    }
    return value;
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String) {
      throw FormatException('Invalid saved value for $key.');
    }
    return value;
  }

  static bool _readBool(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! bool) {
      throw FormatException('Invalid saved value for $key.');
    }
    return value;
  }

  static List<GameRunRecord> _readRunList(
    Map<String, dynamic> data,
    String key,
  ) {
    final value = data[key];
    if (value is! List) {
      throw FormatException('Invalid saved value for $key.');
    }
    return value.map(GameRunRecord.fromJson).toList();
  }

  static Set<String> _readStringSet(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('Invalid saved value for $key.');
    }
    return value.cast<String>().toSet();
  }
}

class GameSaveRepository {
  static const _key = 'game_save_data';

  Future<GameSaveData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_key);
    return value == null ? GameSaveData() : GameSaveData.decode(value);
  }

  Future<void> save(GameSaveData data) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_key, data.encode());
    if (!saved) throw StateError('Could not save game data.');
  }
}
