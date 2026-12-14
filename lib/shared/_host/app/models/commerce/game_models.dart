// مدل‌های پلتفرم بازی — نگاشت مستقیم پاسخ `api/v1/games` و جریان کمپین.

int? _i(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? double.tryParse(v.toString())?.round();
}

int _i0(dynamic v) => _i(v) ?? 0;

String _s(dynamic v) => v?.toString() ?? '';

bool _b(dynamic v) => v == true;

Map<String, dynamic> _m(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return const {};
}

List<Map<String, dynamic>> _lm(dynamic v) {
  if (v is! List) return const [];
  return [
    for (final e in v)
      if (e is Map<String, dynamic>)
        e
      else if (e is Map)
        Map<String, dynamic>.from(e),
  ];
}

List<int> _li(dynamic v) {
  if (v is! List) return const [];
  return [for (final e in v) if (_i(e) != null) _i(e)!];
}

DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

abstract final class GameTypes {
  static const wheel = 'LUCKY_WHEEL';
  static const slot = 'SLOT';
  static const mystery = 'MYSTERY_BOX';
  static const nine = 'NINE_CARDS';
  static const dice = 'DICE_BOARD';
}

class GamePrizeSlotModel {
  const GamePrizeSlotModel({
    this.id = 0,
    this.gameId = 0,
    this.rewardId,
    this.title = '',
    this.symbolKey = '',
    this.icon = '',
    this.color = '',
    this.image = '',
    this.rewardDisplay = '',
    this.rewardType = 'NOTHING',
    this.rewardValue,
    this.rewardReferenceId,
    this.weight = 1,
    this.maxWins,
    this.currentWins = 0,
    this.dailyMaxWins,
    this.slotIndex,
    this.cellType = '',
    this.isSpecial = false,
    this.isWinningCombo = false,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final int id;
  final int gameId;
  final int? rewardId;
  final String title;
  final String symbolKey;
  final String icon;
  final String color;
  final String image;
  final String rewardDisplay;
  final String rewardType;
  final int? rewardValue;
  final int? rewardReferenceId;
  final int weight;
  final int? maxWins;
  final int currentWins;
  final int? dailyMaxWins;
  final int? slotIndex;
  final String cellType;
  final bool isSpecial;
  final bool isWinningCombo;
  final int sortOrder;
  final bool isActive;

  factory GamePrizeSlotModel.fromJson(Map<String, dynamic> j) =>
      GamePrizeSlotModel(
        id: _i0(j['id']),
        gameId: _i0(j['game']),
        rewardId: _i(j['reward']),
        title: _s(j['title']),
        symbolKey: _s(j['symbol_key']),
        icon: _s(j['icon']),
        color: _s(j['color']),
        image: _s(j['image']),
        rewardDisplay: _s(j['reward_display']),
        rewardType: _s(j['reward_type']).isEmpty
            ? 'NOTHING'
            : _s(j['reward_type']),
        rewardValue: _i(j['reward_value']),
        rewardReferenceId: _i(j['reward_reference_id']),
        weight: _i(j['weight']) ?? 1,
        maxWins: _i(j['max_wins']),
        currentWins: _i0(j['current_wins']),
        dailyMaxWins: _i(j['daily_max_wins']),
        slotIndex: _i(j['slot_index']),
        cellType: _s(j['cell_type']),
        isSpecial: _b(j['is_special']),
        isWinningCombo: _b(j['is_winning_combo']),
        sortOrder: _i0(j['sort_order']),
        isActive: j.containsKey('is_active') ? _b(j['is_active']) : true,
      );
}

class GameSymbolModel {
  const GameSymbolModel({
    this.symbolKey = '',
    this.title = '',
    this.icon = '',
    this.color = '',
    this.image = '',
    this.slotId,
    this.index,
    this.boxIndex,
    this.isSpecial = false,
    this.rewardType = '',
  });

  final String symbolKey;
  final String title;
  final String icon;
  final String color;
  final String image;
  final int? slotId;
  final int? index;
  final int? boxIndex;
  final bool isSpecial;
  final String rewardType;

  factory GameSymbolModel.fromJson(Map<String, dynamic> j) => GameSymbolModel(
        symbolKey: _s(j['symbol_key']),
        title: _s(j['title']),
        icon: _s(j['icon']),
        color: _s(j['color']),
        image: _s(j['image']),
        slotId: _i(j['slot_id']),
        index: _i(j['index']),
        boxIndex: _i(j['box_index']),
        isSpecial: _b(j['is_special']),
        rewardType: _s(j['reward_type']),
      );
}

class GameOutcomeModel {
  const GameOutcomeModel({
    this.reels = const [],
    this.stopDelaysMs = const [],
    this.matched = false,
    this.boxIndex,
    this.boxCount,
    this.opened,
    this.others = const [],
    this.board = const [],
    this.picks = const [],
    this.revealed = const [],
    this.matchedSymbol,
    this.matchCount,
    this.winNeed,
    this.dice,
    this.fromIndex,
    this.toIndex,
    this.path = const [],
    this.cellCount,
    this.cellsPerSide,
    this.cellType = '',
    this.laps,
    this.points,
    this.multiplier,
    this.pendingRolls,
    this.extra = const {},
  });

  final List<GameSymbolModel> reels;
  final List<int> stopDelaysMs;
  final bool matched;
  final int? boxIndex;
  final int? boxCount;
  final GameSymbolModel? opened;
  final List<GameSymbolModel> others;
  final List<GameSymbolModel> board;
  final List<int> picks;
  final List<GameSymbolModel> revealed;
  final String? matchedSymbol;
  final int? matchCount;
  final int? winNeed;
  final int? dice;
  final int? fromIndex;
  final int? toIndex;
  final List<int> path;
  final int? cellCount;
  final int? cellsPerSide;
  final String cellType;
  final int? laps;
  final int? points;
  final int? multiplier;
  final int? pendingRolls;
  final Map<String, dynamic> extra;

  factory GameOutcomeModel.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) return const GameOutcomeModel();
    final opened = j['opened'];
    final matchedRaw = j['matched_symbol'];
    return GameOutcomeModel(
      reels: _lm(j['reels']).map(GameSymbolModel.fromJson).toList(),
      stopDelaysMs: _li(j['stop_delays_ms']),
      matched: _b(j['matched']),
      boxIndex: _i(j['box_index']),
      boxCount: _i(j['box_count']),
      opened: opened is Map
          ? GameSymbolModel.fromJson(Map<String, dynamic>.from(opened))
          : null,
      others: _lm(j['others']).map(GameSymbolModel.fromJson).toList(),
      board: _lm(j['board']).map(GameSymbolModel.fromJson).toList(),
      picks: _li(j['picks']),
      revealed: _lm(j['revealed']).map(GameSymbolModel.fromJson).toList(),
      matchedSymbol: matchedRaw == null ? null : _s(matchedRaw),
      matchCount: _i(j['match_count']),
      winNeed: _i(j['win_need']),
      dice: _i(j['dice']),
      fromIndex: _i(j['from']),
      toIndex: _i(j['to']),
      path: _li(j['path']),
      cellCount: _i(j['cell_count']),
      cellsPerSide: _i(j['cells_per_side']),
      cellType: _s(j['cell_type']),
      laps: _i(j['laps']),
      points: _i(j['points']),
      multiplier: _i(j['multiplier']),
      pendingRolls: _i(j['pending_rolls']),
      extra: _m(j['extra']),
    );
  }
}

