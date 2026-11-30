// ============================================================
// Game：1 プレイの流れ（状態機械）と、毎フレームの物理の進め方
//   → を押している間 右へ → 離す → ↑ を押している間 奥へ → 離す → 開いて下りる
//   → 景品に当たるか床で止まる → 閉じる → 持ち上げる → 取り出し口の上へ戻る → 開いて放す
// ============================================================

final int ST_TOSS = 0, ST_READY = 1, ST_MOVE_X = 2, ST_WAIT_Z = 3, ST_MOVE_Z = 4, ST_OPEN = 5,
  ST_DESCEND = 6, ST_CLOSE = 7, ST_LIFT = 8, ST_RETURN = 9, ST_RELEASE = 10, ST_SHUT = 11, ST_OVER = 12;
final int N_PRIZES = 18, CREDITS = 10;
final float P_OPEN = 20000;
final float P_CLOSE = 7000;  // 閉じる力
final float P_HOLD = 4300;   // 持ち上げてからの力（本物のように、持ち上げると少し弱くなる）

class Game {
  int state = ST_TOSS;
  float timer;
  int credits = CREDITS, score;
  boolean holdRight, holdUp;
  int tossed;
  float headForce, armForce;  // 下降中に景品から押し返される力（なめらかにした値）
  ArrayList<String> got = new ArrayList<String>();
  String message = "";
  float messageT, flapT;

  void reset() {
    prizes.clear();
    crane = new Crane();
    state = ST_TOSS;
    timer = 0;
    tossed = 0;
    credits = CREDITS;
    score = 0;
    got.clear();
    message = "";
  }

  void setState(int s) {
    state = s;
    timer = 0;
    if (autotest != null) autotest.onState(s);
  }

  // 1 フレーム：SUBSTEPS 回に分けて、操作 → クレーン → 物理 → GET の判定
  void update(float frameDt) {
    float dt = frameDt / SUBSTEPS;
    for (int i = 0; i < SUBSTEPS; i++) {
      control(dt);
      crane.step(dt);
      physicsStep(dt);
      headForce = lerp(headForce, crane.pushHead / dt, 0.15);
      armForce = lerp(armForce, crane.pushArm / dt, 0.15);
      checkGet();
    }
    messageT -= frameDt;
    flapT = max(0, flapT - frameDt);
    cabinet.btnRight.pose(0, state == ST_MOVE_X && holdRight ? 0.7 : 0, 0, 0, 0, 0, 1);
    cabinet.btnBack.pose(0, state == ST_MOVE_Z && holdUp ? 0.7 : 0, 0, 0, 0, 0, 1);
    cabinet.flap.rotate(0.9 * sin(PI * flapT / 1.2), 0, 0);
  }

