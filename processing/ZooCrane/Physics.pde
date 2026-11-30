// ============================================================
// Physics：景品（球の集まりの剛体）とアーム・床・壁の当たり
//   1 フレームを SUBSTEPS 回に分け、それぞれで
//     重力 → 当たりを集める → 速度の撃力をくり返し解く（法線＋摩擦）→ 位置と向きを進める
//   アームと爪の頭も撃力を受ける（アームは開き、頭は揺れる）ので、押す・引っかかる・すべるが起きる
// ============================================================

final float G = 980;            // 重力（cm/s²）
final int SUBSTEPS = 4, ITERS = 10;
final float MU_PRIZE = 0.75, MU_FLOOR = 0.7, MU_WALL = 0.3, MU_PAD = 1.1;
final int OWNER_STATIC = -1, OWNER_HEAD = 2;  // 0, 1 はアーム
final float WALL_X = OUT_W - 1.9, WALL_Z = OUT_D - 1.9;  // ガラスの内側

// 向きのついた直方体（中心・3 つの軸・半分の大きさ）
class OBB {
  PVector c;
  PVector[] ax;
  float[] h;
  int owner;
  float mu;

  OBB(PVector c, PVector[] ax, float[] h, int owner, float mu) {
    this.c = c;
    this.ax = ax;
    this.h = h;
    this.owner = owner;
    this.mu = mu;
  }
}

OBB obbOf(Node n, float cx, float cy, float cz, float hx, float hy, float hz, int owner, float mu) {
  PMatrix3D W = n.world;
  PVector[] ax = {new PVector(W.m00, W.m10, W.m20), new PVector(W.m01, W.m11, W.m21), new PVector(W.m02, W.m12, W.m22)};
  return new OBB(n.toWorld(cx, cy, cz), ax, new float[] {hx, hy, hz}, owner, mu);
}

