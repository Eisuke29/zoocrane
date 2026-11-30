// ============================================================
// Prize：景品 1 個（どうぶつの節の木＋剛体の状態）
//   剛体の位置 p は重心。描くときは「p へ移動 × 回転 R × 重心のずれを戻す」を胴の節の local にする
//   胴の子の節（頭・耳・羽）は、揺れに合わせて少し動かす
// ============================================================

ArrayList<Prize> prizes = new ArrayList<Prize>();
final float SOFT = 0.88;

class Prize extends Body {
  Kind kind;
  Node node;
  PVector com = new PVector();  // 胴の座標系での重心
  boolean counted;              // GET を数えたか
  float wobble = random(TWO_PI);

  Prize(Kind kind) {
    this.kind = kind;
    node = kind.instantiate();
    // 重心：球の体積（r³）の重みつき平均
    float wsum = 0;
    for (float[] s : kind.spheres) {
      float wgt = s[3] * s[3] * s[3];
      com.add(s[0] * wgt, s[1] * wgt, s[2] * wgt);
      wsum += wgt;
    }
    com.div(wsum);
    m = kind.mass;
    float I = 0;
    for (float[] s : kind.spheres) {
      float mi = m * s[3] * s[3] * s[3] / wsum;
      // ぬいぐるみはやわらかいので、当たり判定の球は見た目より少し小さくする（爪の先が少しめり込める）
      float[] rel = {s[0] - com.x, s[1] - com.y, s[2] - com.z, s[3] * SOFT};
      sph.add(rel);
      I += mi * (0.4 * s[3] * s[3] + 0.67 * (rel[0] * rel[0] + rel[1] * rel[1] + rel[2] * rel[2]));
      bound = max(bound, sqrt(rel[0] * rel[0] + rel[1] * rel[1] + rel[2] * rel[2]) + s[3]);
    }
    invM = 1 / m;
    invI = 1 / I;
  }

  void syncNode() {
    PMatrix3D M = new PMatrix3D(R[0], R[1], R[2], p.x, R[3], R[4], R[5], p.y, R[6], R[7], R[8], p.z, 0, 0, 0, 1);
    M.translate(-com.x, -com.y, -com.z);
    node.local.set(M);
    // 頭・耳・羽：動いている間だけ、速さに応じて少しゆれる
    float sway = asleep ? 0 : constrain((v.mag() + w.mag() * 4) / 60, 0, 1);
    wobble += 0.25 * sway;
    for (Node c : node.kids) {
      if (c.name.equals("head")) {
        c.rotate(0.12 * sway * sin(wobble), 0, 0.1 * sway * cos(wobble * 0.7));
        for (Node e : c.kids) e.rotate(0, 0, (e.name.endsWith("L") ? 1 : -1) * 0.3 * sway * sin(wobble * 1.3));
      } else if (c.name.startsWith("wing")) {
        c.rotate(0, 0, (c.name.endsWith("L") ? 1 : -1) * 0.5 * sway * abs(sin(wobble)));
      }
    }
  }

  void draw() {
    syncNode();
    node.draw();
  }
}
