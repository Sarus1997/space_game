import 'package:flutter/material.dart';

import 'game_engine.dart';
import 'game_types.dart';

class GameHUD extends StatelessWidget {
  final GameStatus status;
  final GameStats stats;
  final GameEngine engine;
  final GameInput input;
  final VoidCallback onStart;
  final VoidCallback onExit;
  final VoidCallback onTogglePause;
  final VoidCallback onTriggerDash;
  final VoidCallback onTriggerNova;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenHangar;

  const GameHUD({
    super.key,
    required this.status,
    required this.stats,
    required this.engine,
    required this.input,
    required this.onStart,
    required this.onExit,
    required this.onTogglePause,
    required this.onTriggerDash,
    required this.onTriggerNova,
    required this.onOpenSettings,
    required this.onOpenHangar,
  });

  @override
  Widget build(BuildContext context) {
    final hpPct = (stats.hp / stats.maxHp).clamp(0.0, 1.0);
    final novaPct = (stats.nova / 100.0).clamp(0.0, 1.0);
    final novaReady = stats.nova >= 100;
    final dashReady = stats.dashCooldown <= 0;
    final hasBoss = stats.bossMaxHp > 0;

    return SafeArea(
      child: Stack(
        children: [
          // Top HUD Bar
          Positioned(
            top: 8,
            left: 10,
            right: 10,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              spacing: 8,
              children: [
                _HudPanel(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatCol(
                        label: 'SCORE',
                        value: '${stats.score}',
                        color: const Color(0xFF60A5FA),
                      ),
                      const SizedBox(width: 12),
                      _StatCol(
                        label: 'SPARKS',
                        value: '⚡${stats.sparks}',
                        color: const Color(0xFFFBBF24),
                      ),
                      const SizedBox(width: 12),
                      _StatCol(
                        label: 'WAVE',
                        value: '${stats.wave}',
                        color: const Color(0xFFF472B6),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatCol(
                            label: 'COMBO',
                            value: 'x${stats.combo}',
                            color: const Color(0xFFFBBF24),
                          ),
                          const SizedBox(height: 2),
                          SizedBox(
                            width: 36,
                            height: 3,
                            child: LinearProgressIndicator(
                              value: stats.comboPct / 100,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation(
                                Color(0xFFFBBF24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _HudPanel(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _BarStat(
                        label:
                            'HULL ${stats.hp}/${stats.maxHp}${stats.shield ? ' +SHD' : ''}',
                        value: hpPct,
                        color: hpPct > 0.35
                            ? const Color(0xFF34D399)
                            : const Color(0xFFF472B6),
                      ),
                      const SizedBox(width: 10),
                      _BarStat(
                        label: novaReady
                            ? 'NOVA READY'
                            : 'NOVA ${stats.nova.floor()}%',
                        value: novaPct,
                        color: novaReady
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFF60A5FA),
                      ),
                      if (stats.rapidTimer > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'RAPID ${stats.rapidTimer.toStringAsFixed(1)}s',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      _IconMiniBtn(icon: Icons.settings, onTap: onOpenSettings),
                      if (status == GameStatus.playing ||
                          status == GameStatus.paused) ...[
                        const SizedBox(width: 6),
                        _MiniBtn(
                          label: status == GameStatus.paused
                              ? 'Resume'
                              : 'Pause',
                          onTap: onTogglePause,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Boss HP Bar
          if (hasBoss && status == GameStatus.playing)
            Positioned(
              top: 74,
              left: 20,
              right: 20,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB8080D1A),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0x59F472B6)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'DREADNOUGHT BOSS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFF472B6),
                            ),
                          ),
                          Text(
                            '${stats.bossHp} / ${stats.bossMaxHp}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFF472B6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          value: (stats.bossHp / stats.bossMaxHp).clamp(
                            0.0,
                            1.0,
                          ),
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFFF472B6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // On-Screen Action Buttons (DASH & NOVA)
          if (status == GameStatus.playing)
            Positioned(
              right: 16,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // DASH Button
                  GestureDetector(
                    onTap: dashReady ? onTriggerDash : null,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dashReady
                            ? const Color(0x4460A5FA)
                            : const Color(0x880F172A),
                        border: Border.all(
                          color: dashReady
                              ? const Color(0xFF60A5FA)
                              : Colors.white24,
                          width: 2,
                        ),
                        boxShadow: dashReady
                            ? const [
                                BoxShadow(
                                  color: Color(0x6660A5FA),
                                  blurRadius: 10,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          dashReady
                              ? 'DASH'
                              : stats.dashCooldown.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: dashReady ? Colors.white : Colors.white54,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // NOVA Button
                  GestureDetector(
                    onTap: novaReady ? onTriggerNova : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: novaReady
                            ? const Color(0x55FBBF24)
                            : const Color(0xBF0F172A),
                        border: Border.all(
                          width: 2,
                          color: novaReady
                              ? const Color(0xFFFBBF24)
                              : const Color(0x5960A5FA),
                        ),
                        boxShadow: novaReady
                            ? const [
                                BoxShadow(
                                  color: Color(0x77FBBF24),
                                  blurRadius: 18,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'NOVA',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: novaReady ? Colors.white : Colors.white60,
                            ),
                          ),
                          Text(
                            novaReady ? 'BLAST!' : '${stats.nova.floor()}%',
                            style: TextStyle(
                              fontSize: 10,
                              color: novaReady ? Colors.white : Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Modals: Idle / Pause / GameOver
          if (status != GameStatus.playing)
            Positioned.fill(
              child: Container(
                color: const Color(0xAE040710),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(20),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 440),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xEB0A0F1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x4D60A5FA)),
                  ),
                  child: _buildModalContent(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModalContent() {
    if (status == GameStatus.idle) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'SPARK // INTERCEPTOR',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.4,
              color: Color(0xFF60A5FA),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'เลือกรูปแบบการควบคุมบนมือถือได้ในเมนู Settings • ปลดล็อกอัปเกรดยานใน Hangar',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.4, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '⚡ SPARKS: ${stats.sparks}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFBBF24),
                ),
              ),
              const SizedBox(width: 16),
              if (stats.highScore > 0)
                Text(
                  'RECORD: ${stats.highScore}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF34D399),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              _PrimaryBtn(label: 'LAUNCH MISSION', onTap: onStart),
              _MiniBtn(
                label: 'HANGAR UPGRADES',
                onTap: onOpenHangar,
                large: true,
              ),
              _IconMiniBtn(
                icon: Icons.settings,
                onTap: onOpenSettings,
                large: true,
              ),
            ],
          ),
        ],
      );
    }

    if (status == GameStatus.paused) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'SYSTEM PAUSED',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF60A5FA),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              _PrimaryBtn(label: 'RESUME', onTap: onTogglePause),
              _MiniBtn(label: 'SETTINGS', onTap: onOpenSettings, large: true),
              _MiniBtn(
                label: 'MAIN MENU',
                onTap: onExit,
                danger: true,
                large: true,
              ),
            ],
          ),
        ],
      );
    }

    // Game Over
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'HULL BREACHED',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFFF472B6),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Sector: ${stats.sector.name.toUpperCase()} • Wave ${stats.wave}\nคะแนนรวม: ${stats.score} | สะสมได้ ⚡${stats.sparks} Sparks',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            _PrimaryBtn(label: 'PLAY AGAIN', onTap: onStart),
            _MiniBtn(label: 'HANGAR', onTap: onOpenHangar, large: true),
            _MiniBtn(
              label: 'MAIN MENU',
              onTap: onExit,
              danger: true,
              large: true,
            ),
          ],
        ),
      ],
    );
  }
}

// Dialog ตั้งค่าการควบคุมและปุ่ม
class GameSettingsDialog extends StatefulWidget {
  final GameInput input;
  final VoidCallback onChanged;

