// مسیر آرت و مدل هر نوع بازی — فالبک بنر API در لایهٔ UI.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';

class GamesArt {
  GamesArt._();

  static const arenaHero = 'assets/games/arena/hero_bg.jpg';

  /// لابی «بازی‌های شانس» — پس‌زمینه و آرت کارت‌ها (وب‌پی فشرده).
  static const lobbyBg = 'assets/games/arena/lobby_bg.webp';
  static const lobbyCoin = 'assets/games/arena/lobby_coin.webp';
  static const lobbyCards = 'assets/games/arena/lobby_cards.webp';
  static const lobbySlot = 'assets/games/arena/lobby_slot.webp';
  static const lobbyChests = 'assets/games/arena/lobby_chests.webp';
  static const lobbyWheel = 'assets/games/arena/lobby_wheel.webp';
  static const lobbyDice = 'assets/games/arena/lobby_dice.webp';
  static const lobbyLock = 'assets/games/arena/lobby_lock.webp';
  static const winBurst = 'assets/games/shared/win_burst.jpg';
  static const loseSoft = 'assets/games/shared/lose_soft.jpg';
  static const reward = 'assets/games/shared/reward.jpg';

  static const slotChassis = 'assets/games/slot/chassis.jpg';
  static const slotChassis3d = 'assets/games/slot/chassis_3d.png';
  static const slotSky = 'assets/games/slot/sky_bg.webp';
  static const slotStageBg = slotSky;
  static const slotFaceStar = 'assets/games/slot/face_star.webp';
  static const slotFaceDiamond = 'assets/games/slot/face_diamond.webp';
  static const slotFaceChest = 'assets/games/slot/face_chest.webp';
  static const slotFaceCoin = 'assets/games/slot/face_coin.webp';
  static const slotFaceCrown = 'assets/games/slot/face_crown.webp';
  static const slotFaceSeven = 'assets/games/slot/face_seven.webp';
  static const slotFaceBell = 'assets/games/slot/face_bell.webp';
  static const slotFaceCherry = 'assets/games/slot/face_cherry.webp';
  static const slotFaceGrape = 'assets/games/slot/face_grape.webp';
  static const slotFaceBolt = 'assets/games/slot/face_bolt.webp';
  static const slotFaceGift = 'assets/games/slot/face_gift.webp';
  static const slotFaceHeart = 'assets/games/slot/face_heart.webp';

  static const List<String> slotFaces = [
    slotFaceStar,
    slotFaceDiamond,
    slotFaceChest,
    slotFaceCoin,
    slotFaceCrown,
    slotFaceSeven,
    slotFaceBell,
    slotFaceCherry,
    slotFaceGrape,
    slotFaceBolt,
    slotFaceGift,
    slotFaceHeart,
  ];
  static const slotSpinBtn = 'assets/games/slot/spin_btn.jpg';
  static const slotGem = 'assets/games/slot/symbol_gem.jpg';
  static const slotStar = 'assets/games/slot/symbol_star.jpg';
  static const slotCoin = 'assets/games/slot/symbol_coin.jpg';
  static const slotSeven = 'assets/games/slot/sym_seven.png';
  static const slotDiamond = 'assets/games/slot/sym_diamond.png';
  static const slotCrown = 'assets/games/slot/sym_crown.png';
  static const slotCoin3d = 'assets/games/slot/sym_coin.png';
  static const slotBell = 'assets/games/slot/sym_bell.png';
  static const slotGrape = 'assets/games/slot/sym_grape.png';
  static const slotCherry = 'assets/games/slot/sym_cherry.png';
  static const slotEnergy = 'assets/games/slot/sym_energy.png';
  static const slotChest = 'assets/games/slot/sym_chest.png';

  static const boxClosed = 'assets/games/box/vault_closed.jpg';
  static const boxOpen = 'assets/games/box/vault_open.jpg';
  static const boxGlow = 'assets/games/box/glow.jpg';
  static const vaultClosed = 'assets/games/box/vault_closed.jpg';
  static const vaultOpen = 'assets/games/box/vault_open.jpg';

  static const chestSky = 'assets/games/box/sky_stage.jpg';
  static const chestClosedVivid = 'assets/games/box/chest_closed.png';
  static const chestPrizeOpen = 'assets/games/box/chest_prize.png';
  static const chestEmptyVivid = 'assets/games/box/chest_empty.png';

