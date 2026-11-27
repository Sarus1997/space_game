import 'package:flutter/material.dart';

import 'game/game_types.dart';

enum AppLanguage {
  english('en', 'EN', 'English'),
  thai('th', 'TH', 'ไทย');

  const AppLanguage(this.code, this.shortLabel, this.nativeLabel);

  final String code;
  final String shortLabel;
  final String nativeLabel;

  Locale get locale => Locale(code);
}

class LanguageController extends ChangeNotifier {
  LanguageController({AppLanguage language = AppLanguage.english})
    : _language = language {
    AppStrings.currentLanguage = language;
  }

  AppLanguage _language;
  AppLanguage get language => _language;

  void setLanguage(AppLanguage language) {
    if (_language == language) return;
    _language = language;
    AppStrings.currentLanguage = language;
    notifyListeners();
  }
}

class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static LanguageController of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LanguageScope>()!
        .notifier!;
  }
}

extension AppLocalizationsExtension on BuildContext {
  AppStrings get l10n => AppStrings(LanguageScope.of(this).language);
}

class AppStrings {
  AppStrings(this.language);

  final AppLanguage language;
  static AppLanguage currentLanguage = AppLanguage.english;
  static AppStrings get current => AppStrings(currentLanguage);

  bool get isThai => language == AppLanguage.thai;

