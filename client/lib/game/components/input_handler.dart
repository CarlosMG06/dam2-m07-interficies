import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../battle_royale_game.dart';

class InputHandler extends PositionComponent
    with HasGameReference<BattleRoyaleGame>, DragCallbacks, PointerMoveCallbacks {
  @override
  Future<void> onLoad() async {
    size = game.size;
    position = Vector2.zero();
    priority = 0;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    game.aimPosition = event.canvasPosition;
    game.isMouseHeld = true;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    game.aimPosition = event.canvasEndPosition;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    game.isMouseHeld = false;
  }

  @override
  void onPointerMove(PointerMoveEvent event) {
    game.aimPosition = event.canvasPosition;
  }
}
