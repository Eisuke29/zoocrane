// ============================================================
// Animals：景品のどうぶつ 6 種（ひよこ・ペンギン・くま・かえる・うさぎ・ぶた）
//   どれも「分割の少ない球（楕円体）」「角柱・円錐」を組み合わせた単色のローポリ
//   木構造：胴（根）→ 頭 → 耳、胴 → 羽・腕（それぞれの原点を関節に置く）
//   座標：胴の原点 = 足もとの中心、Y は下向き、正面は +z、高さはおよそ 12〜15
//   形（Mesh）は種類ごとに 1 回だけ作り、景品ごとに節（Node）だけを作って共有する
// ============================================================

final int C_BLACK = #1E1E24, C_WHITE = #F7F5F0, C_ORANGE = #F28C38, C_CHEEK = #F4A7B5;

class PartDef {
  String name, parent;
  Mesh mesh;
  PMatrix3D rest;

  PartDef(String name, String parent, Mesh mesh, PMatrix3D rest) {
    this.name = name;
    this.parent = parent;
    this.mesh = mesh;
    this.rest = rest;
  }
}

class Kind {
  String id, jp;
  float mass;
  ArrayList<PartDef> parts = new ArrayList<PartDef>();
  ArrayList<float[]> spheres = new ArrayList<float[]>();  // 当たり判定の球 {x, y, z, r}（胴の座標系）

  Kind(String id, String jp, float mass) {
    this.id = id;
    this.jp = jp;
    this.mass = mass;
  }

  Mesh part(String name, String parent, PMatrix3D rest) {
    Mesh m = new Mesh();
    parts.add(new PartDef(name, parent, m, rest));
    return m;
  }

  void addSphere(float x, float y, float z, float r) {
    spheres.add(new float[] {x, y, z, r});
  }

  // 景品 1 個ぶんの節の木を作る（形は共有）
  Node instantiate() {
    Node root = null;
    for (PartDef p : parts) {
      Node n = new Node(p.name, p.mesh, p.rest);
      if (p.parent == null) root = n;
      else root.find(p.parent).add(n);
    }
    return root;
  }

  int triangleCount() {
    int n = 0;
    for (PartDef p : parts) n += p.mesh.triangleCount();
    return n;
  }
}

Kind[] KINDS;

void buildKinds() {
  KINDS = new Kind[] {chick(), penguin(), bear(), frog(), rabbit(), pig()};
}

// 左右に 1 つずつ置く部品は s = -1（左）, +1（右）で作る
Mesh eyes(Mesh m, float x, float y, float z, float r) {
  for (int s = -1; s <= 1; s += 2) m.add(ellipsoid(r, r * 1.2, r * 0.75, 1, C_BLACK), at(s * x, y, z));
  return m;
}

