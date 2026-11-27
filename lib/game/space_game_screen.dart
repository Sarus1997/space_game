import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'game_engine.dart';
import 'game_hud.dart';
import 'game_painter.dart';
import 'game_types.dart';

class SpaceGameScreen extends StatefulWidget {
  const SpaceGameScreen({super.key});

  @override
  State<SpaceGameScreen> createState() => _SpaceGameScreenState();
}

class _SpaceGameScreenState extends State<SpaceGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GameEngine _engine = GameEngine();
  final GameInput _input = GameInput();
  final Set<LogicalKeyboardKey> _keys = {};

  late final Ticker _ticker;
  Duration? _lastElapsed;
  int _repaintTick = 0;
  double _hudSyncTimer = 0;
  GameStats _stats = const GameStats();

  int? _movementPointerId;
  int? _aimPointerId;
  bool _mouseDown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        _engine.status == GameStatus.playing) {
      _clearInputs();
      setState(() {
        _engine.status = GameStatus.paused;
      });
    }
  }

  void _clearInputs() {
    _keys.clear();
    _movementPointerId = null;
    _aimPointerId = null;
    _mouseDown = false;
    _input.joystick.active = false;
    _input.hasManualAim = false;
    _input.firing = false;
    _input.moveX = 0;
    _input.moveY = 0;
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null) return;

    final dt = min((elapsed - prev).inMicroseconds / 1e6, 0.05);

    // Keyboard controls
    double kx = 0;
    double ky = 0;
    if (_keys.contains(LogicalKeyboardKey.keyW) ||
        _keys.contains(LogicalKeyboardKey.arrowUp))
      ky -= 1;
    if (_keys.contains(LogicalKeyboardKey.keyS) ||
        _keys.contains(LogicalKeyboardKey.arrowDown))
      ky += 1;
    if (_keys.contains(LogicalKeyboardKey.keyA) ||
        _keys.contains(LogicalKeyboardKey.arrowLeft))
      kx -= 1;
    if (_keys.contains(LogicalKeyboardKey.keyD) ||
        _keys.contains(LogicalKeyboardKey.arrowRight))
      kx += 1;

    if (_input.joystick.active) {
      final j = _input.joystick;
      _input.moveX = ((j.current.dx - j.origin.dx) / j.maxRadius).clamp(
        -1.0,
        1.0,
      );
      _input.moveY = ((j.current.dy - j.origin.dy) / j.maxRadius).clamp(
        -1.0,
        1.0,
      );
    } else if (kx != 0 || ky != 0) {
      _input.moveX = kx;
      _input.moveY = ky;
    }

    _input.firing =
        _mouseDown ||
        _aimPointerId != null ||
        (_input.controlScheme == TouchControlScheme.directDrag &&
            _movementPointerId != null);

    final prevStatus = _engine.status;
    _engine.update(dt, _input);

    _hudSyncTimer -= dt;
    if (_hudSyncTimer <= 0 || prevStatus != _engine.status) {
      _hudSyncTimer = 0.07;
      if (mounted) {
        setState(() {
          _stats = _engine.getStats();
          _repaintTick++;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _repaintTick++;
      });
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    final isTouch =
        e.kind == PointerDeviceKind.touch || e.kind == PointerDeviceKind.stylus;
    _input.isTouch = isTouch;

    if (!isTouch) {
      _input.aimX = e.localPosition.dx;
      _input.aimY = e.localPosition.dy;
      if ((e.buttons & kPrimaryMouseButton) != 0) _mouseDown = true;
      return;
    }

    // Direct Drag (Follow Finger)
    if (_input.controlScheme == TouchControlScheme.directDrag) {
      _movementPointerId = e.pointer;
      _engine.player.x = e.localPosition.dx;
      _engine.player.y =
          e.localPosition.dy - 40; // Offset สูงกว่านิ้วไม่ให้บังยาน
      return;
    }

    // Virtual D-Pad
    if (_input.controlScheme == TouchControlScheme.virtualDpad) {
      final dpadCenter = Offset(80, _engine.height - 110);
      if ((e.localPosition - dpadCenter).distance < 75 &&
          _movementPointerId == null) {
        _movementPointerId = e.pointer;
        final delta = e.localPosition - dpadCenter;
        _input.moveX = (delta.dx / 40).clamp(-1.0, 1.0);
        _input.moveY = (delta.dy / 40).clamp(-1.0, 1.0);
        return;
      }
    }

    // Floating Joystick Mode
    if (e.localPosition.dx < _engine.width * 0.5 &&
        _movementPointerId == null) {
      _movementPointerId = e.pointer;
      _input.joystick.active = true;
      _input.joystick.origin = e.localPosition;
      _input.joystick.current = e.localPosition;
    } else if (_aimPointerId == null) {
      _aimPointerId = e.pointer;
      _input.hasManualAim = true;
      _input.aimX = e.localPosition.dx;
      _input.aimY = e.localPosition.dy;
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    final isTouch =
        e.kind == PointerDeviceKind.touch || e.kind == PointerDeviceKind.stylus;
    if (!isTouch) {
      _input.aimX = e.localPosition.dx;
      _input.aimY = e.localPosition.dy;
      return;
    }

    if (_input.controlScheme == TouchControlScheme.directDrag &&
        e.pointer == _movementPointerId) {
      _engine.player.x = e.localPosition.dx.clamp(
        _engine.player.radius,
        _engine.width - _engine.player.radius,
      );
      _engine.player.y = (e.localPosition.dy - 40).clamp(
        _engine.player.radius,
        _engine.height - _engine.player.radius,
      );
      return;
    }

    if (_input.controlScheme == TouchControlScheme.virtualDpad &&
        e.pointer == _movementPointerId) {
      final dpadCenter = Offset(80, _engine.height - 110);
      final delta = e.localPosition - dpadCenter;
      _input.moveX = (delta.dx / 40).clamp(-1.0, 1.0);
      _input.moveY = (delta.dy / 40).clamp(-1.0, 1.0);
      return;
    }

    if (e.pointer == _movementPointerId && _input.joystick.active) {
      final delta = e.localPosition - _input.joystick.origin;
      final dist = delta.distance;
      final maxR = _input.joystick.maxRadius;
      _input.joystick.current = dist > maxR
          ? _input.joystick.origin + (delta / dist) * maxR
          : e.localPosition;
    } else if (e.pointer == _aimPointerId) {
      _input.hasManualAim = true;
      _input.aimX = e.localPosition.dx;
      _input.aimY = e.localPosition.dy;
    }
  }

  void _onPointerUpOrCancel(PointerEvent e) {
    final isTouch =
        e.kind == PointerDeviceKind.touch || e.kind == PointerDeviceKind.stylus;
    if (!isTouch) {
      _mouseDown = false;
      return;
    }
    if (e.pointer == _movementPointerId) {
      _movementPointerId = null;
      _input.joystick.active = false;
      _input.moveX = 0;
      _input.moveY = 0;
    }
    if (e.pointer == _aimPointerId) {
      _aimPointerId = null;
      _input.hasManualAim = false;
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyDownEvent) {
      _keys.add(key);
      if (key == LogicalKeyboardKey.shiftLeft ||
          key == LogicalKeyboardKey.shiftRight) {
        _engine.triggerDash();
        setState(() => _stats = _engine.getStats());
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.space &&
          _engine.status == GameStatus.playing) {
        if (_engine.triggerNova()) {
          setState(() => _stats = _engine.getStats());
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
        _togglePause();
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent) {
      _keys.remove(key);
    }
    return KeyEventResult.ignored;
  }

  void _startGame() {
    _clearInputs();
    setState(() {
      _engine.startGame();
      _stats = _engine.getStats();
    });
  }

  void _exitToMenu() {
    _clearInputs();
    setState(() {
      _engine.exitToMenu();
      _stats = _engine.getStats();
    });
  }

  void _togglePause() {
    _clearInputs();
    setState(() {
      _engine.togglePause();
    });
  }

  void _triggerDash() {
    if (_engine.triggerDash()) {
      setState(() => _stats = _engine.getStats());
    }
  }

  void _triggerNova() {
    if (_engine.triggerNova()) {
      setState(() => _stats = _engine.getStats());
    }
  }

  void _openSettings() {
    showDialog(
      context: context,
      builder: (_) =>
          GameSettingsDialog(input: _input, onChanged: () => setState(() {})),
    );
  }

  void _openHangar() {
    showDialog(
      context: context,
      builder: (_) => HangarDialog(
        engine: _engine,
        onUpgraded: () => setState(() => _stats = _engine.getStats()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050812),
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _engine.resize(constraints.biggest);
            return Stack(
              children: [
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _onPointerDown,
                    onPointerMove: _onPointerMove,
                    onPointerUp: _onPointerUpOrCancel,
                    onPointerCancel: _onPointerUpOrCancel,
                    child: CustomPaint(
                      painter: GamePainter(
                        engine: _engine,
                        input: _input,
                        repaintTick: _repaintTick,
                      ),
                    ),
                  ),
                ),
                GameHUD(
                  status: _engine.status,
                  stats: _stats,
                  engine: _engine,
                  input: _input,
                  onStart: _startGame,
                  onExit: _exitToMenu,
                  onTogglePause: _togglePause,
                  onTriggerDash: _triggerDash,
                  onTriggerNova: _triggerNova,
                  onOpenSettings: _openSettings,
                  onOpenHangar: _openHangar,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
