// ============================================================
// Node：階層モデルの「節」（第3回A、第4回D・E）
//   rest  … 親の座標系から見た、関節の置き場所（動かさない部分）
//   local … rest × 関節の動き（回転・移動・拡大）。毎フレーム pose() で作り直す
//   world … 親の world × local。ワールド座標が要るとき（当たり判定・カメラ）に使う
//   描くときは pushMatrix → applyMatrix(local) → 自分と子を描く → popMatrix
// ============================================================

class Node {
  String name;
  Mesh mesh;
  PMatrix3D rest = new PMatrix3D();
  PMatrix3D local = new PMatrix3D();
  PMatrix3D world = new PMatrix3D();
  Node parent;
  ArrayList<Node> kids = new ArrayList<Node>();

  Node(String name, Mesh mesh) {
    this.name = name;
    this.mesh = mesh;
  }

  Node(String name, Mesh mesh, PMatrix3D rest) {
    this(name, mesh);
    this.rest.set(rest);
    this.local.set(rest);
  }

  Node add(Node c) {
    c.parent = this;
    kids.add(c);
    return c;
  }

  // 関節を動かす：rest のあとに 移動 → rotateY → rotateX → rotateZ → 拡大
  void pose(float tx, float ty, float tz, float rx, float ry, float rz, float sy) {
    local.set(rest);
    local.translate(tx, ty, tz);
    local.rotateY(ry);
    local.rotateX(rx);
    local.rotateZ(rz);
    if (sy != 1) local.scale(1, sy, 1);
  }

  void rotate(float rx, float ry, float rz) {
    pose(0, 0, 0, rx, ry, rz, 1);
  }

  void draw() {
    pushMatrix();
    applyMatrix(local);
    if (mesh != null) mesh.draw();
    for (Node c : kids) c.draw();
    popMatrix();
  }

  void updateWorld(PMatrix3D parentWorld) {
    world.set(parentWorld);
    world.apply(local);
    for (Node c : kids) c.updateWorld(world);
  }

  // この節の座標系の点 → ワールド座標（modelX と同じ計算）
  PVector toWorld(float x, float y, float z) {
    return world.mult(new PVector(x, y, z), null);
  }

  Node find(String n) {
    if (name.equals(n)) return this;
    for (Node c : kids) {
      Node r = c.find(n);
      if (r != null) return r;
    }
    return null;
  }

  int triangleCount() {
    int n = mesh != null ? mesh.triangleCount() : 0;
    for (Node c : kids) n += c.triangleCount();
    return n;
  }
}
