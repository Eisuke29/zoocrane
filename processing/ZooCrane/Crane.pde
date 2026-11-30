// ============================================================
// Crane：門形のクレーンと 2 本アーム
//   木構造（階層モデル）
//   Bridge   translate(x, 0, 0)        左右のレールの上を動く橋
//   └─ Trolley translate(0, 0, z)      橋の上を前後に動く台車
//      └─ Swing rotateZ / rotateX      ワイヤの揺れ（振り子）
//         ├─ Cable scale(1, 長さ, 1)   ワイヤ
//         └─ Head  translate(0, 長さ, 0) 爪の頭
//            ├─ ArmL rotateZ(+開き)    左のアーム（原点 = 蝶番）
//            │  └─ TipL rotateZ(-曲げ) 先の曲がった部分＋ゴム
//            └─ ArmR rotateZ(-開き)
//               └─ TipR rotateZ(+曲げ)
//   動き（「あそび」）
//   ・台車は加速・減速する（ボタンを離しても少し進んで止まる）
//   ・爪の頭は振り子：台車の加速や、景品にぶつかった反動で揺れる
//   ・アームは 1 つの軸で回る物体。モーターの力（パワー）に上限があり、景品に押されると開く
// ============================================================

final float HINGE_X = 2.6, HINGE_Y = 5.0;  // 頭から見た蝶番の位置
final float ARM_L = 13, TIP_L = 5.4, TIP_BEND = 0.85, TIP_W = 8.0;  // TIP_W：爪の先の前後の幅
final float ARM_OPEN_MAX = 0.75, ARM_CLOSED = 0.13;   // 閉じたとき、左右のゴムがちょうど合わさる角度
final float HOME_X = (HOLE_X0 + HOLE_X1) / 2, HOME_Z = (HOLE_Z0 + HOLE_Z1) / 2;  // 取り出し口の真上
final float LEN_REST = 6, LEN_MAX = 46;

// 動きの定数（単位 cm, 秒）
final float GANTRY_V = 15, GANTRY_A = 45;   // 台車の最高速度・加速度
final float CABLE_DOWN = 16, CABLE_UP = 13; // ワイヤを下ろす・巻く速さ
final float CLAW_M = 2.5;                   // 爪の頭の質量（揺れの重さ）
final float ARM_I = 12;                     // アームの慣性モーメント
final float ARM_KP = 60000, ARM_KD = 2500;  // モーターの角度の追いかけ（PD）
final float ARM_SPEED = 1.6;                // アームの開閉の速さ（目標角度の動く速さ, rad/s）

class Crane {
  Node bridge, trolley, swing, cable, head;
  Node[] arm = new Node[2], tip = new Node[2];
  int[] side = {-1, 1};       // 0 = 左, 1 = 右

  // 台車
  float x = HOME_X, z = HOME_Z, vx, vz, ax, az;
  // ワイヤと揺れ（頭の水平のずれ d と、その速さ）
  float len = LEN_REST, vlen;
  PVector d = new PVector(), vd = new PVector();
  // アーム：開きの角度・角速度・モーターの目標・力の上限
  float[] th = {ARM_CLOSED, ARM_CLOSED}, om = new float[2], target = {ARM_CLOSED, ARM_CLOSED};
  float aim = ARM_CLOSED;      // 最終的にめざす角度（target はここへ ARM_SPEED で近づく）
  float power = 20000;
  boolean slack;               // ワイヤがゆるんでいる：爪は自分の重さで沈み、景品に支えられる
  float pushHead, pushArm;     // 景品から上向きに押された量（頭・アーム。下降の停止に使う）

  ArrayList<OBB> boxes = new ArrayList<OBB>();