class GameRemainingModel {
  const GameRemainingModel({
    this.remainingTotal,
    this.remainingToday,
    this.maxTotal,
    this.maxDaily,
    this.usedTotal = 0,
    this.baseQuota,
    this.chancesEarned = 0,
    this.chancesAvailable = 0,
  });

  final int? remainingTotal;
  final int? remainingToday;
  final int? maxTotal;
  final int? maxDaily;
  final int usedTotal;
  final int? baseQuota;
  final int chancesEarned;
  final int chancesAvailable;

  bool get canPlay {
    final totalOk = remainingTotal == null || remainingTotal! > 0;
    final dayOk = remainingToday == null || remainingToday! > 0;
    return totalOk && dayOk;
  }

  factory GameRemainingModel.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) return const GameRemainingModel();
    return GameRemainingModel(
      remainingTotal:
          j['remaining_total'] == null ? null : _i0(j['remaining_total']),
      remainingToday:
          j['remaining_today'] == null ? null : _i0(j['remaining_today']),
      maxTotal: _i(j['max_total']),
      maxDaily: _i(j['max_daily']),
      usedTotal: _i0(j['used_total']),
      baseQuota: _i(j['base_quota']),
      chancesEarned: _i0(j['chances_earned']),
      chancesAvailable: _i0(j['chances_available']),
    );
  }
}

class BoardCellModel {
  const BoardCellModel({
    this.index,
    this.title = '',
    this.icon = '',
    this.color = '',
    this.cellType = '',
    this.isSpecial = false,
    this.rewardType = '',
    this.image = '',
  });