  /// آرت صفحهٔ صندوق؛ همان اول ورود پیش‌بار می‌شود.
  static const List<String> chestPlayArt = [
    chestSky,
    chestClosedVivid,
    chestPrizeOpen,
    chestEmptyVivid,
  ];

  static const chestStageBg = 'assets/games/box/stage_bg.jpg';
  static const chestPedestal = 'assets/games/box/pedestal.jpg';
  static const chestHalfOpen = 'assets/games/box/half_open.jpg';
  static const chestFullyOpen = 'assets/games/box/fully_open.jpg';
  static const chestEmptyOpen = 'assets/games/box/empty_open.jpg';
  static const chestBannerHero = 'assets/games/box/banner_hero.jpg';
  static const chestFxBurst = 'assets/games/box/fx/burst.jpg';
  static const chestRewardsSheet = 'assets/games/box/rewards/sheet.jpg';

  static const chestSkinBlue = 'assets/games/box/skins/closed_blue.jpg';
  static const chestSkinGold = 'assets/games/box/skins/closed_gold.jpg';
  static const chestSkinPurple = 'assets/games/box/skins/closed_purple.jpg';
  static const chestSkinTeal = 'assets/games/box/skins/closed_teal.jpg';
  static const chestSkinRed = 'assets/games/box/skins/closed_red.jpg';
  static const chestSkinSteel = 'assets/games/box/skins/closed_steel.jpg';

  static const List<String> chestSkins = [
    chestSkinBlue,
    chestSkinGold,
    chestSkinPurple,
    chestSkinTeal,
    chestSkinRed,
    chestSkinSteel,
  ];

  /// اسکین بسته بر اساس ایندکس صندوق.
  static String chestClosedFor(int index) =>
      chestSkins[index.abs() % chestSkins.length];

  /// تصویر جایزه بر اساس نوع/عنوان پاسخ سرور.
  static String chestRewardArt(String rewardType, String title) {
    final t = '${rewardType}_$title'.toLowerCase();
    if (t.contains('coin') ||
        t.contains('سکه') ||
        t.contains('wallet') ||
        t.contains('credit') ||
        t.contains('اعتبار')) {
      return slotCoin;
    }
    if (t.contains('diamond') ||
        t.contains('gem') ||
        t.contains('الماس') ||
        t.contains('کریستال')) {
      return slotGem;
    }
    if (t.contains('star') ||
        t.contains('point') ||
        t.contains('ستاره') ||
        t.contains('امتیاز')) {
      return slotStar;
    }
    if (t.contains('nothing') || t.contains('خالی')) {
      return chestEmptyOpen;
    }
    return reward;
  }

  static const cardBack = 'assets/games/cards/back_3d.jpg';
  static const cardBackLegacy = 'assets/games/cards/back.jpg';
  static const cardStageBg = 'assets/games/cards/stage_bg.jpg';
  static const cardFaceA = 'assets/games/cards/face_a.jpg';
  static const cardFaceB = 'assets/games/cards/face_b.jpg';
  static const cardFaceC = 'assets/games/cards/face_c.jpg';
  static const cardFaceDiamond = 'assets/games/cards/face_diamond.jpg';
  static const cardFaceTrophy = 'assets/games/cards/face_trophy.jpg';
  static const cardFaceStar = 'assets/games/cards/face_star.jpg';
  static const cardFaceHeart = 'assets/games/cards/face_heart.jpg';
  static const cardGift = 'assets/games/cards/fx/gift.jpg';
  static const cardCrystal = 'assets/games/cards/fx/crystal.jpg';
  static const cardPedestal = 'assets/games/cards/fx/pedestal.jpg';
  static const cardLoseEmblem = 'assets/games/cards/fx/lose.jpg';
  static const cardWinBurst = 'assets/games/cards/fx/win_burst.jpg';

  static const die = 'assets/games/dice/die.jpg';
  static const boardCell = 'assets/games/dice/board_cell.jpg';
  static const diceDie3d = 'assets/games/dice/die_3d.jpg';
  static const dicePawn = 'assets/games/dice/pawn_blue.jpg';
  static const diceCenterGem = 'assets/games/dice/center_gem.jpg';
  static const diceThrone = 'assets/games/dice/throne_goal.jpg';
  static const diceChest = 'assets/games/dice/chest.jpg';
  static const diceStageBg = 'assets/games/dice/stage_bg.jpg';
  static const diceCoinStar = 'assets/games/dice/coin_star.jpg';
  static const diceReference = 'assets/games/dice/reference_stage.jpg';
  static const diceGift = 'assets/games/dice/gift.jpg';
  static const diceWinPanel = 'assets/games/dice/win_panel.jpg';
  static const diceLosePanel = 'assets/games/dice/lose_panel.jpg';

