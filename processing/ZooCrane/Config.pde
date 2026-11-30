// ============================================================
// Config：寸法と色（単位はだいたい cm。Y は下向き、景品を置く床が y = 0、正面は +z）
// ============================================================

final int WIN_W = 1600, WIN_H = 900;

// 筐体の中（ガラスの内側）
final float IN_W = 30;     // 幅の半分
final float IN_D = 25;     // 奥行きの半分
final float IN_H = 72;     // 床から天井まで
final float BASE_H = 34;   // 台座の高さ
final float OUT_W = 34.5, OUT_D = 29.5;  // 外側（柱の外）の半分

// 取り出し口（左手前）
final float HOLE_X0 = -IN_W, HOLE_X1 = -9, HOLE_Z0 = 4, HOLE_Z1 = IN_D;
final float GUARD_H = 10;  // 取り出し口のまわりの透明な板の高さ

// クレーン
final float RAIL_Y = -70;  // レールの高さ

// 色
final int COL_BASE = #F28C38;    // 台座（オレンジ）
final int COL_FRAME = #2F5D7C;   // 柱・枠（紺）
final int COL_HEADER = #FFFFFF;  // 上の看板
final int COL_FLOOR = #A9D46F;   // 中の床（芝）
final int COL_BACK = #EAF4F2;    // 奥の板
final int COL_HILL = #CBE7A0;    // 奥の板の丘
final int COL_PIT = #24324A;     // 穴の中
final int COL_CLAW = #F2C230;    // クレーン（黄）
final int COL_CLAW_DARK = #D39A1C;
final int COL_PAD = #3A3A44;     // 爪のゴム
final int COL_ROOM = #D9EEF6;    // 部屋の背景
final int COL_GROUND = #C3DDE7;  // 部屋の床
final int COL_GLASS = #DDF3FF;
final int COL_BTN_RIGHT = #E8483A, COL_BTN_BACK = #3A7BD5;
