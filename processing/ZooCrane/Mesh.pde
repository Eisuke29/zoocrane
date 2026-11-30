// ============================================================
// Mesh：頂点リスト＋面リスト（第2回B）で形を持ち、beginShape(TRIANGLES) と vertex() で描く
//   面ごとに色を持つ。法線は面ごと（(b−a)×(c−a)）なので、面が見えるローポリになる
//   最初の 1 回だけ createShape() の中で vertex() を呼んで組み立てて保存し、以後は shape() で描き直す
// ============================================================

class Mesh {
  ArrayList<PVector> verts = new ArrayList<PVector>();  // 頂点リスト
  ArrayList<int[]> faces = new ArrayList<int[]>();      // 面リスト（頂点番号 3 つ。回り順で表が決まる）
  ArrayList<Integer> colors = new ArrayList<Integer>(); // 面の色
  PShape baked;

  int addVertex(float x, float y, float z) {
    verts.add(new PVector(x, y, z));
    return verts.size() - 1;
  }

  void addFace(int a, int b, int c, int col) {
    faces.add(new int[] {a, b, c});
    colors.add(col);
    baked = null;
  }

  // 内側の点 in から見て表が外を向くように、回り順をそろえて面を足す
  void addFaceOut(int a, int b, int c, PVector in, int col) {
    PVector n = normalOf(a, b, c);
    PVector m = PVector.add(PVector.add(verts.get(a), verts.get(b)), verts.get(c)).div(3).sub(in);
    if (n.dot(m) < 0) addFace(a, c, b, col);
    else addFace(a, b, c, col);
  }

  PVector normalOf(int a, int b, int c) {
    PVector pa = verts.get(a);
    PVector n = PVector.sub(verts.get(b), pa).cross(PVector.sub(verts.get(c), pa));
    return n.normalize();
  }

  // 別の形を、行列 M で動かしてから足す（部品をまとめて 1 つの形にする）
  Mesh add(Mesh o, PMatrix3D M) {
    int offset = verts.size();
    for (PVector p : o.verts) verts.add(M.mult(p, null));
    for (int i = 0; i < o.faces.size(); i++) {
      int[] f = o.faces.get(i);
      addFace(f[0] + offset, f[1] + offset, f[2] + offset, o.colors.get(i));
    }
    return this;
  }

  Mesh add(Mesh o) {
    return add(o, new PMatrix3D());
  }

  // 1 つの面を vertex() で描く
  void emit(PShape s, int i) {
    int[] f = faces.get(i);
    PVector n = normalOf(f[0], f[1], f[2]);
    s.fill(colors.get(i));
    s.normal(n.x, n.y, n.z);
    for (int k : f) {
      PVector p = verts.get(k);
      s.vertex(p.x, p.y, p.z);
    }
  }

  void bake() {
    baked = createShape();
    baked.beginShape(TRIANGLES);
    baked.noStroke();
    for (int i = 0; i < faces.size(); i++) emit(baked, i);
    baked.endShape();
  }

  void draw() {
    if (baked == null) bake();
    shape(baked);
  }

  int triangleCount() {
    return faces.size();
  }
}

// ------------------------------------------------------------
// 基本の形（どれも中心が原点）
// ------------------------------------------------------------

// 楕円体：正二十面体を level 回分割した球を、軸ごとに rx, ry, rz 倍する
Mesh ellipsoid(float rx, float ry, float rz, int level, int col) {
  Mesh m = new Mesh();
  ArrayList<PVector> v = icoVerts(level);
  for (PVector p : v) m.addVertex(p.x * rx, p.y * ry, p.z * rz);
  PVector in = new PVector();
  for (int[] f : icoFaces(level)) m.addFaceOut(f[0], f[1], f[2], in, col);
  return m;
}

Mesh ball(float r, int col) {
  return ellipsoid(r, r, r, 1, col);
}

// 直方体（幅 w・高さ h・奥行き d）
Mesh boxMesh(float w, float h, float d, int col) {
  Mesh m = new Mesh();
  for (int i = 0; i < 8; i++) {
    m.addVertex((i & 1) == 0 ? -w / 2 : w / 2, (i & 2) == 0 ? -h / 2 : h / 2, (i & 4) == 0 ? -d / 2 : d / 2);
  }
  int[][] q = {{0, 1, 3, 2}, {4, 5, 7, 6}, {0, 1, 5, 4}, {2, 3, 7, 6}, {0, 2, 6, 4}, {1, 3, 7, 5}};
  PVector in = new PVector();
  for (int[] f : q) {
    m.addFaceOut(f[0], f[1], f[2], in, col);
    m.addFaceOut(f[0], f[2], f[3], in, col);
  }
  return m;
}