  /// صحنهٔ مسیر و تاس — پس‌زمینه و نماد خانه‌ها، وب‌پی کوچک.
  static const diceSkyStage = 'assets/games/dice/sky_stage.webp';
  static const diceTileCoin = 'assets/games/dice/tile_coin.webp';
  static const diceTileCoins = 'assets/games/dice/tile_coins.webp';
  static const diceTileChestBlue = 'assets/games/dice/tile_chest_blue.webp';
  static const diceTileChestGold = 'assets/games/dice/tile_chest_gold.webp';
  static const diceTileStar = 'assets/games/dice/tile_star.webp';
  static const diceTileGift = 'assets/games/dice/tile_gift.webp';
  static const diceTileFlag = 'assets/games/dice/tile_flag.webp';
  static const diceTilePawn = 'assets/games/dice/tile_pawn.webp';
  static const diceTileChance = 'assets/games/dice/tile_chance.webp';
  static const diceTileMove = 'assets/games/dice/tile_move.webp';
  static const diceTileMulti = 'assets/games/dice/tile_multi.webp';
  static const diceTileBook = 'assets/games/dice/tile_book.webp';
  static const diceTileCrown = 'assets/games/dice/tile_crown.webp';

  static const List<String> dicePreload = [
    diceSkyStage,
    diceTileCoin,
    diceTileCoins,
    diceTileChestBlue,
    diceTileChestGold,
    diceTileStar,
    diceTileGift,
    diceTileFlag,
    diceTilePawn,
    diceTileChance,
    diceTileMove,
    diceTileMulti,
    diceTileBook,
    diceTileCrown,
  ];

  /// نماد خانه از نوع خانه و جایزهٔ سرور. null یعنی خانهٔ عددی.
  static String? diceTileArt({
    required String cellType,
    required String rewardType,
    required String title,
    required String icon,
    required bool special,
  }) {
    final type = cellType.toUpperCase();
    final reward = rewardType.toUpperCase();
    final blob = '${title}_$reward'.toLowerCase();
    if (type == 'START' || title.trim() == 'شروع') {
      return diceTileFlag;
    }
    if (type == 'EXTRA_CHANCE' ||
        reward == 'FREE_SPIN' ||
        blob.contains('شانس')) {
      return diceTileChance;
    }
    if (type == 'EXTRA_MOVE' || blob.contains('حرکت')) return diceTileMove;
    if (type == 'MULTIPLIER' ||
        blob.contains('ضریب') ||
        blob.contains('چند')) {
      return diceTileMulti;
    }
    if (type == 'RANDOM_PRIZE') return diceTileChestBlue;
    if (reward == 'COURSE' ||
        reward == 'TEST' ||
        blob.contains('دوره') ||
        blob.contains('آزمون') ||
        blob.contains('کتاب')) {
      return diceTileBook;
    }
    if (reward == 'SUBSCRIPTION' ||
        blob.contains('اشتراک') ||
        blob.contains('تاج')) {
      return diceTileCrown;
    }
    if (type == 'PRIZE_SPECIAL' ||
        reward == 'PHYSICAL' ||
        reward == 'COMPOSITE' ||
        blob.contains('ویژه') ||
        blob.contains('صندوق') ||
        blob.contains('گنج')) {
      return diceTileChestGold;
    }
    if (type == 'INSTANT' ||
        reward == 'DISCOUNT' ||
        reward == 'ADDON' ||
        blob.contains('هدیه') ||
        blob.contains('تخفیف') ||
        blob.contains('gift')) {
      return diceTileGift;
    }
    if (reward == 'POINTS' ||
        blob.contains('ستاره') ||
        blob.contains('امتیاز')) {
      return diceTileStar;
    }
    if (reward == 'WALLET_CREDIT' ||
        blob.contains('سکه') ||
        blob.contains('اعتبار') ||
        blob.contains('coin') ||
        blob.contains('wallet')) {
      return special ? diceTileCoins : diceTileCoin;
    }
    if (type == 'PRIZE') return diceTileChestGold;
    return null;
  }
  static const wheelStage = 'assets/games/wheel/stage_bg.jpg';
  static const wheelFantasy = 'assets/games/wheel/stage_fantasy.jpg';
  static const wheelPedestal = 'assets/games/wheel/pedestal.jpg';
  static const wheelHub = 'assets/games/wheel/hub.jpg';
  static const wheelCoin = 'assets/games/wheel/sym_coin.jpg';
  static const wheelDiamond = 'assets/games/wheel/sym_diamond.jpg';
  static const wheelCrystal = 'assets/games/wheel/sym_crystal.jpg';
  static const wheelChest = 'assets/games/wheel/sym_chest.jpg';
  static const wheelCrown = 'assets/games/wheel/sym_crown.jpg';
  static const wheelStar = 'assets/games/wheel/sym_star.jpg';
  static const wheelBolt = 'assets/games/wheel/sym_bolt.jpg';
  static const wheelGift = 'assets/games/wheel/sym_gift.jpg';
  static const wheelNone = 'assets/games/wheel/sym_none.jpg';

