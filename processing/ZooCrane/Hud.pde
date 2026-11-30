// ============================================================
// Hud：2D の表示（最小限）
//   3D を描いたあと、カメラを平行投影に切り替えて 2D を重ねる（第3回C「3D と 2D を混ぜる」）
//   左上：のこり回数と GET 数、右上：視点のボタン、下：いまの手順、中央：GET!
// ============================================================

final int INK = #2F5D7C;
PFont fontBig, fontSmall;

float[] BTN_VIEW = {0, 26, 190, 54};

void drawHud() {
  if (fontBig == null) {
    fontBig = createFont("BIZ UDGothic Bold", 40, true);
    fontSmall = createFont("BIZ UDGothic Bold", 20, true);
  }
  begin2D();
  noStroke();
  // 左上
  panel(28, 26, 250, 82);
  fill(INK);
  textFont(fontSmall);
  textAlign(LEFT, CENTER);
  text("のこり", 50, 52);
  text("GET", 50, 86);
  textFont(fontBig);
  textSize(34);
  text(game.credits + " 回", 120, 50);
  textSize(26);
  text(game.score + " 個", 120, 85);
  // 右上のボタン
  BTN_VIEW[0] = width - 28 - BTN_VIEW[2];
  button(BTN_VIEW, "視点：" + VIEW_JP[rig.view]);
  // 下：いまの手順
  String step = game.stepName();
  if (step.length() > 0) {
    textFont(fontSmall);
    textSize(24);
    float w = textWidth(step) + 60;
    panel(width / 2 - w / 2, height - 84, w, 54);
    fill(INK);
    textAlign(CENTER, CENTER);
    text(step, width / 2, height - 58);
  }
  // 左下：操作の説明
  textFont(fontSmall);
  textSize(15);
  fill(255, 200);
  rect(20, height - 34, 1030, 30, 10);
  fill(INK);
  textAlign(LEFT, BOTTOM);
  text("→ ↑：クレーン　ドラッグ：視点を回す　クリック：視点の切り替え　ホイール：ズーム（視野角）　Shift＋ホイール：近づく　1〜3：視点　R：やり直し", 30, height - 10);
  // 中央：GET!
  if (game.messageT > 0) {
    float a = constrain(game.messageT, 0, 1);
    float s = 1 + 0.15 * max(0, game.messageT - 2.6) * 6;
    textFont(fontBig);
    textSize(72 * s);
    textAlign(CENTER, CENTER);
    fill(255, 255 * a);
    text(game.message, width / 2 + 3, height * 0.36 + 4);
    fill(#E8483A, 255 * a);
    text(game.message, width / 2, height * 0.36);
  }
  // 右下：GET したどうぶつ
  if (!game.got.isEmpty()) {
    textFont(fontSmall);
    textSize(18);
    textAlign(RIGHT, BOTTOM);
    fill(INK);
    String list = "";
    for (int i = max(0, game.got.size() - 6); i < game.got.size(); i++) list += (list.length() > 0 ? "・" : "") + game.got.get(i);
    text(list, width - 30, height - 44);
  }
  if (showFps) {
    fill(INK);
    textAlign(LEFT, TOP);
    text(nf(frameRate, 0, 1) + " fps", 30, 120);
  }
  hint(ENABLE_DEPTH_TEST);
}

// 平行投影モードに切り替え（画面のピクセル座標で描ける）
void begin2D() {
  hint(DISABLE_DEPTH_TEST);
  noLights();
  camera(0, 0, 1, 0, 0, 0, 0, 1, 0);
  ortho(0, width, -height, 0);
}

void panel(float x, float y, float w, float h) {
  fill(255, 225);
  rect(x, y, w, h, 16);
}

void button(float[] b, String label) {
  boolean over = inside(b, mouseX, mouseY);
  fill(over ? color(255) : color(255, 225));
  rect(b[0], b[1], b[2], b[3], 16);
  fill(INK);
  textFont(fontSmall);
  textAlign(CENTER, CENTER);
  text(label, b[0] + b[2] / 2, b[1] + b[3] / 2);
}

boolean inside(float[] b, float x, float y) {
  return x >= b[0] && x <= b[0] + b[2] && y >= b[1] && y <= b[1] + b[3];
}