  final int? index;
  final String title;
  final String icon;
  final String color;
  final String cellType;
  final bool isSpecial;
  final String rewardType;
  final String image;

  factory BoardCellModel.fromJson(Map<String, dynamic> j) => BoardCellModel(
        index: _i(j['index'] ?? j['slot_index']),
        title: _s(j['title']),
        icon: _s(j['icon']),
        color: _s(j['color']),
        cellType: _s(j['cell_type']),
        isSpecial: _b(j['is_special']),
        rewardType: _s(j['reward_type']),
        image: _s(j['image']),
      );
}

class BoardStateModel {
  const BoardStateModel({
    this.position = 0,
    this.laps = 0,
    this.points = 0,
    this.multiplier = 1,
    this.pendingRolls = 0,
    this.cellCount = 0,
    this.cellsPerSide = 0,
    this.cells = const [],
  });

  final int position;
  final int laps;
  final int points;
  final int multiplier;
  final int pendingRolls;
  final int cellCount;
  final int cellsPerSide;
  final List<BoardCellModel> cells;

  BoardCellModel? cellAt(int index) {
    for (final c in cells) {
      if (c.index == index) return c;
    }
    return null;
  }

  factory BoardStateModel.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) return const BoardStateModel();
    return BoardStateModel(
      position: _i0(j['position']),
      laps: _i0(j['laps']),
      points: _i0(j['points']),
      multiplier: _i(j['multiplier']) ?? 1,
      pendingRolls: _i0(j['pending_rolls']),
      cellCount: _i0(j['cell_count']),
      cellsPerSide: _i0(j['cells_per_side']),
      cells: _lm(j['cells']).map(BoardCellModel.fromJson).toList(),
    );
  }
}

class GameModel {
  const GameModel({
    required this.id,
    this.campaignId,
    this.gameType = '',
    this.gameTypeLabel = '',
    this.code = '',
    this.title = '',
    this.description = '',
    this.startsAt,
    this.endsAt,
    this.maxPlaysPerCustomer = 0,
    this.maxPlaysPerDay = 0,
    this.rules = const {},
    this.displayConfig = const {},
    this.themeConfig = const {},
    this.bannerImage = '',
    this.slots = const [],
    this.isFeatured = false,
    this.showcaseOrder = 0,
    this.showInList = true,
    this.isActive = true,
    this.remaining,
    this.board,
  });

  final int id;
  final int? campaignId;
  final String gameType;
  final String gameTypeLabel;
  final String code;
  final String title;
  final String description;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int maxPlaysPerCustomer;
  final int maxPlaysPerDay;
  final Map<String, dynamic> rules;
  final Map<String, dynamic> displayConfig;
  final Map<String, dynamic> themeConfig;
  final String bannerImage;
  final List<GamePrizeSlotModel> slots;
  final bool isFeatured;
  final int showcaseOrder;
  final bool showInList;
  final bool isActive;
  final GameRemainingModel? remaining;
  final BoardStateModel? board;

  factory GameModel.fromJson(Map<String, dynamic> j) {
    final rules = j['rules_config'] ?? j['public_rules'];
    final remaining = j['remaining'];
    final board = j['board'];
    return GameModel(
      id: _i0(j['id']),
      campaignId: _i(j['campaign']),
      gameType: _s(j['game_type']),
      gameTypeLabel: _s(j['game_type_label']),
      code: _s(j['code']),
      title: _s(j['title']),
      description: _s(j['description']),
      startsAt: _dt(j['starts_at']),
      endsAt: _dt(j['ends_at']),
      maxPlaysPerCustomer: _i0(j['max_plays_per_customer']),
      maxPlaysPerDay: _i0(j['max_plays_per_day']),
      rules: _m(rules),
      displayConfig: _m(j['display_config']),
      themeConfig: _m(j['theme_config']),
      bannerImage: _s(j['banner_image']),
      slots: _lm(j['prize_slots']).map(GamePrizeSlotModel.fromJson).toList(),
      isFeatured: _b(j['is_featured']),
      showcaseOrder: _i0(j['showcase_order']),
      showInList: j.containsKey('show_in_list') ? _b(j['show_in_list']) : true,
      isActive: j.containsKey('is_active') ? _b(j['is_active']) : true,
      remaining: remaining is Map
          ? GameRemainingModel.fromJson(Map<String, dynamic>.from(remaining))
          : null,
      board: board is Map
          ? BoardStateModel.fromJson(Map<String, dynamic>.from(board))
          : null,
    );
  }
}