  /// آرت صفحهٔ گردونه — پس‌زمینه، فقط حلقه، فلش، و نماد جایزه.
  static const wheelStageBlue = 'assets/games/wheel/stage_blue.jpg';
  static const wheelRim = 'assets/games/wheel/rim.png';
  static const wheelArrow = 'assets/games/wheel/arrow.webp';
  static const wheelPrizeCoin = 'assets/games/wheel/prize_coin.webp';
  static const wheelPrizeCoins = 'assets/games/wheel/prize_coins.webp';
  static const wheelPrizeChest = 'assets/games/wheel/prize_chest.webp';
  static const wheelPrizeDiamond = 'assets/games/wheel/prize_diamond.webp';
  static const wheelPrizeStar = 'assets/games/wheel/prize_star.webp';
  static const wheelPrizeGift = 'assets/games/wheel/prize_gift.webp';
  static const wheelPrizeNone = 'assets/games/wheel/prize_none.webp';
  static const wheelPrizeSpin = 'assets/games/wheel/prize_spin.webp';

  static const List<String> wheelPreload = [
    wheelStageBlue,
    wheelRim,
    wheelArrow,
    wheelPrizeCoin,
    wheelPrizeCoins,
    wheelPrizeChest,
    wheelPrizeDiamond,
    wheelPrizeStar,
    wheelPrizeGift,
    wheelPrizeNone,
    wheelPrizeSpin,
  ];

  static const modelSlot = 'assets/games/models/slot_machine.glb';
  static const modelChest = 'assets/games/models/treasure_chest.glb';
  static const modelCard = 'assets/games/models/playing_card.glb';
  static const modelDice = 'assets/games/models/dice.glb';
  static const modelWheel = 'assets/games/models/lucky_wheel.glb';

  static String arenaCard(String gameType) => switch (gameType) {
        GameTypes.slot => 'assets/games/arena/card_slot.jpg',
        GameTypes.mystery => 'assets/games/arena/card_box.jpg',
        GameTypes.nine => 'assets/games/arena/card_cards.jpg',
        GameTypes.dice => 'assets/games/arena/card_dice.jpg',
        GameTypes.wheel => 'assets/games/arena/card_wheel.jpg',
        _ => arenaHero,
      };

  static String modelFor(String gameType) => switch (gameType) {
        GameTypes.slot => modelSlot,
        GameTypes.mystery => modelChest,
        GameTypes.nine => modelCard,
        GameTypes.dice => modelDice,
        GameTypes.wheel => modelWheel,
        _ => modelSlot,
      };

  static String stageBgFor(String gameType) => switch (gameType) {
        GameTypes.wheel => wheelStageBlue,
        GameTypes.slot => slotStageBg,
        _ => arenaHero,
      };

