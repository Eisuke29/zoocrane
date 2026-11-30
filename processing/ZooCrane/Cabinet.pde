// ============================================================
// Cabinet：筐体（動かない部分は 1 つの形にまとめる）
//   動く部分は節：操作ボタン 2 つ（押すと沈む）、景品の出口のふた（蝶番のまわりに回る）
//   ガラスと取り出し口の透明な板は、最後に半透明で描く
// ============================================================

class Cabinet {
  Node root;
  Node btnRight, btnBack, flap;
  Mesh glass, guard;

  Cabinet() {
    root = new Node("cabinet", body());
    btnRight = root.add(new Node("btnRight", button(COL_BTN_RIGHT, 0), at(6, 4.2, 34)));
    btnBack = root.add(new Node("btnBack", button(COL_BTN_BACK, HALF_PI), at(18, 4.2, 34)));
    // 出口のふた：原点を上の蝶番に置く
    flap = root.add(new Node("flap", new Mesh().add(boxMesh(16, 14.5, 0.5, #CFE8F2), at(0, 7.25, 0)), at(-19.5, 13, OUT_D + 0.4)));
    glass = glassMesh();
    guard = guardMesh();
  }

  Mesh body() {
    Mesh m = new Mesh();
    // 台座：中は空洞（取り出し口の穴が通るので、外の 4 枚の壁と上のふちで作る）
    m.add(boxMesh(OUT_W * 2, BASE_H, 1, COL_BASE), at(0, BASE_H / 2, OUT_D - 0.5));
    m.add(boxMesh(OUT_W * 2, BASE_H, 1, COL_BASE), at(0, BASE_H / 2, -OUT_D + 0.5));
    for (int s = -1; s <= 1; s += 2) m.add(boxMesh(1, BASE_H, OUT_D * 2, COL_BASE), at(s * (OUT_W - 0.5), BASE_H / 2, 0));
    float rimD = OUT_D - IN_D, rimW = OUT_W - IN_W;
    for (int s = -1; s <= 1; s += 2) {
      m.add(boxMesh(OUT_W * 2, 0.6, rimD, COL_BASE), at(0, -0.3, s * (IN_D + rimD / 2)));
      m.add(boxMesh(rimW, 0.6, IN_D * 2, COL_BASE), at(s * (IN_W + rimW / 2), -0.3, 0));
    }
    m.add(boxMesh(OUT_W * 2 + 1, 3, OUT_D * 2 + 1, COL_FRAME), at(0, BASE_H - 1.5, 0));
    // 操作台（前に張り出した棚）とボタンの台座
    m.add(boxMesh(OUT_W * 2, 3, 10, #FFFFFF), at(0, 6, OUT_D + 5));
    m.add(boxMesh(OUT_W * 2, 1.4, 10.4, COL_FRAME), at(0, 8.2, OUT_D + 5));
    for (float x : new float[] {6, 18}) m.add(frustum(3.3, 3.3, 0.8, 16, COL_FRAME), at(x, 4.1, 34));
    m.add(boxMesh(3.2, 0.6, 1.2, COL_FRAME), at(-6, 4.3, 34));          // コインの投入口
    m.add(boxMesh(1.6, 0.7, 0.3, C_BLACK), at(-6, 4.0, 34));
    // 景品の出口（台座の左手前の、暗い四角）
    m.add(boxMesh(17, 16, 0.6, COL_PIT), at(-19.5, 20.5, OUT_D + 0.1));
    // 中の床（取り出し口をよける）
    float rx0 = HOLE_X1, rw = IN_W - HOLE_X1;
    m.add(boxMesh(rw, 0.6, IN_D * 2, COL_FLOOR), at(rx0 + rw / 2, -0.3, 0));
    float lw = HOLE_X1 - HOLE_X0, ld = HOLE_Z0 + IN_D;
    m.add(boxMesh(lw, 0.6, ld, COL_FLOOR), at(HOLE_X0 + lw / 2, -0.3, -IN_D + ld / 2));
    // 取り出し口の穴（内向きの箱）
    m.add(insideBox(HOLE_X1 - HOLE_X0, 28, HOLE_Z1 - HOLE_Z0, COL_PIT), at((HOLE_X0 + HOLE_X1) / 2, 14, (HOLE_Z0 + HOLE_Z1) / 2));
    // 取り出し口のガードの上のふち
    m.add(boxMesh(0.8, 0.8, HOLE_Z1 - HOLE_Z0, COL_FRAME), at(HOLE_X1, -GUARD_H, (HOLE_Z0 + HOLE_Z1) / 2));
    m.add(boxMesh(HOLE_X1 - HOLE_X0, 0.8, 0.8, COL_FRAME), at((HOLE_X0 + HOLE_X1) / 2, -GUARD_H, HOLE_Z0));
    // 柱
    for (int sx = -1; sx <= 1; sx += 2) for (int sz = -1; sz <= 1; sz += 2) {
      m.add(boxMesh(3.4, IN_H, 3.4, COL_FRAME), at(sx * (OUT_W - 1.7), -IN_H / 2, sz * (OUT_D - 1.7)));
    }
    // 奥の板と丘
    m.add(boxMesh(OUT_W * 2 - 2, IN_H, 0.6, COL_BACK), at(0, -IN_H / 2, -OUT_D + 1));
    m.add(ellipsoid(16, 11, 0.6, 1, COL_HILL), at(-17, -1, -OUT_D + 1.7));
    m.add(ellipsoid(19, 14, 0.6, 1, #B9DE8E), at(13, -1, -OUT_D + 1.5));
    // 天井の枠と看板
    m.add(boxMesh(OUT_W * 2 + 1, 2, OUT_D * 2 + 1, COL_FRAME), at(0, -IN_H - 1, 0));
    m.add(boxMesh(OUT_W * 2 + 1, 15, OUT_D * 2 + 1, COL_HEADER), at(0, -IN_H - 9.5, 0));
    m.add(boxMesh(46, 10, 0.6, COL_BASE), at(0, -IN_H - 9.5, OUT_D + 0.8));
    // 看板の上のくまの耳
    for (int s = -1; s <= 1; s += 2) {
      m.add(ellipsoid(7, 7, 5, 1, COL_BASE), at(s * 22, -IN_H - 16, 0));
      m.add(ellipsoid(4, 4, 1.5, 1, #FFD9B0), at(s * 22, -IN_H - 18, 4.4));
    }
    // 看板の下の電球
    for (int i = 0; i < 13; i++) {
      float x = map(i, 0, 12, -OUT_W + 3, OUT_W - 3);
      m.add(ball(0.9, i % 2 == 0 ? #FFE07A : #FFFFFF), at(x, -IN_H - 2.6, OUT_D + 0.9));
    }
    // レール（左右に走る 2 本）
    for (int s = -1; s <= 1; s += 2) m.add(boxMesh(IN_W * 2, 1.6, 2, COL_FRAME), at(0, RAIL_Y + 0.8, s * (IN_D - 1.5)));
    // 部屋の床
    m.add(boxMesh(1400, 1, 1400, COL_GROUND), at(0, BASE_H + 0.5, 0));
    return m;
  }

  // ボタン：丸い頭＋上の矢印（→ を ry だけ回す）
  Mesh button(int col, float ry) {
    Mesh m = new Mesh();
    m.add(frustum(2.7, 2.4, 1.6, 16, col), at(0, -0.8, 0));
    Mesh arrow = new Mesh();
    arrow.add(boxMesh(2.0, 0.3, 0.7, #FFFFFF), at(-0.6, 0, 0));
    arrow.add(frustum(1.1, 1.1, 0.3, 3, #FFFFFF), at(0.6, 0, 0));
    m.add(arrow, at(0, -1.7, 0, 0, ry, 0));
    return m;
  }

  Mesh glassMesh() {
    Mesh m = new Mesh();
    float g = 0.3;
    m.add(boxMesh(OUT_W * 2 - 3.4, IN_H, g, COL_GLASS), at(0, -IN_H / 2, OUT_D - 1.7));
    for (int s = -1; s <= 1; s += 2) m.add(boxMesh(g, IN_H, OUT_D * 2 - 3.4, COL_GLASS), at(s * (OUT_W - 1.7), -IN_H / 2, 0));
    return m;
  }

  Mesh guardMesh() {
    Mesh m = new Mesh();
    m.add(boxMesh(0.4, GUARD_H, HOLE_Z1 - HOLE_Z0, COL_GLASS), at(HOLE_X1, -GUARD_H / 2, (HOLE_Z0 + HOLE_Z1) / 2));
    m.add(boxMesh(HOLE_X1 - HOLE_X0, GUARD_H, 0.4, COL_GLASS), at((HOLE_X0 + HOLE_X1) / 2, -GUARD_H / 2, HOLE_Z0));
    return m;
  }

  void draw() {
    root.draw();
  }

  // 半透明のもの（最後に描く）
  void drawGlass() {
    pushStyle();
    noStroke();
    hint(DISABLE_DEPTH_MASK);
    fill(COL_GLASS, 34);
    drawFlat(glass);
    fill(COL_GLASS, 80);
    drawFlat(guard);
    hint(ENABLE_DEPTH_MASK);
    popStyle();
  }
}

// 面の色を使わず、今の fill で vertex を直接呼んで描く（半透明用）
void drawFlat(Mesh m) {
  beginShape(TRIANGLES);
  for (int[] f : m.faces) {
    PVector n = m.normalOf(f[0], f[1], f[2]);
    normal(n.x, n.y, n.z);
    for (int k : f) {
      PVector p = m.verts.get(k);
      vertex(p.x, p.y, p.z);
    }
  }
  endShape();
}

// 内側を向いた箱（穴の中）。上の面は作らない
Mesh insideBox(float w, float h, float d, int col) {
  Mesh b = boxMesh(w, h, d, col);
  Mesh m = new Mesh();
  m.verts = b.verts;
  for (int[] f : b.faces) {
    boolean top = true;
    for (int k : f) if (b.verts.get(k).y > -h / 2 + 0.001) top = false;
    if (!top) m.addFace(f[0], f[2], f[1], col);
  }
  return m;
}
