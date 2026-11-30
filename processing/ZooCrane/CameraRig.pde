// ============================================================
// CameraRig：カメラの位置・向き・視野角（第3回 camera / perspective）
//   注視点のまわりを、方位角 yaw・仰角 pitch・距離 dist の位置から見る
//   マウスのドラッグで回す。ドラッグしないクリックで次の視点（正面 → 横 → 上）
//   ホイールで視野角を変える（小さくすると望遠＝ズームイン）。Shift＋ホイールで近づく
//   視点を切り替えたときは、目標の値へなめらかに近づける
// ============================================================

final String[] VIEW_JP = {"正面", "横", "上"};

class CameraRig {
  float yaw, pitch, dist, fov;
  PVector target = new PVector();
  float gYaw, gPitch, gDist, gFov;
  PVector gTarget = new PVector();
  int view = 0;

  CameraRig() {
    setView(0);
    yaw = gYaw;
    pitch = gPitch;
    dist = gDist;
    fov = gFov;
    target.set(gTarget);
  }

  void setView(int v) {
    view = v;
    if (v == 0) set(0, 0.2, 100, 46, 0, -36, 3);
    else if (v == 1) set(1.2, 0.22, 92, 46, 0, -28, 0);
    else set(0, 1.05, 74, 58, 0, -4, 0);
  }

  void set(float yw, float pt, float ds, float fv, float tx, float ty, float tz) {
    gYaw = yw;
    gPitch = pt;
    gDist = ds;
    gFov = fv;
    gTarget.set(tx, ty, tz);
  }

  void nextView() {
    setView((view + 1) % VIEW_JP.length);
  }

  void drag(float dx, float dy) {
    gYaw -= dx * 0.006;
    gPitch = constrain(gPitch + dy * 0.005, 0.02, 1.25);
    yaw = gYaw;
    pitch = gPitch;
  }

  void zoom(float e) {
    gFov = constrain(gFov + e * 3, 20, 75);
  }

  void dolly(float e) {
    gDist = constrain(gDist * (1 + e * 0.07), 45, 170);
  }

  void apply() {
    float k = 0.12;
    yaw = lerp(yaw, gYaw, k);
    pitch = lerp(pitch, gPitch, k);
    dist = lerp(dist, gDist, k);
    fov = lerp(fov, gFov, k);
    target.lerp(gTarget, k);
    camOrbit(yaw, pitch, dist, target, fov);
  }
}

void camOrbit(float yaw, float pitch, float dist, PVector target, float fovDeg) {
  perspective(radians(fovDeg), (float) width / height, 1, 5000);
  float ex = target.x + dist * sin(yaw) * cos(pitch);
  float ey = target.y - dist * sin(pitch);
  float ez = target.z + dist * cos(yaw) * cos(pitch);
  camera(ex, ey, ez, target.x, target.y, target.z, 0, 1, 0);
}
