# ZooCrane

ローポリのどうぶつをつかむ、2本アームのクレーンゲーム。Processing原版とJavaScript移植版。

[作品を見る](https://eisuke29.github.io/portfolio/work11.html) · [ポートフォリオ](https://eisuke29.github.io/portfolio/)

![ZooCraneの画面](media/cover.jpg)

## 遊び方

→キーを押している間は右へ、↑キーを押している間は奥へ動き、↑を離すとアームが下りてつかみます。左手前の穴へ運べば GET。チャンスは10回。ドラッグで視点を回し、クリックで正面・横・上に切り替えます。Web版は画面の赤・青のボタンでも操作できます。

CG基礎の課題として2026年10月に制作した個人制作です。形はすべて頂点と面のリストから自分で組み立て、親子の座標系・カメラ・物理（景品どうしの積み重なり、アームの当たり、閉じる力の上限）を自作しています。

## ローカルで動かす

このリポジトリのフォルダで次を実行し、http://localhost:8000/ を開きます。

```sh
python -m http.server 8000
```

## 収録内容

- `web/play/zoocrane/`：JavaScript＋WebGL に移植したブラウザ版（ライブラリなし）と遊び方動画（音楽：魔王魂）
- `processing/ZooCrane/`：Processing 4（P3D）の原版。Processing で `ZooCrane.pde` を開いて実行

Web版は形・階層モデル・カメラ・物理の式と定数を原版から移し、描画だけを WebGL で書き直しました。PC の Chrome で動作を確認しています。スマホ実機・Safari は未確認です。


## 制作者・権利

木下瑛介 / Eisuke Kinoshita（[Eisuke29](https://github.com/Eisuke29)）。共同制作・外部素材については上記の説明を参照してください。自作のコード・映像・デザインについて、別途記載のない限り無断での再配布は許諾していません。外部ライブラリ・モデル・フォント等にはそれぞれのライセンスが適用されます。