  void control(float dt) {
    timer += dt;
    float wantX = 0, wantZ = 0;
    crane.slack = state == ST_CLOSE;
    if (!crane.slack) crane.vlen = 0;
    switch (state) {
    case ST_TOSS:
      if (tossed < N_PRIZES && timer > tossed * 0.12) toss();
      if (tossed >= N_PRIZES && timer > N_PRIZES * 0.12 + 2.5) setState(ST_READY);
      break;
    case ST_READY:
      crane.aim = ARM_CLOSED;
      crane.power = P_OPEN;
      if (holdRight && credits > 0) setState(ST_MOVE_X);
      break;
    case ST_MOVE_X:
      // 離したら、もう右へは動かせない（止まるまで少し進む）
      if (!holdRight) setState(ST_WAIT_Z);
      else if (crane.x < WALL_X - 7) wantX = GANTRY_V;
      break;
    case ST_WAIT_Z:
      if (holdUp) setState(ST_MOVE_Z);
      break;
    case ST_MOVE_Z:
      if (!holdUp) setState(ST_OPEN);
      else if (crane.z > -WALL_Z + 7) wantZ = -GANTRY_V;
      break;
    case ST_OPEN:
      crane.aim = ARM_OPEN_MAX;
      crane.power = P_OPEN;
      if (timer > 0.8 && abs(crane.vz) < 0.5 && abs(crane.vx) < 0.5) {
        setState(ST_DESCEND);
        headForce = armForce = 0;
      }
      break;
    case ST_DESCEND:
      crane.vlen = CABLE_DOWN;
      // 頭が景品に乗るか、アームが強く押し返される（ワイヤがゆるむ）か、爪の先が床に着いたら止まる
      // アームが少し当たっただけでは止まらない：アームは景品を押しのけて、すき間に入っていく
      if ((timer > 0.3 && (headForce > CLAW_M * G * 0.5 || armForce > CLAW_M * G * 3.5)) || crane.tipBottom() > -0.4 || crane.len >= LEN_MAX) {
        crane.vlen = 0;
        setState(ST_CLOSE);
        crane.slack = true;
      }
      break;
    case ST_CLOSE:
      // ワイヤはゆるんだまま：閉じながら、爪は自分の重さで景品のすき間に沈んでいく
      crane.aim = ARM_CLOSED;
      crane.power = P_CLOSE;
      if (timer > 1.2) setState(ST_LIFT);
      break;
    case ST_LIFT:
      crane.power = P_HOLD;
      crane.vlen = -CABLE_UP;
      if (crane.len <= LEN_REST) {
        crane.vlen = 0;
        setState(ST_RETURN);
      }
      break;
    case ST_RETURN:
      PVector to = new PVector(HOME_X - crane.x, 0, HOME_Z - crane.z);
      float dist = to.mag();
      if (dist < 0.3 && crane.vx * crane.vx + crane.vz * crane.vz < 1) setState(ST_RELEASE);
      else {
        float sp = min(GANTRY_V, sqrt(2 * GANTRY_A * dist) * 0.9);
        to.setMag(sp);
        wantX = to.x;
        wantZ = to.z;
      }
      break;
    case ST_RELEASE:
      crane.aim = ARM_OPEN_MAX;
      crane.power = P_OPEN;
      if (timer > 1.6) setState(ST_SHUT);
      break;
    case ST_SHUT:
      crane.aim = ARM_CLOSED;
      if (timer > 0.9) {
        credits--;
        setState(credits > 0 ? ST_READY : ST_OVER);
      }
      break;
    }
    // 台車：めざす速度へ、加速度の上限つきで近づける（＝動き出しと止まりに「あそび」）
    float nvx = crane.vx + constrain(wantX - crane.vx, -GANTRY_A * dt, GANTRY_A * dt);
    float nvz = crane.vz + constrain(wantZ - crane.vz, -GANTRY_A * dt, GANTRY_A * dt);
    crane.ax = (nvx - crane.vx) / dt;
    crane.az = (nvz - crane.vz) / dt;
    crane.vx = nvx;
    crane.vz = nvz;
    if (crane.x > WALL_X - 6 && crane.vx > 0) crane.vx = 0;
    if (crane.z < -WALL_Z + 6 && crane.vz < 0) crane.vz = 0;
  }

  // どうぶつを 1 個、上から放り込む（向きはばらばら）
  void toss() {
    Prize p = new Prize(KINDS[tossed % KINDS.length]);
    float x, z;
    do {
      x = random(-WALL_X + 5, WALL_X - 5);
      z = random(-WALL_Z + 5, WALL_Z - 5);
    } while (x < HOLE_X1 + 6 && z > HOLE_Z0 - 6);
    p.p.set(x, -40 - random(16), z);
    p.setRandomRotation();
    p.v.set(random(-8, 8), random(0, 20), random(-8, 8));
    p.w.set(random(-3, 3), random(-3, 3), random(-3, 3));
    prizes.add(p);
    tossed++;
  }

  void checkGet() {
    for (int i = prizes.size() - 1; i >= 0; i--) {
      Prize p = prizes.get(i);
      if (state == ST_TOSS && p.p.y > 4 && insideHole(p.p.x, p.p.z)) {
        // 入れている途中で穴に落ちたものは、もう一度上から入れ直す
        p.p.set(random(0, WALL_X - 5), -40, random(-WALL_Z + 5, 0));
        p.v.set(0, 0, 0);
        continue;
      }
      if (!p.counted && p.p.y > 4 && insideHole(p.p.x, p.p.z)) {
        p.counted = true;
        score++;
        got.add(p.kind.jp);
        message = p.kind.jp + " GET!";
        messageT = 3;
        flapT = 1.2;
        effects.burst();
        if (autotest != null) autotest.onGet(p.kind.jp);
      }
      if (p.p.y > 26) {
        prizes.remove(i);
        wakeAll();
      }
    }
  }

  String stepName() {
    switch (state) {
    case ST_TOSS: return "どうぶつを入れています…";
    case ST_READY: return credits > 0 ? "→ を押している間、右へ動きます" : "";
    case ST_MOVE_X: return "右へ…";
    case ST_WAIT_Z: return "↑ を押している間、奥へ動きます";
    case ST_MOVE_Z: return "奥へ…";
    case ST_OPEN: case ST_DESCEND: return "下りています…";
    case ST_CLOSE: return "つかむ…";
    case ST_LIFT: case ST_RETURN: return "運んでいます…";
    case ST_RELEASE: case ST_SHUT: return "はなす…";
    default: return "おしまい  R でもう一度";
    }
  }
}
