# まるのみシティ

指で穴を動かして、2分で街を飲み込むスマホ向け3Dゲームです。

遊ぶ: https://sazitor.github.io/marunomi-city/

## 遊び方

- 指をすべらせると穴が動きます（キーボードは矢印キーかWASD）
- 自分より小さいものだけ飲み込めます
- 食べてゲージがたまるたびに、穴が2倍になります
- 大きいライバルの穴には飲まれ、小さい穴は飲み込めます
- 7回2倍になると、街ごと飲み込めます

## ランキング

全国ランキングは Supabase を使っています（ワンタップ・パルクールと同じプロジェクト）。完食した人は速い順、そのあとは飲んだ割合の順に並びます。作り直す時は、ワンタップ・パルクールの `supabase/setup.sql` のあとに、このリポジトリの `supabase/marunomi.sql` を実行します。

```sql
-- 上位を見る
select id, name, detail, created_at from game.scores where board = 'm1' and not hidden order by score desc limit 100;
-- 不適切な名前や不正な記録を隠す（番号は上の一覧の id）
update game.scores set hidden = true where id = 123;
```

`config.js` には公開用の鍵（`sb_publishable_`）だけを入れます。`sb_secret_` で始まる鍵は、絶対に入れないでください。

## 使用素材

three.js（MIT）、フォントは Noto Sans JP（OFL）