  /// نماد جایزه روی گردونه. نوع جایزه از بک‌اند است؛ تصویر فقط نمایش است.
  static String wheelSymbol({
    required String icon,
    required String rewardType,
    required String title,
    required int index,
    int? rewardValue,
  }) {
    final type = rewardType.toUpperCase();
    final t = '${icon}_${type}_$title'.toLowerCase();
    if (type == 'NOTHING' ||
        t.contains('blank') ||
        t.contains('none') ||
        t.contains('close') ||
        t.contains('خالی') ||
        t.contains('پوچ')) {
      return wheelPrizeNone;
    }
    if (type == 'FREE_SPIN' ||
        t.contains('refresh') ||
        t.contains('spin') ||
        t.contains('دوباره')) {
      return wheelPrizeSpin;
    }
    if (type == 'DISCOUNT' ||
        t.contains('percent') ||
        t.contains('tag') ||
        t.contains('تخفیف') ||
        t.contains('الماس') ||
        t.contains('diamond')) {
      return wheelPrizeDiamond;
    }
    if (type == 'PHYSICAL' ||
        t.contains('chest') ||
        t.contains('صندوق') ||
        t.contains('فیزیکی')) {
      return wheelPrizeChest;
    }
    if (t.contains('gift') ||
        t.contains('هدیه') ||
        type == 'COURSE' ||
        type == 'TEST' ||
        type == 'ADDON' ||
        type == 'COMPOSITE') {
      return wheelPrizeGift;
    }
    if (type == 'POINTS' ||
        type == 'SUBSCRIPTION' ||
        t.contains('star') ||
        t.contains('ستاره') ||
        t.contains('crown') ||
        t.contains('تاج')) {
      return wheelPrizeStar;
    }
    if (type == 'WALLET_CREDIT' ||
        t.contains('wallet') ||
        t.contains('coin') ||
        t.contains('payments') ||
        t.contains('savings') ||
        t.contains('سکه') ||
        t.contains('اعتبار')) {
      return (rewardValue ?? 0) >= 40000 ? wheelPrizeCoins : wheelPrizeCoin;
    }
    const pool = [
      wheelPrizeCoin,
      wheelPrizeDiamond,
      wheelPrizeChest,
      wheelPrizeStar,
      wheelPrizeGift,
      wheelPrizeCoins,
      wheelPrizeSpin,
    ];
    return pool[index.abs() % pool.length];
  }

  static String cardFaceFor(int index) {
    final faces = [
      cardFaceDiamond,
      cardFaceStar,
      cardFaceHeart,
      cardFaceTrophy,
      cardFaceA,
      cardFaceB,
      cardFaceC,
    ];
    return faces[index.abs() % faces.length];
  }

  /// بافت روی کارت بر اساس نماد سرور (نه حدس نتیجه).
  static String cardFaceForSymbol(String symbolKey, String title, int index) {
    final t = '${symbolKey}_$title'.toLowerCase();
    if (t.contains('diamond') ||
        t.contains('gem') ||
        t.contains('الماس') ||
        t.contains('کریستال') ||
        t.contains('spark') ||
        t.contains('جرقه')) {
      return cardFaceDiamond;
    }
    if (t.contains('trophy') ||
        t.contains('prize') ||
        t.contains('جایزه') ||
        t.contains('طلا') ||
        t.contains('gold')) {
      return cardFaceTrophy;
    }
    if (t.contains('star') ||
        t.contains('sun') ||
        t.contains('ستاره') ||
        t.contains('خورشید') ||
        t.contains('fire') ||
        t.contains('آتش')) {
      return cardFaceStar;
    }
    if (t.contains('heart') ||
        t.contains('rose') ||
        t.contains('گل') ||
        t.contains('پرنده') ||
        t.contains('bird') ||
        t.contains('آب') ||
        t.contains('water')) {
      return cardFaceHeart;
    }
    return cardFaceFor(index);
  }

  static String slotSymbolFor(String key, String title) {
    final t = '${key}_$title'.toLowerCase();
    if (t.contains('seven') || t.contains('7') || t.contains('هفت')) {
      return slotFaceSeven;
    }
    if (t.contains('diamond') ||
        t.contains('gem') ||
        t.contains('الماس') ||
        t.contains('جواهر') ||
        t.contains('کریستال')) {
      return slotFaceDiamond;
    }
    if (t.contains('crown') ||
        t.contains('تاج') ||
        t.contains('trophy') ||
        t.contains('جام')) {
      return slotFaceCrown;
    }
    if (t.contains('heart') || t.contains('قلب')) return slotFaceHeart;
    if (t.contains('gift') || t.contains('هدیه') || t.contains('کادو')) {
      return slotFaceGift;
    }
    if (t.contains('coin') ||
        t.contains('سکه') ||
        t.contains('chip') ||
        t.contains('چیپ')) {
      return slotFaceCoin;
    }
    if (t.contains('bell') || t.contains('زنگ')) return slotFaceBell;
    if (t.contains('grape') || t.contains('انگور')) return slotFaceGrape;
    if (t.contains('cherry') || t.contains('گیلاس')) return slotFaceCherry;
    if (t.contains('bolt') ||
        t.contains('energy') ||
        t.contains('انرژی') ||
        t.contains('آذرخش') ||
        t.contains('rocket') ||
        t.contains('موشک')) {
      return slotFaceBolt;
    }
    if (t.contains('chest') ||
        t.contains('box') ||
        t.contains('صندوق') ||
        t.contains('گنج')) {
      return slotFaceChest;
    }
    if (t.contains('star') ||
        t.contains('ستاره') ||
        t.contains('moon') ||
        t.contains('ماه')) {
      return slotFaceStar;
    }
    return slotFaceDiamond;
  }