// ひよこ
Kind chick() {
  int Y = #F6CE3A;
  Kind k = new Kind("chick", "ひよこ", 0.9);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(5.2, 4.8, 5.0, 1, Y), at(0, -4.8, 0));
  body.add(frustum(1.4, 0, 2.4, 5, Y), at(0, -5.6, -4.7, 1.1, 0, 0));      // しっぽ
  for (int s = -1; s <= 1; s += 2) body.add(ellipsoid(1.6, 0.5, 1.6, 1, C_ORANGE), at(s * 1.9, -0.45, 2.8));
  Mesh head = k.part("head", "body", at(0, -10.4, 0.3));
  head.add(ellipsoid(3.9, 3.8, 3.8, 1, Y));
  eyes(head, 1.45, -0.5, 3.3, 0.55);
  head.add(frustum(1.3, 0, 2.4, 6, C_ORANGE), at(0, 0.4, 4.0, -HALF_PI, 0, 0)); // くちばし
  for (int s = -1; s <= 1; s += 2) head.add(ellipsoid(0.75, 0.5, 0.3, 1, C_CHEEK), at(s * 2.4, 0.6, 3.0));
  head.add(frustum(0.8, 0, 2.2, 5, Y), at(0, -4.4, 0));
  head.add(frustum(0.7, 0, 1.8, 5, Y), at(0.8, -4.1, 0, 0, 0, 0.5));
  for (int s = -1; s <= 1; s += 2) {
    Mesh w = k.part(s < 0 ? "wingL" : "wingR", "body", at(s * 4.7, -7.2, 0));
    w.add(ellipsoid(1.3, 2.8, 2.6, 1, #EDBF2A), at(s * 0.2, 2.4, 0));
  }
  k.addSphere(0, -4.8, 0, 4.9);
  k.addSphere(0, -10.4, 0.3, 3.8);
  return k;
}

// ペンギン
Kind penguin() {
  int N = #2D3142;
  Kind k = new Kind("penguin", "ペンギン", 1.1);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(4.9, 5.4, 4.5, 1, N), at(0, -5.4, 0));
  body.add(ellipsoid(3.6, 4.3, 2.4, 1, C_WHITE), at(0, -5.0, 2.4));
  for (int s = -1; s <= 1; s += 2) body.add(ellipsoid(1.7, 0.55, 1.5, 1, C_ORANGE), at(s * 1.9, -0.5, 2.8));
  Mesh head = k.part("head", "body", at(0, -12.0, 0));
  head.add(ellipsoid(3.8, 3.6, 3.6, 1, N));
  head.add(ellipsoid(2.9, 2.4, 1.7, 1, C_WHITE), at(0, 0.3, 2.4));
  eyes(head, 1.15, -0.3, 3.75, 0.5);
  head.add(frustum(1.0, 0, 2.0, 6, C_ORANGE), at(0, 0.9, 4.3, -HALF_PI, 0, 0));
  for (int s = -1; s <= 1; s += 2) head.add(ellipsoid(0.6, 0.4, 0.25, 1, C_CHEEK), at(s * 2.1, 1.0, 3.3));
  for (int s = -1; s <= 1; s += 2) {
    Mesh f = k.part(s < 0 ? "wingL" : "wingR", "body", at(s * 4.5, -8.6, 0));
    f.add(ellipsoid(1.0, 3.4, 2.0, 1, N), at(s * 0.5, 3.0, 0, 0, 0, -s * 0.25));
  }
  k.addSphere(0, -5.4, 0, 4.6);
  k.addSphere(0, -12.0, 0, 3.6);
  return k;
}

// くま
Kind bear() {
  int B = #A8714A, L = #E9C9A2;
  Kind k = new Kind("bear", "くま", 1.2);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(5.0, 4.8, 4.6, 1, B), at(0, -4.8, 0));
  body.add(ellipsoid(3.3, 3.3, 1.8, 1, L), at(0, -4.3, 3.2));
  for (int s = -1; s <= 1; s += 2) {
    body.add(ellipsoid(1.9, 1.5, 2.3, 1, B), at(s * 2.5, -1.4, 2.6));
    body.add(ellipsoid(1.1, 1.0, 0.4, 1, L), at(s * 2.5, -1.4, 4.75));
  }
  body.add(ball(1.2, B), at(0, -3, -4.5));
  Mesh head = k.part("head", "body", at(0, -11.4, 0));
  head.add(ellipsoid(4.3, 4.0, 4.0, 1, B));
  for (int s = -1; s <= 1; s += 2) {
    head.add(ellipsoid(1.5, 1.5, 1.1, 1, B), at(s * 2.9, -3.1, -0.4));
    head.add(ellipsoid(0.8, 0.8, 0.4, 1, L), at(s * 2.9, -3.1, 0.5));
  }
  head.add(ellipsoid(1.9, 1.4, 1.3, 1, L), at(0, 0.9, 3.4));
  head.add(ellipsoid(0.75, 0.5, 0.45, 1, C_BLACK), at(0, 0.25, 4.65));
  eyes(head, 1.6, -0.8, 3.45, 0.5);
  for (int s = -1; s <= 1; s += 2) {
    Mesh a = k.part(s < 0 ? "wingL" : "wingR", "body", at(s * 4.3, -7.2, 0.6));
    a.add(ellipsoid(1.4, 2.6, 1.6, 1, B), at(s * 0.3, 2.0, 0.5));
  }
  k.addSphere(0, -4.8, 0, 4.7);
  k.addSphere(0, -11.4, 0, 4.0);
  return k;
}

