// ============================================================
// Autotest：自動テスト（スケッチのフォルダに autotest.txt があるときだけ）
//   どうぶつが積もるのを待ち、上のほうにいるどうぶつを狙って PLAYS 回プレイする
//   autotest.txt に lab と書くと、どうぶつを 1 体ずつ床に置いてつかむ実験になる
//   → / ↑ を押す長さは「止まるまでに進む距離」を見越して決める
//   各段階の画面を autotest/ に保存し、結果をコンソールに出して終了する。提出物には autotest.txt を含めない
// ============================================================

class Autotest {
  final int PLAYS = 6;
  int play = 0, phase = 0;
  float tx, tz;
  String pending;
  String targetName = "";
  Prize target;
  boolean lab;  // つかみの実験：どうぶつを 1 体だけ床の真ん中に置いて、真上からつかむ
  int gets = 0;
  int startFrame;

  Autotest() {
    startFrame = frameCount;
    String[] opt = loadStrings(sketchPath("autotest.txt"));
    lab = opt != null && join(opt, " ").contains("lab");
  }

  void before() {
    if (frameCount > 60 * 300) finish("time out");
    if (game.state == ST_READY && phase == 0) {
      if (play == 0) pending = "00_settled";
      if (play >= PLAYS) {
        finish("done");
        return;
      }
      if (lab) labSetup();
      pickTarget();
      game.holdRight = true;
      phase = 1;
    }
    if (phase == 1 && game.state == ST_MOVE_X) {
      float coast = crane.vx * crane.vx / (2 * GANTRY_A);
      if (crane.x + coast >= tx) {
        game.holdRight = false;
        phase = 2;
      }
    }
    if (phase == 2 && game.state == ST_WAIT_Z) {
      game.holdUp = true;
      phase = 3;
    }
    if (phase == 3 && game.state == ST_MOVE_Z) {
      float coast = crane.vz * crane.vz / (2 * GANTRY_A);
      if (crane.z - coast <= tz) {
        game.holdUp = false;
        phase = 4;
      }
    }
  }

  void labSetup() {
    prizes.clear();
    Prize q = new Prize(KINDS[play % KINDS.length]);
    q.p.set(6, -6, -6);
    prizes.add(q);
    for (int i = 0; i < 240; i++) physicsStep(1 / 240.0);
  }

  // 上のほう（y が小さい）にいて、→ と ↑ で届くどうぶつを狙う
  void pickTarget() {
    Prize best = null;
    for (Prize p : prizes) {
      if (p.counted || p.p.x < HOME_X + 3 || p.p.z > HOME_Z - 3 || p.p.x > WALL_X - 8 || p.p.z < -WALL_Z + 8) continue;
      if (best == null || p.p.y < best.p.y) best = p;
    }
    target = best;
    if (best == null) {
      tx = 10;
      tz = -5;
      targetName = "(なし)";
    } else {
      tx = best.p.x;
      tz = best.p.z;
      targetName = best.kind.jp;
    }
    println("play " + (play + 1) + " target " + targetName + " at " + nf(tx, 0, 1) + ", " + nf(tz, 0, 1));
  }

  void onState(int s) {
    String p = "p" + (play + 1) + "_";
    if (s == ST_OPEN) pending = p + "1_aim";
    if (s == ST_LIFT) println("  lift start: arms " + nf(crane.th[0], 0, 2) + " tip " + nf(crane.tipBottom(), 0, 1) + (target != null ? " target y " + nf(target.p.y, 0, 1) + " rel x " + nf(target.p.x - crane.head.toWorld(0, 0, 0).x, 0, 1) + " z " + nf(target.p.z - crane.head.toWorld(0, 0, 0).z, 0, 1) : ""));
    if (s == ST_DESCEND) {
      PVector h = crane.head.toWorld(0, 0, 0);
      println("  descend: crane " + nf(crane.x, 0, 1) + "," + nf(crane.z, 0, 1) + " head " + nf(h.x, 0, 1) + "," + nf(h.z, 0, 1) + " target now " + nf(target.p.x, 0, 1) + "," + nf(target.p.z, 0, 1));
    }
    else if (s == ST_CLOSE) {
      pending = p + "2_bottom";
      println("  stop at len " + nf(crane.len, 0, 1) + " head " + nf(game.headForce, 0, 0) + " arm " + nf(game.armForce, 0, 0) + " tip " + nf(crane.tipBottom(), 0, 1));
    } else if (s == ST_RETURN) {
      pending = p + "3_lifted";
      println("  lifted: arms " + nf(crane.th[0], 0, 2) + " / " + nf(crane.th[1], 0, 2) + " (closed " + ARM_CLOSED + ")" + holding());
    }
    else if (s == ST_RELEASE) {
      pending = p + "4_release";
      println("  at hole:" + holding());
    }
    else if (s == ST_READY || s == ST_OVER) {
      if (play < PLAYS && phase == 4) {
        play++;
        phase = 0;
      }
    }
  }

  String holding() {
    String r = "";
    for (Prize q : prizes) if (q.p.y < -20) r += " holding " + q.kind.jp;
    return r;
  }

  void onGet(String name) {
    gets++;
    pending = "get-" + gets;
    println("  GET " + name);
  }

  long lastNs;
  float sumMs;
  int nMs, slow;

  void after() {
    long now = System.nanoTime();
    if (lastNs > 0) {
      float ms = (now - lastNs) / 1e6;
      if (ms < 100) { sumMs += ms; nMs++; } else slow++;
      if (ms > 25) slow++;
    }
    lastNs = now;
    if (frameCount % 300 == 0) {
      println("  fps " + nf(1000 * nMs / max(sumMs, 1), 0, 1) + " (frames over 25ms: " + slow + ") state " + game.state + " awake " + awakeCount());
      sumMs = 0;
      nMs = 0;
      slow = 0;
    }
    if (pending != null) {
      saveFrame(sketchPath("autotest/" + pending + ".png"));
      pending = null;
    }
  }

  int awakeCount() {
    int n = 0;
    for (Prize p : prizes) if (!p.asleep) n++;
    return n;
  }

  void finish(String why) {
    println("autotest " + why + ": plays " + play + " gets " + gets + " frames " + (frameCount - startFrame));
    exit();
  }
}