  Crane() {
    Mesh b = new Mesh();
    b.add(boxMesh(3.6, 2, IN_D * 2 - 1, COL_FRAME));
    for (int s = -1; s <= 1; s += 2) b.add(boxMesh(5, 2.8, 3, #24485F), at(0, 0, s * (IN_D - 1.5)));
    bridge = new Node("bridge", b, at(0, RAIL_Y - 1, 0));

    Mesh t = new Mesh();
    t.add(boxMesh(7, 3.4, 6.4, COL_BASE), at(0, 2.7, 0));
    t.add(boxMesh(3, 1.6, 3, #24485F), at(0, 0.6, 1.4));
    trolley = bridge.add(new Node("trolley", t));
    swing = trolley.add(new Node("swing", null, at(0, 4.4, 0)));
    cable = swing.add(new Node("cable", new Mesh().add(boxMesh(0.3, 1, 0.3, #555A66), at(0, 0.5, 0))));
    head = swing.add(new Node("head", headMesh()));
    for (int k = 0; k < 2; k++) {
      int s = side[k];
      arm[k] = head.add(new Node(k == 0 ? "armL" : "armR", armMesh(), at(s * HINGE_X, HINGE_Y, 0)));
      tip[k] = arm[k].add(new Node(k == 0 ? "tipL" : "tipR", tipMesh(s), at(0, ARM_L, 0, 0, 0, s * TIP_BEND)));
    }
    apply();
  }

  Mesh headMesh() {
    Mesh m = new Mesh();
    m.add(frustum(3.8, 2.4, 4.6, 8, COL_CLAW), at(0, 2.3, 0));
    m.add(frustum(4.0, 4.0, 0.9, 8, COL_CLAW_DARK), at(0, 4.2, 0));
    m.add(frustum(0.8, 0.8, 1.4, 8, COL_CLAW_DARK), at(0, -0.4, 0));       // ワイヤの留め具
    for (int s = -1; s <= 1; s += 2) m.add(boxMesh(1.4, 2.0, 3.2, COL_CLAW_DARK), at(s * HINGE_X, HINGE_Y - 0.4, 0));
    return m;
  }

  // アーム（原点 = 蝶番、下へ伸びる細い板）
  Mesh armMesh() {
    Mesh m = new Mesh();
    m.add(boxMesh(0.7, ARM_L, 2.4, COL_CLAW), at(0, ARM_L / 2, 0));
    m.add(frustum(0.6, 0.6, 3.0, 8, #B8BCC6), at(0, 0, 0, HALF_PI, 0, 0));  // 蝶番の軸
    return m;
  }

  // 先の部分。s = -1（左）なら内側は +x
  Mesh tipMesh(int s) {
    Mesh m = new Mesh();
    m.add(boxMesh(0.7, TIP_L, 2.4, COL_CLAW), at(0, TIP_L / 2, 0));
    m.add(frustum(0.5, 0.5, 2.6, 8, COL_CLAW_DARK), at(0, 0, 0, HALF_PI, 0, 0));
    m.add(boxMesh(0.7, 1.2, TIP_W, COL_CLAW), at(0, TIP_L - 0.6, 0));                      // 先の横に広い板
    m.add(boxMesh(0.4, TIP_L - 0.8, TIP_W, COL_PAD), at(-s * 0.55, TIP_L / 2 + 0.3, 0));  // 内側のゴム
    return m;
  }

  float pendulumL() {
    return len + 7;
  }

  // 位置・ワイヤ・揺れ・アームの角度から、各節の local 行列を作る
  void apply() {
    bridge.pose(x, 0, 0, 0, 0, 0, 1);
    trolley.pose(0, 0, z, 0, 0, 0, 1);
    float L = pendulumL();
    swing.rotate(asin(constrain(d.z / L, -0.9, 0.9)), 0, -asin(constrain(d.x / L, -0.9, 0.9)));
    cable.pose(0, 0, 0, 0, 0, 0, len);
    head.pose(0, len, 0, 0, 0, 0, 1);
    arm[0].rotate(0, 0, th[0]);
    arm[1].rotate(0, 0, -th[1]);
    bridge.updateWorld(new PMatrix3D());
  }

  // 1 サブステップ進める（台車の速度 vx, vz と、ワイヤの速さ vlen は Game が決める）
  void step(float dt) {
    x += vx * dt;
    z += vz * dt;
    if (slack) vlen = max(0, vlen + G * dt * 0.5);  // ワイヤがゆるむと、爪の重さで沈む（巻き上げる向きには動かない）
    len = constrain(len + vlen * dt, LEN_REST, LEN_MAX);
    if (len >= LEN_MAX) vlen = min(vlen, 0);
    // 振り子：d'' = -(g/L) d - 台車の加速度 - 減衰
    float L = pendulumL();
    vd.x += (-G / L * d.x - ax - 1.2 * vd.x) * dt;
    vd.z += (-G / L * d.z - az - 1.2 * vd.z) * dt;
    d.add(PVector.mult(vd, dt));
    d.x = constrain(d.x, -8, 8);
    d.z = constrain(d.z, -8, 8);
    // アーム：左右は歯車でつながっていて、いつも同じ角度で開閉する（本物と同じ）
    // 目標角度を少しずつ動かし、PD のトルクを力の上限で切る
    target[0] += constrain(aim - target[0], -ARM_SPEED * dt, ARM_SPEED * dt);
    float tau = constrain(ARM_KP * (target[0] - th[0]) - ARM_KD * om[0], -power, power);
    om[0] += tau / (2 * ARM_I) * dt;
    th[0] += om[0] * dt;
    if (th[0] < ARM_CLOSED) { th[0] = ARM_CLOSED; om[0] = max(om[0], 0); }
    if (th[0] > ARM_OPEN_MAX) { th[0] = ARM_OPEN_MAX; om[0] = min(om[0], 0); }
    th[1] = th[0];
    om[1] = om[0];
    target[1] = target[0];
    apply();
    // 爪の先は床にめり込まない：床に当たったら、その分だけ爪全体が持ち上がる（先が床をすべりながら閉じる）
    float under = tipBottom() + 0.1;
    if (under > 0) {
      len = max(LEN_REST, len - under);
      vlen = min(vlen, 0);
      apply();
    }
    buildBoxes();
    pushHead = 0;
    pushArm = 0;
  }

  // 当たり判定の直方体（頭・左右のアームの板・先）
  void buildBoxes() {
    boxes.clear();
    boxes.add(obbOf(head, 0, 2.6, 0, 3.4, 2.6, 3.4, OWNER_HEAD, 0.4));
    for (int k = 0; k < 2; k++) {
      boxes.add(obbOf(arm[k], 0, ARM_L / 2, 0, 0.4, ARM_L / 2, 1.25, k, 0.35));
      boxes.add(obbOf(tip[k], -side[k] * 0.2, TIP_L / 2, 0, 0.6, TIP_L / 2, TIP_W / 2, k, MU_PAD));
    }
  }

  // ワールドでの頭の速度（台車＋揺れ＋ワイヤ）
  PVector headVel() {
    return new PVector(vx + vd.x, vlen, vz + vd.z);
  }

  PVector hinge(int k) {
    return arm[k].toWorld(0, 0, 0);
  }

  // アームの回転軸（ワールド）。左は +z まわりに開き、右は -z まわり
  PVector armAxis(int k) {
    PMatrix3D W = head.world;
    return new PVector(W.m02, W.m12, W.m22).mult(side[k] < 0 ? 1 : -1);
  }

  // いちばん下の爪の先の高さ
  float tipBottom() {
    float y = -1e9;
    for (int k = 0; k < 2; k++) y = max(y, tip[k].toWorld(0, TIP_L, 0).y);
    return y;
  }

  void draw() {
    bridge.draw();
  }
}