  const GameSettingsDialog({
    super.key,
    required this.input,
    required this.onChanged,
  });

  @override
  State<GameSettingsDialog> createState() => _GameSettingsDialogState();
}

class _GameSettingsDialogState extends State<GameSettingsDialog> {
  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    return AlertDialog(
      backgroundColor: const Color(0xF2080D1A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x5960A5FA)),
      ),
      title: const Text(
        'CONTROL SETTINGS',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF60A5FA),
        ),
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'รูปแบบการบังคับบนมือถือ (Mobile Scheme)',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 8),
              _RadioOption(
                title: 'Floating Joystick',
                subtitle: 'จอยสติ๊กลอยตามนิ้วฝั่งซ้าย + เล็งยิงฝั่งขวา',
                selected:
                    input.controlScheme == TouchControlScheme.floatingJoystick,
                onTap: () => setState(() {
                  input.controlScheme = TouchControlScheme.floatingJoystick;
                  widget.onChanged();
                }),
              ),
              _RadioOption(
                title: 'Virtual D-Pad & Buttons',
                subtitle: 'แสดงปุ่มกากบาท D-Pad ฝั่งซ้าย และปุ่มกดยิงฝั่งขวา',
                selected: input.controlScheme == TouchControlScheme.virtualDpad,
                onTap: () => setState(() {
                  input.controlScheme = TouchControlScheme.virtualDpad;
                  widget.onChanged();
                }),
              ),
              _RadioOption(
                title: 'Direct Drag (สไตล์ Sky Force)',
                subtitle: 'ลากยานตามนิ้ว ยิงอัตโนมัติ เล่นมือเดียวสะดวกสุด',
                selected: input.controlScheme == TouchControlScheme.directDrag,
                onTap: () => setState(() {
                  input.controlScheme = TouchControlScheme.directDrag;
                  widget.onChanged();
                }),
              ),
              const Divider(color: Colors.white24, height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Auto-Fire (ยิงอัตโนมัติ)',
                  style: TextStyle(fontSize: 13, color: Colors.white),
                ),
                subtitle: const Text(
                  'ยิงเมื่อมีศัตรูในจอ ช่วยลดอาการเมื่อยนิ้ว',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
                value: input.autoFire,
                activeColor: const Color(0xFF34D399),
                onChanged: (val) => setState(() {
                  input.autoFire = val;
                  widget.onChanged();
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Auto-Assist Aim (ช่วยเล็งเป้า)',
                  style: TextStyle(fontSize: 13, color: Colors.white),
                ),
                subtitle: const Text(
                  'หันหัวยานไปทางเป้าหมายที่ใกล้ที่สุดอัตโนมัติ',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
                value: input.autoAssist,
                activeColor: const Color(0xFF60A5FA),
                onChanged: (val) => setState(() {
                  input.autoAssist = val;
                  widget.onChanged();
                }),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'CLOSE',
            style: TextStyle(color: Color(0xFF60A5FA)),
          ),
        ),
      ],
    );
  }
}