// 角柱・円錐台・円錐（y 軸まわり。下の半径 rb、上の半径 rt、高さ h、n 角形）
// 第2回A の円柱と同じく、i 番目と i+1 番目の角度の点で側面の四角形を張る
Mesh frustum(float rb, float rt, float h, int n, int col) {
  Mesh m = new Mesh();
  PVector in = new PVector();
  int bc = m.addVertex(0, h / 2, 0), tc = m.addVertex(0, -h / 2, 0);
  int[] b = new int[n], t = new int[n];
  for (int i = 0; i < n; i++) {
    float a = TWO_PI * i / n;
    b[i] = rb > 0 ? m.addVertex(rb * cos(a), h / 2, rb * sin(a)) : bc;
    t[i] = rt > 0 ? m.addVertex(rt * cos(a), -h / 2, rt * sin(a)) : tc;
  }
  for (int i = 0; i < n; i++) {
    int j = (i + 1) % n;
    if (rb > 0 && rt > 0) {
      m.addFaceOut(b[i], b[j], t[j], in, col);
      m.addFaceOut(b[i], t[j], t[i], in, col);
    } else if (rt > 0) {
      m.addFaceOut(bc, t[j], t[i], in, col);
    } else {
      m.addFaceOut(b[i], b[j], tc, in, col);
    }
    if (rb > 0) m.addFaceOut(bc, b[i], b[j], in, col);
    if (rt > 0) m.addFaceOut(tc, t[i], t[j], in, col);
  }
  return m;
}

// トーラス（y 軸まわりの輪。R：輪の半径、r：管の半径）
Mesh torus(float R, float r, int n, int k, int col) {
  Mesh m = new Mesh();
  int[][] id = new int[n][k];
  for (int i = 0; i < n; i++) {
    float a = TWO_PI * i / n;
    for (int j = 0; j < k; j++) {
      float b = TWO_PI * j / k;
      id[i][j] = m.addVertex((R + r * cos(b)) * cos(a), -r * sin(b), (R + r * cos(b)) * sin(a));
    }
  }
  for (int i = 0; i < n; i++) {
    int i2 = (i + 1) % n;
    float am = TWO_PI * (i + 0.5) / n;
    PVector in = new PVector(R * cos(am), 0, R * sin(am));  // 管の中心
    for (int j = 0; j < k; j++) {
      int j2 = (j + 1) % k;
      m.addFaceOut(id[i][j], id[i2][j], id[i2][j2], in, col);
      m.addFaceOut(id[i][j], id[i2][j2], id[i][j2], in, col);
    }
  }
  return m;
}

// ------------------------------------------------------------
// 行列を作る小道具：translate → rotateY → rotateX → rotateZ の順
// ------------------------------------------------------------
PMatrix3D at(float x, float y, float z) {
  PMatrix3D M = new PMatrix3D();
  M.translate(x, y, z);
  return M;
}

PMatrix3D at(float x, float y, float z, float rx, float ry, float rz) {
  PMatrix3D M = at(x, y, z);
  M.rotateY(ry);
  M.rotateX(rx);
  M.rotateZ(rz);
  return M;
}

// ------------------------------------------------------------
// 正二十面体と、その分割（辺の中点を球の上に押し出す）
// ------------------------------------------------------------
ArrayList<ArrayList<PVector>> icoV = new ArrayList<ArrayList<PVector>>();
ArrayList<ArrayList<int[]>> icoF = new ArrayList<ArrayList<int[]>>();

ArrayList<PVector> icoVerts(int level) {
  buildIco(level);
  return icoV.get(level);
}

ArrayList<int[]> icoFaces(int level) {
  buildIco(level);
  return icoF.get(level);
}

void buildIco(int level) {
  if (icoV.isEmpty()) {
    float t = (1 + sqrt(5)) / 2;
    float[][] pv = {{-1, t, 0}, {1, t, 0}, {-1, -t, 0}, {1, -t, 0}, {0, -1, t}, {0, 1, t}, {0, -1, -t}, {0, 1, -t}, {t, 0, -1}, {t, 0, 1}, {-t, 0, -1}, {-t, 0, 1}};
    int[][] pf = {{0, 11, 5}, {0, 5, 1}, {0, 1, 7}, {0, 7, 10}, {0, 10, 11}, {1, 5, 9}, {5, 11, 4}, {11, 10, 2}, {10, 7, 6}, {7, 1, 8},
      {3, 9, 4}, {3, 4, 2}, {3, 2, 6}, {3, 6, 8}, {3, 8, 9}, {4, 9, 5}, {2, 4, 11}, {6, 2, 10}, {8, 6, 7}, {9, 8, 1}};
    ArrayList<PVector> v = new ArrayList<PVector>();
    ArrayList<int[]> f = new ArrayList<int[]>();
    for (float[] p : pv) v.add(new PVector(p[0], p[1], p[2]).normalize());
    for (int[] q : pf) f.add(q);
    icoV.add(v);
    icoF.add(f);
  }
  while (icoV.size() <= level) {
    ArrayList<PVector> v = new ArrayList<PVector>(icoV.get(icoV.size() - 1));
    ArrayList<int[]> f = new ArrayList<int[]>();
    HashMap<Long, Integer> mid = new HashMap<Long, Integer>();
    for (int[] q : icoF.get(icoF.size() - 1)) {
      int a = midpoint(v, mid, q[0], q[1]), b = midpoint(v, mid, q[1], q[2]), c = midpoint(v, mid, q[2], q[0]);
      f.add(new int[] {q[0], a, c});
      f.add(new int[] {q[1], b, a});
      f.add(new int[] {q[2], c, b});
      f.add(new int[] {a, b, c});
    }
    icoV.add(v);
    icoF.add(f);
  }
}

int midpoint(ArrayList<PVector> v, HashMap<Long, Integer> mid, int i, int j) {
  long key = (long) min(i, j) * 1000000 + max(i, j);
  Integer k = mid.get(key);
  if (k != null) return k;
  v.add(PVector.add(v.get(i), v.get(j)).normalize());
  mid.put(key, v.size() - 1);
  return v.size() - 1;
}