  static const chanceStage = 'assets/games/cards/chance_stage.jpg';
  static const chanceBack = 'assets/games/cards/chance_back.png';
  static const chanceFace = 'assets/games/cards/chance_face.png';
  static const faceRose = 'assets/games/cards/face_rose.png';
  static const faceSun = 'assets/games/cards/face_sun.png';
  static const faceMoon = 'assets/games/cards/face_moon.png';
  static const faceBird = 'assets/games/cards/face_bird.png';
  static const faceFire = 'assets/games/cards/face_fire.png';
  static const faceWater = 'assets/games/cards/face_water.png';
  static const faceEarth = 'assets/games/cards/face_earth.png';
  static const faceWind = 'assets/games/cards/face_wind.png';
  static const faceSpark = 'assets/games/cards/face_spark.png';
  static const faceLeaf = 'assets/games/cards/face_leaf.png';
  static const faceStar = 'assets/games/cards/face_star.png';
  static const faceGem = 'assets/games/cards/face_gem.png';
  static const faceCoin = 'assets/games/cards/face_coin.png';
  static const faceGift = 'assets/games/cards/face_gift.png';
  static const faceHeart = 'assets/games/cards/face_heart.png';
  static const faceDiscount = 'assets/games/cards/face_discount.png';
  static const faceNone = 'assets/games/cards/face_none.png';

  static const List<String> chanceLocalFaces = [
    faceRose,
    faceSun,
    faceMoon,
    faceBird,
    faceFire,
    faceWater,
    faceEarth,
    faceWind,
    faceSpark,
    faceLeaf,
    faceStar,
    faceGem,
    faceCoin,
    faceGift,
    faceHeart,
    faceDiscount,
    faceNone,
  ];

  /// روی کارت بر اساس نماد/جایزهٔ سرور. اگر اسلات تصویر داشته باشد، شبکه مقدم است.
  static String chanceFaceFor({
    String symbolKey = '',
    String icon = '',
    String title = '',
    String rewardType = '',
  }) {
    final iconKey = icon.trim().toLowerCase();
    if (iconKey == 'air') return faceWind;
    final t = '${symbolKey}_${icon}_${title}_$rewardType'.toLowerCase();
    const rules = <String, String>{
      'rose': faceRose,
      'florist': faceRose,
      'گل': faceRose,
      'sun': faceSun,
      'sunny': faceSun,
      'خورشید': faceSun,
      'moon': faceMoon,
      'night': faceMoon,
      'ماه': faceMoon,
      'bird': faceBird,
      'flutter': faceBird,
      'پرنده': faceBird,
      'fire': faceFire,
      'آتش': faceFire,
      'water': faceWater,
      'آب': faceWater,
      'earth': faceEarth,
      'terrain': faceEarth,
      'خاک': faceEarth,
      'wind': faceWind,
      'باد': faceWind,
      'spark': faceSpark,
      'awesome': faceSpark,
      'جرقه': faceSpark,
      'leaf': faceLeaf,
      'برگ': faceLeaf,
      'gem': faceGem,
      'diamond': faceGem,
      'الماس': faceGem,
      'کریستال': faceGem,
      'coin': faceCoin,
      'wallet': faceCoin,
      'سکه': faceCoin,
      'gift': faceGift,
      'هدیه': faceGift,
      'heart': faceHeart,
      'قلب': faceHeart,
      'discount': faceDiscount,
      'percent': faceDiscount,
      'تخفیف': faceDiscount,
      'star': faceStar,
      'ستاره': faceStar,
      'nothing': faceNone,
      'خالی': faceNone,
    };
    for (final entry in rules.entries) {
      if (t.contains(entry.key)) return entry.value;
    }
    return switch (rewardType) {
      'NOTHING' => faceNone,
      'DISCOUNT' => faceDiscount,
      'WALLET_CREDIT' => faceCoin,
      'PHYSICAL' => faceGift,
      _ => faceSpark,
    };
  }
}
