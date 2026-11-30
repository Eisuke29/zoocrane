// ============================================================
// Showcase：モデルの確認用の画像を撮る（showcase.txt があるときだけ）
//   ../design/08_ZooCrane/ に保存して終了する。提出物には showcase.txt を含めない
// ============================================================

String[] SHOTS = {"01_lineup_front", "02_lineup_back", "03_claw"};
int shot = 0;

void showcaseFrame() {
  if (fontBig == null) drawHud();
  hint(ENABLE_DEPTH_TEST);
  background(COL_ROOM);
  String id = SHOTS[shot];
  if (id.equals("01_lineup_front")) lineup(0);
  else if (id.equals("02_lineup_back")) lineup(PI * 0.78);
  else clawShot();
  saveFrame(sketchPath("../design/08_ZooCrane/" + id + ".png"));
  shot++;
  if (shot >= SHOTS.length) exit();
}

void lineup(float ry) {
  camOrbit(0, radians(12), 128, new PVector(0, -7, 0), 34);
  setupLights();
  noStroke();
  new Mesh().add(boxMesh(400, 1, 200, COL_GROUND), at(0, 0.5, 0)).draw();  // 背景の床
  float[] sx = new float[KINDS.length];
  for (int i = 0; i < KINDS.length; i++) {
    Node n = KINDS[i].instantiate();
    float x = (i - 2.5) * 17;
    n.rest.set(at(x, 0, 0, 0, ry, 0));
    n.local.set(n.rest);
    n.draw();
    sx[i] = screenX(x, 3, 0);
  }
  begin2D();
  textFont(fontBig);
  textAlign(CENTER, CENTER);
  for (int i = 0; i < KINDS.length; i++) {
    fill(INK);
    textSize(26);
    text(KINDS[i].jp, sx[i], height - 120);
    fill(INK, 150);
    textSize(16);
    text(KINDS[i].triangleCount() + " 三角形", sx[i], height - 90);
  }
}

void clawShot() {
  camOrbit(radians(-20), radians(8), 96, new PVector(0, -42, 0), 40);
  setupLights();
  noStroke();
  float[] opens = {ARM_OPEN_MAX, 0.35, ARM_CLOSED};
  for (int i = 0; i < 3; i++) {
    crane.th[0] = crane.th[1] = opens[i];
    crane.apply();
    pushMatrix();
    translate((i - 1) * 26, -52, 0);
    crane.head.draw();
    popMatrix();
  }
  begin2D();
  textFont(fontBig);
  textSize(26);
  textAlign(CENTER, CENTER);
  fill(INK);
  String[] t = {"開く", "つかむ途中", "閉じる"};
  for (int i = 0; i < 3; i++) text(t[i], width / 2 + (i - 1) * 470, height - 90);
}