OBB staticBox(float x0, float x1, float y0, float y1, float z0, float z1, float mu) {
  PVector[] ax = {new PVector(1, 0, 0), new PVector(0, 1, 0), new PVector(0, 0, 1)};
  return new OBB(new PVector((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ax, new float[] {(x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2}, OWNER_STATIC, mu);
}

ArrayList<OBB> statics = new ArrayList<OBB>();

void buildStatics() {
  statics.clear();
  // 床（取り出し口をよけた 4 枚。上の面が y = 0）
  statics.add(staticBox(HOLE_X1, WALL_X, 0, 4, -WALL_Z, WALL_Z, MU_FLOOR));
  statics.add(staticBox(-WALL_X, HOLE_X1, 0, 4, -WALL_Z, HOLE_Z0, MU_FLOOR));
  statics.add(staticBox(-WALL_X, HOLE_X0, 0, 4, HOLE_Z0, WALL_Z, MU_FLOOR));
  statics.add(staticBox(HOLE_X0, HOLE_X1, 0, 4, HOLE_Z1, WALL_Z, MU_FLOOR));
  // 取り出し口のガード
  statics.add(staticBox(HOLE_X1 - 0.3, HOLE_X1 + 0.3, -GUARD_H, 0, HOLE_Z0, HOLE_Z1, MU_WALL));
  statics.add(staticBox(HOLE_X0, HOLE_X1, -GUARD_H, 0, HOLE_Z0 - 0.3, HOLE_Z0 + 0.3, MU_WALL));
}

// ------------------------------------------------------------
// 剛体（向きは 3×3 の回転行列 R、world = p + R × local）
// ------------------------------------------------------------
class Body {
  PVector p = new PVector(), v = new PVector(), w = new PVector();
  float[] R = {1, 0, 0, 0, 1, 0, 0, 0, 1};
  float m, invM, invI;
  ArrayList<float[]> sph = new ArrayList<float[]>();  // 重心から見た球 {x, y, z, r}
  float bound;
  float still;
  boolean asleep;

  PVector rot(float x, float y, float z) {
    return new PVector(R[0] * x + R[1] * y + R[2] * z, R[3] * x + R[4] * y + R[5] * z, R[6] * x + R[7] * y + R[8] * z);
  }

  PVector sphereCenter(float[] s) {
    return rot(s[0], s[1], s[2]).add(p);
  }

  PVector velAt(PVector q) {
    return w.cross(PVector.sub(q, p)).add(v);
  }

  void applyImpulse(PVector q, PVector P) {
    v.add(PVector.mult(P, invM));
    w.add(PVector.sub(q, p).cross(P).mult(invI));
  }

  // 角速度 w で dt だけ回す（ロドリゲスの回転公式で回転行列を作って左から掛ける）
  void integrate(float dt) {
    p.add(PVector.mult(v, dt));
    float a = w.mag() * dt;
    if (a > 1e-7) {
      PVector u = PVector.div(w, w.mag());
      float c = cos(a), s = sin(a), t = 1 - c;
      float[] Q = {
        t * u.x * u.x + c, t * u.x * u.y - s * u.z, t * u.x * u.z + s * u.y,
        t * u.x * u.y + s * u.z, t * u.y * u.y + c, t * u.y * u.z - s * u.x,
        t * u.x * u.z - s * u.y, t * u.y * u.z + s * u.x, t * u.z * u.z + c};
      float[] N = new float[9];
      for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) {
        N[i * 3 + j] = Q[i * 3] * R[j] + Q[i * 3 + 1] * R[3 + j] + Q[i * 3 + 2] * R[6 + j];
      }
      R = N;
      orthonormalize();
    }
  }

  void orthonormalize() {
    PVector c0 = new PVector(R[0], R[3], R[6]).normalize();
    PVector c1 = new PVector(R[1], R[4], R[7]);
    c1.sub(PVector.mult(c0, c0.dot(c1))).normalize();
    PVector c2 = c0.cross(c1);
    R = new float[] {c0.x, c1.x, c2.x, c0.y, c1.y, c2.y, c0.z, c1.z, c2.z};
  }

  void setRandomRotation() {
    PVector u = PVector.random3D();
    float a = random(TWO_PI);
    w.set(PVector.mult(u, a));
    integrate(1);
    w.set(0, 0, 0);
  }
}

// ------------------------------------------------------------
// 当たり（接触点 c、法線 n は相手から a へ向く、めり込み pen）
// ------------------------------------------------------------
class Contact {
  Body a, b;       // b は景品どうしのときだけ
  int owner;       // OWNER_STATIC / 0, 1（アーム）/ OWNER_HEAD
  PVector c, n;
  float pen, mu, jn;
  PVector jt = new PVector();
}

ArrayList<Contact> contacts = new ArrayList<Contact>();

void physicsStep(float dt) {
  for (Body a : prizes) {
    if (a.asleep) continue;
    a.v.y += G * dt;
    a.v.mult(1 / (1 + 0.15 * dt));
    a.w.mult(1 / (1 + 0.8 * dt));
  }
  collectContacts();
  for (int it = 0; it < ITERS; it++) for (Contact k : contacts) solve(k, dt);
  for (Body a : prizes) {
    if (a.asleep) continue;
    a.integrate(dt);
  }
  updateSleep(dt);
}

void collectContacts() {
  contacts.clear();
  int n = prizes.size();
  for (int i = 0; i < n; i++) {
    Body a = prizes.get(i);
    boolean nearClaw = PVector.dist(a.p, crane.head.toWorld(0, 10, 0)) < a.bound + 22;
    if (a.asleep && nearClaw) a.asleep = false;
    if (a.asleep) continue;
    for (float[] s : a.sph) {
      PVector sc = a.sphereCenter(s);
      float r = s[3];
      wallContacts(a, sc, r);
      for (OBB o : statics) sphereBox(a, null, sc, r, o);
      if (nearClaw) for (OBB o : crane.boxes) sphereBox(a, null, sc, r, o);
    }
    for (int j = 0; j < n; j++) {
      if (j == i) continue;
      Body b = prizes.get(j);
      if (!b.asleep && j < i) continue;  // 起きている同士は 1 回だけ
      if (PVector.dist(a.p, b.p) > a.bound + b.bound) continue;
      for (float[] s : a.sph) {
        PVector sa = a.sphereCenter(s);
        for (float[] t : b.sph) {
          PVector sb = b.sphereCenter(t);
          PVector dv = PVector.sub(sa, sb);
          float d = dv.mag(), rr = s[3] + t[3];
          if (d >= rr || d < 1e-5) continue;
          Contact k = new Contact();
          k.a = a;
          k.b = b.asleep ? null : b;
          k.owner = OWNER_STATIC;
          k.n = dv.div(d);
          k.pen = rr - d;
          k.c = PVector.add(sb, PVector.mult(k.n, t[3] - k.pen / 2));
          k.mu = MU_PRIZE;
          contacts.add(k);
          // 眠っている相手に強くぶつかったら起こす
          if (b.asleep && a.v.mag() > 25) b.asleep = false;
        }
      }
    }
  }
}

void wallContacts(Body a, PVector sc, float r) {
  float[][] planes;
  if (sc.y > 0.5 && insideHole(sc.x, sc.z)) {
    // 取り出し口の穴の中：穴の 4 つの壁
    planes = new float[][] {{1, 0, -HOLE_X0}, {-1, 0, HOLE_X1}, {0, 1, -HOLE_Z0}, {0, -1, HOLE_Z1}};
  } else {
    planes = new float[][] {{1, 0, WALL_X}, {-1, 0, WALL_X}, {0, 1, WALL_Z}, {0, -1, WALL_Z}};
  }
  for (float[] pl : planes) {
    // 平面 nx*x + nz*z + d >= r
    float dist = pl[0] * sc.x + pl[1] * sc.z + pl[2];
    if (dist >= r) continue;
    Contact k = new Contact();
    k.a = a;
    k.owner = OWNER_STATIC;
    k.n = new PVector(pl[0], 0, pl[1]);
    k.pen = r - dist;
    k.c = PVector.sub(sc, PVector.mult(k.n, dist));
    k.mu = MU_WALL;
    contacts.add(k);
  }
}

boolean insideHole(float x, float z) {
  return x > HOLE_X0 && x < HOLE_X1 && z > HOLE_Z0 && z < HOLE_Z1;
}

// 球と直方体：直方体の座標に直して、いちばん近い点を求める
void sphereBox(Body a, Body b, PVector sc, float r, OBB o) {
  PVector rel = PVector.sub(sc, o.c);
  float[] l = {rel.dot(o.ax[0]), rel.dot(o.ax[1]), rel.dot(o.ax[2])};
  float[] q = new float[3];
  boolean inside = true;
  for (int i = 0; i < 3; i++) {
    q[i] = constrain(l[i], -o.h[i], o.h[i]);
    if (abs(l[i]) > o.h[i]) inside = false;
  }
  PVector n;
  float pen;
  PVector cp;
  if (!inside) {
    PVector dl = new PVector(l[0] - q[0], l[1] - q[1], l[2] - q[2]);
    float d = dl.mag();
    if (d >= r || d < 1e-6) return;
    n = PVector.mult(o.ax[0], dl.x / d).add(PVector.mult(o.ax[1], dl.y / d)).add(PVector.mult(o.ax[2], dl.z / d));
    pen = r - d;
    cp = PVector.sub(sc, PVector.mult(n, d));
  } else {
    int best = 0;
    float bestGap = 1e9;
    for (int i = 0; i < 3; i++) {
      float gap = o.h[i] - abs(l[i]);
      if (gap < bestGap) { bestGap = gap; best = i; }
    }
    n = PVector.mult(o.ax[best], l[best] >= 0 ? 1 : -1);
    pen = r + bestGap;
    cp = PVector.sub(sc, PVector.mult(n, r - pen / 2));
  }
  Contact k = new Contact();
  k.a = a;
  k.owner = o.owner;
  k.n = n;
  k.pen = pen;
  k.c = cp;
  k.mu = o.mu;
  contacts.add(k);
}

// 相手（景品・アーム・頭）の、点 q での速度
PVector otherVel(Contact k, PVector q) {
  if (k.b != null) return k.b.velAt(q);
  if (k.owner == OWNER_STATIC) return new PVector();
  PVector v = crane.headVel();
  if (k.owner == OWNER_HEAD) return v;
  return v.add(armJ(k.owner, q).mult(crane.om[k.owner]));
}

// アーム k が 1 rad/s で開くときの、点 q の速度
PVector armJ(int k, PVector q) {
  return crane.armAxis(k).cross(PVector.sub(q, crane.hinge(k)));
}

// 方向 dir に 1 の撃力を加えたときの、相対速度の変化（の逆数が実効質量）
float invMassAlong(Contact k, PVector dir) {
  float s = k.a.invM + k.a.invI * PVector.sub(k.c, k.a.p).cross(dir).magSq();
  if (k.b != null) s += k.b.invM + k.b.invI * PVector.sub(k.c, k.b.p).cross(dir).magSq();
  if (k.owner == 0 || k.owner == 1) {
    float jd = armJ(k.owner, k.c).dot(dir);
    s += jd * jd / (2 * ARM_I);  // 左右のアームはつながっているので、慣性は 2 本ぶん
  }
  if (k.owner >= 0) {
    s += (dir.x * dir.x + dir.z * dir.z) / CLAW_M;   // 爪の頭の揺れ（水平）
    if (crane.slack) s += dir.y * dir.y / CLAW_M;  // ワイヤがゆるんでいるときは上下にも動く
  }
  return s;
}

// 景品 a に撃力 P、相手に -P
void applyPair(Contact k, PVector P) {
  k.a.applyImpulse(k.c, P);
  if (k.b != null) k.b.applyImpulse(k.c, PVector.mult(P, -1));
  if (k.owner >= 0) {
    if (k.owner < 2) {
      float dom = armJ(k.owner, k.c).dot(P) / (2 * ARM_I);
      crane.om[0] -= dom;
      crane.om[1] -= dom;
    }
    crane.vd.x -= P.x / CLAW_M;
    crane.vd.z -= P.z / CLAW_M;
    if (crane.slack) crane.vlen = max(0, crane.vlen - P.y / CLAW_M);
    // 景品を下へ押した分だけ、爪は上へ押し返される
    if (k.owner == OWNER_HEAD) crane.pushHead += P.y;
    else crane.pushArm += P.y;
  }
}

void solve(Contact k, float dt) {
  PVector vrel = PVector.sub(k.a.velAt(k.c), otherVel(k, k.c));
  float vn = vrel.dot(k.n);
  float bias = min(0.25 / dt * max(k.pen - 0.05, 0), 80);
  float lam = (bias - vn) / invMassAlong(k, k.n);
  float old = k.jn;
  k.jn = max(old + lam, 0);
  lam = k.jn - old;
  applyPair(k, PVector.mult(k.n, lam));
  // 摩擦：接線方向の速度を止める向きに、合計 mu × 法線の撃力まで
  vrel = PVector.sub(k.a.velAt(k.c), otherVel(k, k.c));
  PVector vt = PVector.sub(vrel, PVector.mult(k.n, vrel.dot(k.n)));
  float vtm = vt.mag();
  if (vtm < 1e-5) return;
  PVector t = PVector.div(vt, vtm);
  float lt = -vtm / invMassAlong(k, t);
  PVector nj = PVector.add(k.jt, PVector.mult(t, lt));
  float maxF = k.mu * k.jn;
  if (nj.mag() > maxF) nj.setMag(maxF);
  PVector dj = PVector.sub(nj, k.jt);
  k.jt = nj;
  applyPair(k, dj);
}

// ほとんど動かない景品は眠らせて、計算を省く（ぬいぐるみは止まりやすい）
void updateSleep(float dt) {
  for (Body a : prizes) {
    if (a.asleep) continue;
    if (a.v.mag() < 3 && a.w.mag() < 0.6) a.still += dt;
    else a.still = 0;
    if (a.still > 0.5) {
      a.asleep = true;
      a.v.set(0, 0, 0);
      a.w.set(0, 0, 0);
    }
  }
}

// 起こす：まわりの景品も一緒に（つかむ・放す・落ちたとき）
void wakeAll() {
  for (Body a : prizes) {
    a.asleep = false;
    a.still = 0;
  }
}
