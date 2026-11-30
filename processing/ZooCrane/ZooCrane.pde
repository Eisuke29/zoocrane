// ============================================================
// ZooCrane：ローポリどうぶつのクレーンゲーム
//   → を押している間 右へ、↑ を押している間 奥へ。離すと 2 本アームが下りてつかみ、左手前の穴へ運ぶ
//   どうぶつ・筐体・クレーンは、すべて自分の頂点リスト＋面リストから vertex() で描く
//   スケッチのフォルダに autotest.txt があると自動でプレイして画像を保存、showcase.txt があるとモデルの確認画像を保存する
// ============================================================

Cabinet cabinet;
Crane crane;
Game game;
CameraRig rig;
Effects effects;
Autotest autotest;
boolean showcase, showFps;

void settings() {
  size(WIN_W, WIN_H, P3D);
  smooth(4);
  pixelDensity(1);  // Windows の拡大表示で描画範囲がずれるのを防ぐ
}

void setup() {
  surface.setTitle("ZooCrane");
  // 画面の中央に出す。Windows の拡大表示（150% など）では displayWidth が拡大前の値になるので、
  // 実際の画面の画素数（DisplayMode）を使う
  java.awt.DisplayMode dm = java.awt.GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice().getDisplayMode();
  surface.setLocation(max(0, (dm.getWidth() - width) / 2), max(0, (dm.getHeight() - height) / 2 - 30));
  buildKinds();
  buildStatics();
  cabinet = new Cabinet();
  crane = new Crane();
  effects = new Effects();
  rig = new CameraRig();
  game = new Game();
  showcase = new File(sketchPath("showcase.txt")).exists();
  if (new File(sketchPath("autotest.txt")).exists()) autotest = new Autotest();
  randomSeed(autotest != null ? 5 : millis());
  game.reset();
}

void draw() {
  if (showcase) {
    showcaseFrame();
    return;
  }
  if (autotest != null) autotest.before();
  float dt = autotest != null ? 1 / 60.0 : min(1 / 30.0, 1 / max(frameRate, 1));
  game.update(dt);
  effects.update(dt);
  background(COL_ROOM);
  rig.apply();
  setupLights();
  drawScene();
  drawHud();
  if (autotest != null) autotest.after();
}

void setupLights() {
  ambientLight(150, 148, 145);
  directionalLight(120, 118, 112, 0.4, 0.8, -0.5);
  directionalLight(40, 42, 50, -0.6, 0.1, 0.6);
}

void drawScene() {
  noStroke();
  cabinet.draw();
  for (Prize p : prizes) p.draw();
  crane.draw();
  effects.draw();
  cabinet.drawGlass();
}

// ------------------------------------------------------------
// 入力
// ------------------------------------------------------------
boolean dragging;
float pressX, pressY;

void keyPressed() {
  if (key == CODED) {
    if (keyCode == RIGHT) game.holdRight = true;
    if (keyCode == UP) game.holdUp = true;
  } else if (key == 'r' || key == 'R') {
    game.reset();
  } else if (key >= '1' && key <= '3') {
    rig.setView(key - '1');
  } else if (key == 'f' || key == 'F') {
    showFps = !showFps;
  }
}

void keyReleased() {
  if (key == CODED) {
    if (keyCode == RIGHT) game.holdRight = false;
    if (keyCode == UP) game.holdUp = false;
  }
}

void mousePressed() {
  dragging = false;
  pressX = mouseX;
  pressY = mouseY;
}

void mouseDragged() {
  if (!dragging && dist(mouseX, mouseY, pressX, pressY) > 5) dragging = true;
  if (dragging) rig.drag(mouseX - pmouseX, mouseY - pmouseY);
}

void mouseReleased() {
  if (dragging) return;
  // ドラッグしなかったクリック：次の視点（右上の視点のボタンの上でも同じ）
  rig.nextView();
}

void mouseWheel(MouseEvent e) {
  if (e.isShiftDown()) rig.dolly(e.getCount());
  else rig.zoom(e.getCount());
}