class _RadioOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RadioOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0x3360A5FA)
              : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF60A5FA) : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: selected ? const Color(0xFF60A5FA) : Colors.white38,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 10, color: Colors.white54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Modal อัปเกรดยาน (Hangar)
class HangarDialog extends StatefulWidget {
  final GameEngine engine;
  final VoidCallback onUpgraded;

  const HangarDialog({
    super.key,
    required this.engine,
    required this.onUpgraded,
  });

  @override
  State<HangarDialog> createState() => _HangarDialogState();
}

class _HangarDialogState extends State<HangarDialog> {
  void _buyUpgrade(String type) {
    final engine = widget.engine;
    final up = engine.upgrades;
    int cost = 0;
    if (type == 'hull') cost = up.costFor(up.hullLevel);
    if (type == 'dash') cost = up.costFor(up.dashLevel);
    if (type == 'magnet') cost = up.costFor(up.magnetLevel);
    if (type == 'rapid') cost = up.costFor(up.rapidLevel);

    if (engine.sparks >= cost) {
      setState(() {
        engine.sparks -= cost;
        if (type == 'hull') up.hullLevel++;
        if (type == 'dash') up.dashLevel++;
        if (type == 'magnet') up.magnetLevel++;
        if (type == 'rapid') up.rapidLevel++;
      });
      widget.onUpgraded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
    final up = engine.upgrades;

    return AlertDialog(
      backgroundColor: const Color(0xF2080D1A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x59FBBF24)),
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'HANGAR UPGRADES',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFBBF24),
            ),
          ),
          Text(
            '⚡ ${engine.sparks}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFBBF24),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _UpgradeTile(
              title: 'HULL ARMOR (MAX HP)',
              desc: 'เพิ่มเลือดสูงสุด +1 (ปัจจุบัน: ${5 + up.maxHpBonus})',
              level: up.hullLevel,
              cost: up.costFor(up.hullLevel),
              canBuy: engine.sparks >= up.costFor(up.hullLevel),
              onBuy: () => _buyUpgrade('hull'),
            ),
            _UpgradeTile(
              title: 'THRUSTER CHARGER (DASH CD)',
              desc:
                  'ลดคูลดาวน์สกิลพุ่งหลบ (ปัจจุบัน: ${engine.maxDashCooldown.toStringAsFixed(2)}s)',
              level: up.dashLevel,
              cost: up.costFor(up.dashLevel),
              canBuy: engine.sparks >= up.costFor(up.dashLevel),
              onBuy: () => _buyUpgrade('dash'),
            ),
            _UpgradeTile(
              title: 'TRACTOR MAGNET (ITEM VACUUM)',
              desc:
                  'ขยายรัศมีดูด Sparks และไอเทม (ปัจจุบัน: ${up.magnetRadius.toInt()}px)',
              level: up.magnetLevel,
              cost: up.costFor(up.magnetLevel),
              canBuy: engine.sparks >= up.costFor(up.magnetLevel),
              onBuy: () => _buyUpgrade('magnet'),
            ),
            _UpgradeTile(
              title: 'RAPID MATRIX (RAPID TIME)',
              desc:
                  'เพิ่มระยะเวลาบัฟยิงรัว (ปัจจุบัน: +${up.rapidDurationBonus.toStringAsFixed(1)}s)',
              level: up.rapidLevel,
              cost: up.costFor(up.rapidLevel),
              canBuy: engine.sparks >= up.costFor(up.rapidLevel),
              onBuy: () => _buyUpgrade('rapid'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CLOSE', style: TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }
}

class _UpgradeTile extends StatelessWidget {
  final String title;
  final String desc;
  final int level;
  final int cost;
  final bool canBuy;
  final VoidCallback onBuy;

  const _UpgradeTile({
    required this.title,
    required this.desc,
    required this.level,
    required this.cost,
    required this.canBuy,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Lv.$level',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF60A5FA),
                      ),
                    ),
                  ],
                ),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 9, color: Colors.white54),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: canBuy ? onBuy : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFBBF24),
              foregroundColor: const Color(0xFF0F172A),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              '⚡ $cost',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudPanel extends StatelessWidget {
  final Widget child;
  const _HudPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xAD080D1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCol({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 8, color: Colors.white54)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _BarStat extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _BarStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 8, color: Colors.white60)),
        const SizedBox(height: 3),
        SizedBox(
          width: 64,
          height: 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool large;

  const _MiniBtn({
    required this.label,
    required this.onTap,
    this.danger = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 16 : 8,
          vertical: large ? 10 : 5,
        ),
        decoration: BoxDecoration(
          color: const Color(0xCC0F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: danger ? const Color(0x73F472B6) : const Color(0x7360A5FA),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: large ? 12 : 10,
            fontWeight: FontWeight.w600,
            color: danger ? const Color(0xFFFBCFE8) : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _IconMiniBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool large;

  const _IconMiniBtn({
    required this.icon,
    required this.onTap,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(large ? 9 : 5),
        decoration: BoxDecoration(
          color: const Color(0xCC0F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0x7360A5FA)),
        ),
        child: Icon(icon, size: large ? 18 : 14, color: Colors.white),
      ),
    );
  }
}

class _PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0x593B82F6), Color(0x59EC4899)],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0x99EC4899)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