class GamePlayResultModel {
  const GamePlayResultModel({
    this.playId = 0,
    this.gameId = 0,
    this.gameType = '',
    this.status = '',
    this.isWin = false,
    this.outcome = const GameOutcomeModel(),
    this.rewardType = 'NOTHING',
    this.rewardDisplay = '',
    this.deliveryStatus = '',
    this.remaining = const GameRemainingModel(),
  });

  final int playId;
  final int gameId;
  final String gameType;
  final String status;
  final bool isWin;
  final GameOutcomeModel outcome;
  final String rewardType;
  final String rewardDisplay;
  final String deliveryStatus;
  final GameRemainingModel remaining;

  factory GamePlayResultModel.fromJson(Map<String, dynamic> j) =>
      GamePlayResultModel(
        playId: _i0(j['play_id'] ?? j['id']),
        gameId: _i0(j['game_id']),
        gameType: _s(j['game_type']),
        status: _s(j['status']),
        isWin: _b(j['is_win']),
        outcome: GameOutcomeModel.fromJson(
          j['outcome'] is Map ? _m(j['outcome']) : null,
        ),
        rewardType: _s(j['reward_type']).isEmpty
            ? 'NOTHING'
            : _s(j['reward_type']),
        rewardDisplay: _s(j['reward_display']),
        deliveryStatus: _s(j['delivery_status']),
        remaining: GameRemainingModel.fromJson(
          j['remaining'] is Map ? _m(j['remaining']) : null,
        ),
      );
}

class GamePlayLogModel {
  const GamePlayLogModel({
    this.id = 0,
    this.gameId = 0,
    this.gameType = '',
    this.title = '',
    this.status = '',
    this.isWin = false,
    this.rewardType = '',
    this.playedAt,
    this.customerName = '',
  });

  final int id;
  final int gameId;
  final String gameType;
  final String title;
  final String status;
  final bool isWin;
  final String rewardType;
  final DateTime? playedAt;
  final String customerName;

  factory GamePlayLogModel.fromJson(Map<String, dynamic> j) =>
      GamePlayLogModel(
        id: _i0(j['play_id'] ?? j['id']),
        gameId: _i0(j['game_id']),
        gameType: _s(j['game_type']),
        title: _s(j['title']),
        status: _s(j['status']),
        isWin: _b(j['is_win']),
        rewardType: _s(j['reward_type']),
        playedAt: _dt(j['played_at']),
        customerName: _s(j['customer_name']),
      );
}

class LeaderboardEntryModel {
  const LeaderboardEntryModel({
    this.rank = 0,
    this.customerId = 0,
    this.name = '',
    this.score = 0,
    this.wins = 0,
    this.streak = 0,
  });

  final int rank;
  final int customerId;
  final String name;
  final int score;
  final int wins;
  final int streak;

  factory LeaderboardEntryModel.fromJson(Map<String, dynamic> j) =>
      LeaderboardEntryModel(
        rank: _i0(j['rank']),
        customerId: _i0(j['customer_id']),
        name: _s(j['name']),
        score: _i0(j['score']),
        wins: _i0(j['wins']),
        streak: _i0(j['streak']),
      );
}

class FlowStateModel {
  const FlowStateModel({
    this.enabled = false,
    this.flowId,
    this.version = 0,
    this.currentNode = const {},
    this.completedNodes = const [],
    this.finished = false,
    this.context = const {},
    this.availableActions = const [],
    this.nodes = const [],
    this.edges = const [],
  });

  final bool enabled;
  final int? flowId;
  final int version;
  final Map<String, dynamic> currentNode;
  final List<String> completedNodes;
  final bool finished;
  final Map<String, dynamic> context;
  final List<Map<String, dynamic>> availableActions;
  final List<Map<String, dynamic>> nodes;
  final List<Map<String, dynamic>> edges;

  factory FlowStateModel.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) return const FlowStateModel();
    final graph = _m(j['graph']);
    return FlowStateModel(
      enabled: _b(j['enabled']),
      flowId: _i(j['flow_id']),
      version: _i0(j['version']),
      currentNode: _m(j['current_node']),
      completedNodes: [
        for (final e in (j['completed_nodes'] as List? ?? [])) _s(e),
      ],
      finished: _b(j['finished']),
      context: _m(j['context']),
      availableActions: _lm(j['available_actions']),
      nodes: _lm(graph['nodes']),
      edges: _lm(graph['edges']),
    );
  }
}