  String get score => isThai ? 'คะแนน' : 'SCORE';
  String get sparks => isThai ? 'ประกาย' : 'SPARKS';
  String get wave => isThai ? 'เวฟ' : 'WAVE';
  String get combo => 'COMBO';
  String get hull => isThai ? 'เกราะ' : 'HULL';
  String get shield => isThai ? 'โล่' : 'SHD';
  String get novaReady => isThai ? 'โนวาพร้อม' : 'NOVA READY';
  String novaPercent(int value) => isThai ? 'โนวา $value%' : 'NOVA $value%';
  String rapidSeconds(String value) =>
      isThai ? 'ยิงเร็ว ${value}วินาที' : 'RAPID ${value}s';
  String get resume => isThai ? 'เล่นต่อ' : 'RESUME';
  String get pause => isThai ? 'หยุดชั่วคราว' : 'PAUSE';
  String get boss => isThai ? 'ยานบอส' : 'DREADNOUGHT BOSS';
  String get dash => 'DASH';
  String get nova => 'NOVA';
  String get blast => isThai ? 'ระเบิด!' : 'BLAST!';
  String get appTitle => 'SPARK // INTERCEPTOR';
  String get idleHint => isThai
      ? 'เลือกรูปแบบการควบคุมมือถือในเมนูตั้งค่า • อัปเกรดยานในโรงเก็บ'
      : 'Choose a mobile control scheme in Settings • Upgrade the ship in Hangar';
  String get runMission => isThai ? 'ภารกิจรอบนี้' : 'RUN MISSION';
  String missionCompleted(int reward) => isThai
      ? 'ภารกิจสำเร็จ! +$reward ประกาย'
      : 'MISSION COMPLETE! +$reward SPARKS';
  String missionSparkReward(int reward) =>
      isThai ? '+$reward ประกาย' : '+$reward SPARKS';
  String missionName(RunMissionType type) => switch (type) {
    RunMissionType.defeatEnemies => isThai ? 'กำจัดศัตรู' : 'Defeat enemies',
    RunMissionType.reachWave => isThai ? 'ไปให้ถึงเวฟ' : 'Reach wave',
    RunMissionType.survive =>
      isThai ? 'เอาตัวรอด (วินาที)' : 'Survive (seconds)',
  };
  String missionProgress(RunMissionType type, int progress, int target) =>
      '${missionName(type)}: $progress / $target';
  String get choosePerk => isThai ? 'เลือก Perk' : 'CHOOSE A PERK';
  String get perkPrompt => isThai
      ? 'ผ่านเวฟสำคัญแล้ว เลือกความสามารถสำหรับรอบนี้'
      : 'Milestone reached. Choose a perk for this run.';
  String get activePerks => isThai ? 'Perk ที่ได้รับ' : 'RUN PERKS';
  String perkName(RunPerkType type) => switch (type) {
    RunPerkType.reinforcedHull => isThai ? 'เกราะเสริม' : 'Reinforced Hull',
    RunPerkType.rapidTrigger => isThai ? 'ไกปืนไว' : 'Rapid Trigger',
    RunPerkType.thrusterDrive => isThai ? 'เครื่องขับดัน' : 'Thruster Drive',
    RunPerkType.novaCircuit => isThai ? 'วงจรโนวา' : 'Nova Circuit',
  };
  String perkDescription(RunPerkType type) => switch (type) {
    RunPerkType.reinforcedHull =>
      isThai
          ? 'เพิ่มพลังชีวิตสูงสุดและฟื้นฟู 1 หน่วย'
          : '+1 max hull and restore 1 HP',
    RunPerkType.rapidTrigger =>
      isThai ? 'ลดเวลาหน่วงการยิง 15%' : 'Reduce fire cooldown by 15%',
    RunPerkType.thrusterDrive =>
      isThai ? 'เพิ่มแรงเร่งเคลื่อนที่ 20%' : 'Move 20% faster',
    RunPerkType.novaCircuit =>
      isThai
          ? 'สะสมพลังโนวาจากการกำจัดเพิ่ม 25%'
          : 'Gain 25% more Nova charge from kills',
  };
  String get tutorialTitle => isThai ? 'วิธีควบคุมยาน' : 'HOW TO PILOT';
  String get tutorialMovement => isThai
      ? 'เคลื่อนที่: W A S D หรือปุ่มลูกศร'
      : 'Move: W A S D or the arrow keys';
  String get tutorialAim => isThai
      ? 'เล็ง: เมาส์ • คลิกค้างเพื่อยิง'
      : 'Aim with the mouse • Hold click to fire';
  String get tutorialDash => isThai ? 'Shift: พุ่งหลบ' : 'Shift: dash to dodge';
  String get tutorialNova => isThai
      ? 'Space: ใช้ Nova เมื่อชาร์จเต็ม'
      : 'Space: unleash Nova when fully charged';
  String get tutorialTouch => isThai
      ? 'มือถือ: ปรับรูปแบบควบคุมได้ในการตั้งค่า'
      : 'Mobile: choose a control scheme in Settings';
  String get tutorialStart =>
      isThai ? 'เข้าใจแล้ว เริ่มเล่น' : 'GOT IT — START';
  String get record => isThai ? 'สถิติ' : 'RECORD';
  String get localRecords => isThai ? 'สถิติของฉัน' : 'MY RECORDS';
  String get topScores => isThai ? 'คะแนนสูงสุด' : 'TOP SCORES';
  String get recentRuns => isThai ? 'รอบล่าสุด' : 'RECENT RUNS';
  String get statistics => isThai ? 'สถิติการเล่น' : 'STATISTICS';
  String get achievements => isThai ? 'ความสำเร็จ' : 'ACHIEVEMENTS';
  String get noRuns => isThai ? 'ยังไม่มีรอบที่จบ' : 'No completed runs yet';
  String get gamesPlayed => isThai ? 'เล่นจบแล้ว' : 'Completed runs';
  String get enemiesDefeated => isThai ? 'ศัตรูที่กำจัด' : 'Enemies defeated';
  String get highestWave => isThai ? 'เวฟสูงสุด' : 'Highest wave';
  String get totalScore => isThai ? 'คะแนนสะสม' : 'Total score';
  String get sparksEarned => isThai ? 'ประกายที่เก็บได้' : 'Sparks earned';
  String get locked => isThai ? 'ยังไม่สำเร็จ' : 'Locked';
  String get savedDataLoadError => isThai
      ? 'โหลดข้อมูลที่บันทึกไว้ไม่สำเร็จ'
      : 'Unable to load saved game data';
  String get retry => isThai ? 'ลองอีกครั้ง' : 'Retry';
  String achievementName(String id) => switch (id) {
    'first_run' => isThai ? 'ภารกิจแรก' : 'First Mission',
    'wave_5' => isThai ? 'นักรบเวฟ 5' : 'Wave 5 Survivor',
    'wave_10' => isThai ? 'นักรบเวฟ 10' : 'Wave 10 Survivor',
    'score_5000' => isThai ? 'คะแนน 5,000' : 'Score 5,000',
    'kills_100' => isThai ? 'กำจัดศัตรู 100 ตัว' : '100 Enemies Defeated',
    _ => id,
  };
  String achievementDescription(String id) => switch (id) {
    'first_run' => isThai ? 'จบรอบการเล่นครั้งแรก' : 'Complete your first run',
    'wave_5' => isThai ? 'ไปให้ถึงเวฟ 5' : 'Reach wave 5',
    'wave_10' => isThai ? 'ไปให้ถึงเวฟ 10' : 'Reach wave 10',
    'score_5000' => isThai ? 'ทำคะแนนให้ได้ 5,000' : 'Score 5,000 in one run',
    'kills_100' =>
      isThai ? 'กำจัดศัตรูสะสม 100 ตัว' : 'Defeat 100 enemies total',
    _ => '',
  };
  String get launchMission => isThai ? 'เริ่มภารกิจ' : 'LAUNCH MISSION';
  String get hangarUpgrades => isThai ? 'อัปเกรดโรงเก็บ' : 'HANGAR UPGRADES';
  String get systemPaused => isThai ? 'ระบบหยุดชั่วคราว' : 'SYSTEM PAUSED';
  String get settings => isThai ? 'ตั้งค่า' : 'SETTINGS';
  String get mainMenu => isThai ? 'เมนูหลัก' : 'MAIN MENU';
  String get hullBreached => isThai ? 'ยานพัง!' : 'HULL BREACHED';
  String get sector => isThai ? 'เซกเตอร์' : 'Sector';
  String gameOverSummary(int _wave, int score, int sparks) => isThai
      ? 'คะแนนรวม: $score | ⚡$sparks ประกาย'
      : 'Total: $score | ⚡$sparks Sparks';
  String get playAgain => isThai ? 'เล่นอีกครั้ง' : 'PLAY AGAIN';
  String get hangar => isThai ? 'โรงเก็บ' : 'HANGAR';
  String get controlSettings =>
      isThai ? 'ตั้งค่าการควบคุม' : 'CONTROL SETTINGS';
  String get mobileScheme =>
      isThai ? 'รูปแบบการบังคับบนมือถือ' : 'Mobile control scheme';
  String get floatingJoystick => 'Floating Joystick';
  String get floatingJoystickDesc => isThai
      ? 'จอยสติ๊กลอยตามนิ้วฝั่งซ้าย • เล็งยิงฝั่งขวา'
      : 'Floating left joystick • Aim and fire on the right';
  String get virtualDpad => 'Virtual D-Pad & Buttons';
  String get virtualDpadDesc => isThai
      ? 'แสดงปุ่มกากบาทฝั่งซ้าย • ปุ่มยิงฝั่งขวา'
      : 'D-pad on the left • Action buttons on the right';
  String get directDrag => isThai ? 'ลากยานตรง' : 'Direct Drag';
  String get directDragDesc => isThai
      ? 'ลากยานตามนิ้ว • ยิงอัตโนมัติ'
      : 'Drag the ship • Fire automatically';
  String get engage =>
      isThai ? 'เซกเตอร์ 01: เนบิวลา // ปะทะ' : 'SECTOR 01: NEBULA // ENGAGE';
  String get novaHit => isThai ? 'โจมตีโนวา!' : 'NOVA HIT!';
  String get shieldBroken => isThai ? 'โล่แตก!' : 'SHIELD BROKEN!';
  String get rapidFire => isThai ? 'ยิงเร็ว!' : 'RAPID FIRE!';
  String get shieldOnline => isThai ? 'โล่ออนไลน์' : 'SHIELD ONLINE';
  String warningBoss(int wave) => isThai
      ? 'เตือน // ยานบอส (เวฟ ${wave.toString().padLeft(2, '0')})'
      : 'WARNING // DREADNOUGHT BOSS (WAVE ${wave.toString().padLeft(2, '0')})';
  String bossDefeated(int wave) => isThai
      ? 'กำจัดบอสสำเร็จ // เข้าสู่เวฟ ${wave.toString().padLeft(2, '0')}'
      : 'BOSS DEFEATED // ADVANCING TO WAVE ${wave.toString().padLeft(2, '0')}';
  String get autoFire => isThai ? 'ยิงอัตโนมัติ' : 'Auto-Fire';
  String get autoFireDesc =>
      isThai ? 'ยิงเมื่อมีศัตรูในจอ' : 'Fire when enemies appear on screen';
  String get autoAssist => isThai ? 'ช่วยเล็งเป้าอัตโนมัติ' : 'Auto-Assist Aim';
  String get autoAssistDesc => isThai
      ? 'หันยานไปหาเป้าหมายที่ใกล้ที่สุด'
      : 'Aim toward the nearest target';
  String get languageLabel => isThai ? 'ภาษา' : 'LANGUAGE';
  String get close => isThai ? 'ปิด' : 'CLOSE';
  String get hullArmor =>
      isThai ? 'เกราะยาน (เลือดสูงสุด)' : 'HULL ARMOR (MAX HP)';
  String get thrusterCharger =>
      isThai ? 'ระบบเร่งดัน (คูลดาวน์พุ่ง)' : 'THRUSTER CHARGER (DASH CD)';
  String get tractorMagnet =>
      isThai ? 'แม่เหล็กดูด (รัศมีไอเทม)' : 'TRACTOR MAGNET (ITEM VACUUM)';
  String get rapidMatrix =>
      isThai ? 'ระบบยิงรวดเร็ว' : 'RAPID MATRIX (RAPID TIME)';
  String hullArmorDesc(int current) => isThai
      ? 'เพิ่มเลือดสูงสุด +1 (ปัจจุบัน: $current)'
      : 'Increase max HP by 1 (Current: $current)';
  String thrusterDesc(String current) => isThai
      ? 'ลดคูลดาวน์การพุ่งหลบ (ปัจจุบัน: ${current}วินาที)'
      : 'Reduce dash cooldown (Current: ${current}s)';
  String magnetDesc(int current) => isThai
      ? 'ขยายรัศมีดูดประกายและไอเทม (ปัจจุบัน: ${current}px)'
      : 'Expand item vacuum radius (Current: ${current}px)';
  String rapidDesc(String current) => isThai
      ? 'เพิ่มระยะเวลาบัฟยิงรวดเร็ว (ปัจจุบัน: +${current}วินาที)'
      : 'Increase rapid-fire duration (Current: +${current}s)';
}
