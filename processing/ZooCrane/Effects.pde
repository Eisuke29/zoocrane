// ============================================================
// Effects：GET のときの紙ふぶき（取り出し口から上へ吹き出す）
//   紙は全部まとめて 1 つの beginShape(QUADS) の中で、1 枚につき 4 つの vertex で描く
// ============================================================

class Effects {
  ArrayList<float[]> bits = new ArrayList<float[]>();  // x, y, z, vx, vy, vz, 角度, 回る速さ, 色, 残り時間
  int[] cols = {#F6CE3A, #F28C38, #E8483A, #3A7BD5, #6BBF59, #F4A9B8, #FFFFFF};

  void burst() {
    for (int i = 0; i < 120; i++) {
      bits.add(new float[] {random(HOLE_X0 + 3, HOLE_X1 - 3), -4, random(HOLE_Z0 + 3, HOLE_Z1 - 3),
        random(-25, 35), random(-110, -60), random(-30, 15), random(TWO_PI), random(-8, 8), cols[int(random(cols.length))], random(2, 3.2)});
    }
  }

  void update(float dt) {
    for (int i = bits.size() - 1; i >= 0; i--) {
      float[] b = bits.get(i);
      b[4] += 120 * dt;                 // 重力（紙なので弱く）
      b[3] *= 1 - 1.5 * dt;
      b[4] *= 1 - 1.5 * dt;
      b[5] *= 1 - 1.5 * dt;
      b[0] += b[3] * dt;
      b[1] += b[4] * dt;
      b[2] += b[5] * dt;
      b[6] += b[7] * dt;
      b[9] -= dt;
      if (b[9] <= 0) bits.remove(i);
    }
  }

  void draw() {
    if (bits.isEmpty()) return;
    noStroke();
    beginShape(QUADS);
    for (float[] b : bits) {
      fill((int) b[8]);
      float c = cos(b[6]) * 0.7, s = sin(b[6]) * 0.7;
      float tilt = 0.5 * sin(b[6] * 1.7);
      normal(0, 0, 1);
      vertex(b[0] - c, b[1] - s, b[2] - tilt);
      vertex(b[0] + s, b[1] - c, b[2] + tilt);
      vertex(b[0] + c, b[1] + s, b[2] + tilt);
      vertex(b[0] - s, b[1] + c, b[2] - tilt);
    }
    endShape();
  }
}