// かえる（頭は胴と一体で、目のこぶを「頭」の節にする）
Kind frog() {
  int G = #6BBF59, P = #CDE8A6;
  Kind k = new Kind("frog", "かえる", 1.0);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(6.0, 3.6, 5.2, 1, G), at(0, -3.6, 0));
  body.add(ellipsoid(4.3, 2.3, 2.4, 1, P), at(0, -2.7, 3.4));
  for (int s = -1; s <= 1; s += 2) {
    body.add(ellipsoid(2.2, 1.4, 3.0, 1, G), at(s * 4.6, -1.4, -0.8));
    body.add(ellipsoid(1.3, 0.6, 1.6, 1, G), at(s * 2.7, -0.5, 4.4));
    body.add(ellipsoid(0.9, 0.55, 0.35, 1, C_CHEEK), at(s * 3.6, -4.4, 3.9));
  }
  Mesh head = k.part("head", "body", at(0, -5.6, 1.4));
  for (int s = -1; s <= 1; s += 2) {
    head.add(ellipsoid(1.9, 1.9, 1.9, 1, G), at(s * 2.6, -1.4, 0.9));
    head.add(ellipsoid(1.15, 1.15, 0.8, 1, C_WHITE), at(s * 2.6, -1.6, 2.45));
    head.add(ellipsoid(0.55, 0.65, 0.4, 1, C_BLACK), at(s * 2.6, -1.6, 3.2));
  }
  k.addSphere(-2.4, -3.6, 0, 3.6);
  k.addSphere(2.4, -3.6, 0, 3.6);
  k.addSphere(0, -6.0, 1.8, 2.6);
  return k;
}

// うさぎ（耳は頭の子。ゆれる）
Kind rabbit() {
  int W = #F1EEE8, P = #F4B3C2;
  Kind k = new Kind("rabbit", "うさぎ", 1.0);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(4.8, 4.8, 4.4, 1, W), at(0, -4.8, 0));
  for (int s = -1; s <= 1; s += 2) {
    body.add(ellipsoid(1.5, 0.8, 2.4, 1, W), at(s * 2.2, -0.8, 2.4));
    body.add(ellipsoid(1.1, 1.3, 1.2, 1, W), at(s * 2.2, -4.4, 3.6));
  }
  body.add(ball(1.6, W), at(0, -3.2, -4.6));
  Mesh head = k.part("head", "body", at(0, -11.2, 0.3));
  head.add(ellipsoid(4.0, 3.7, 3.7, 1, W));
  eyes(head, 1.6, -0.4, 3.3, 0.55);
  head.add(ellipsoid(0.5, 0.4, 0.3, 1, P), at(0, 0.7, 3.75));
  for (int s = -1; s <= 1; s += 2) head.add(ellipsoid(0.7, 0.45, 0.3, 1, C_CHEEK), at(s * 2.4, 0.8, 2.9));
  for (int s = -1; s <= 1; s += 2) {
    Mesh e = k.part(s < 0 ? "earL" : "earR", "head", at(s * 1.5, -3.0, -0.4, 0, 0, s * 0.18));
    e.add(ellipsoid(1.15, 3.6, 0.85, 1, W), at(0, -3.3, 0));
    e.add(ellipsoid(0.6, 2.7, 0.3, 1, P), at(0, -3.3, 0.65));
  }
  k.addSphere(0, -4.8, 0, 4.6);
  k.addSphere(0, -11.2, 0.3, 3.7);
  return k;
}

// ぶた
Kind pig() {
  int P = #F4A9B8, D = #E07D93;
  Kind k = new Kind("pig", "ぶた", 1.3);
  Mesh body = k.part("body", null, new PMatrix3D());
  body.add(ellipsoid(5.4, 4.6, 5.2, 1, P), at(0, -4.6, 0));
  for (int sx = -1; sx <= 1; sx += 2) for (int sz = -1; sz <= 1; sz += 2) body.add(frustum(1.3, 1.3, 1.6, 6, P), at(sx * 2.6, -0.8, sz * 2.6));
  body.add(torus(0.8, 0.25, 8, 4, D), at(0, -5, -5.3, HALF_PI, 0, 0));
  Mesh head = k.part("head", "body", at(0, -9.6, 2.2));
  head.add(ellipsoid(4.1, 3.8, 3.7, 1, P));
  head.add(frustum(1.7, 1.7, 1.4, 10, D), at(0, 0.8, 3.8, HALF_PI, 0, 0));
  for (int s = -1; s <= 1; s += 2) head.add(ellipsoid(0.3, 0.4, 0.2, 1, C_BLACK), at(s * 0.6, 0.8, 4.5));
  eyes(head, 1.6, -0.9, 3.25, 0.48);
  for (int s = -1; s <= 1; s += 2) {
    Mesh e = k.part(s < 0 ? "earL" : "earR", "head", at(s * 2.5, -3.0, 0.2, -0.4, 0, s * 0.35));
    e.add(frustum(1.2, 0, 2.4, 4, P), at(0, -1.0, 0));
  }
  k.addSphere(0, -4.6, 0, 4.8);
  k.addSphere(0, -9.6, 2.2, 3.7);
  return k;
}