class CampaignFlowModel {
  const CampaignFlowModel({
    this.id = 0,
    this.campaignId = 0,
    this.version = 1,
    this.isPublished = false,
    this.nodes = const [],
    this.edges = const [],
  });

  final int id;
  final int campaignId;
  final int version;
  final bool isPublished;
  final List<Map<String, dynamic>> nodes;
  final List<Map<String, dynamic>> edges;

  factory CampaignFlowModel.fromJson(Map<String, dynamic> j) {
    final graph = _m(j['graph']);
    return CampaignFlowModel(
      id: _i0(j['id']),
      campaignId: _i0(j['campaign']),
      version: _i(j['version']) ?? 1,
      isPublished: _b(j['is_published']),
      nodes: _lm(graph['nodes']),
      edges: _lm(graph['edges']),
    );
  }
}

class RewardDefinitionModel {
  const RewardDefinitionModel({
    required this.id,
    this.code = '',
    this.title = '',
    this.description = '',
    this.rewardType = 'NOTHING',
    this.rewardValue,
    this.rewardReferenceId,
    this.payload = const {},
    this.stockLimit,
    this.stockUsed = 0,
    this.perCustomerLimit,
    this.expiresAt,
    this.icon = '',
    this.color = '',
    this.image = '',
    this.isActive = true,
  });

  final int id;
  final String code;
  final String title;
  final String description;
  final String rewardType;
  final int? rewardValue;
  final int? rewardReferenceId;
  final Map<String, dynamic> payload;
  final int? stockLimit;
  final int stockUsed;
  final int? perCustomerLimit;
  final DateTime? expiresAt;
  final String icon;
  final String color;
  final String image;
  final bool isActive;

  factory RewardDefinitionModel.fromJson(Map<String, dynamic> j) =>
      RewardDefinitionModel(
        id: _i0(j['id']),
        code: _s(j['code']),
        title: _s(j['title']),
        description: _s(j['description']),
        rewardType: _s(j['reward_type']),
        rewardValue: _i(j['reward_value']),
        rewardReferenceId: _i(j['reward_reference_id']),
        payload: _m(j['payload']),
        stockLimit: _i(j['stock_limit']),
        stockUsed: _i0(j['stock_used']),
        perCustomerLimit: _i(j['per_customer_limit']),
        expiresAt: _dt(j['expires_at']),
        icon: _s(j['icon']),
        color: _s(j['color']),
        image: _s(j['image']),
        isActive: j.containsKey('is_active') ? _b(j['is_active']) : true,
      );
}

class DailyClaimModel {
  const DailyClaimModel({
    this.alreadyClaimed = false,
    this.streakDay = 0,
    this.reward = const {},
  });

  final bool alreadyClaimed;
  final int streakDay;
  final Map<String, dynamic> reward;

  factory DailyClaimModel.fromJson(Map<String, dynamic> j) => DailyClaimModel(
        alreadyClaimed: _b(j['already_claimed']),
        streakDay: _i0(j['streak_day']),
        reward: _m(j['reward']),
      );
}

/// پاسخ `GET /api/v1/gamification/admin/overview/` — فقط آمار واقعی.
class GamificationOverviewModel {
  const GamificationOverviewModel({
    this.campaigns = const {},
    this.budget = const {},
    this.games = const {},
    this.wheels = const {},
    this.rewards = const {},
    this.engagement = const {},
    this.daily = const [],
    this.rewardDistribution = const [],
    this.endingSoon = const [],
    this.notes = const {},
  });

  final Map<String, dynamic> campaigns;
  final Map<String, dynamic> budget;
  final Map<String, dynamic> games;
  final Map<String, dynamic> wheels;
  final Map<String, dynamic> rewards;
  final Map<String, dynamic> engagement;
  final List<Map<String, dynamic>> daily;
  final List<Map<String, dynamic>> rewardDistribution;
  final List<Map<String, dynamic>> endingSoon;
  final Map<String, dynamic> notes;

  int n(Map<String, dynamic> m, String key) => _i0(m[key]);

  factory GamificationOverviewModel.fromJson(Map<String, dynamic> j) =>
      GamificationOverviewModel(
        campaigns: _m(j['campaigns']),
        budget: _m(j['budget']),
        games: _m(j['games']),
        wheels: _m(j['wheels']),
        rewards: _m(j['rewards']),
        engagement: _m(j['engagement']),
        daily: _lm(j['daily']),
        rewardDistribution: _lm(j['reward_distribution']),
        endingSoon: _lm(j['ending_soon']),
        notes: _m(j['notes']),
      );
}
