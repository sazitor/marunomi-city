-- まるのみシティ オンラインランキング
-- ワンタップ・パルクールと同じプロジェクト（schema game と pk_start / pk_top）を使います。
-- 点数の決まり：完食していない時は「飲んだ割合×10」（0〜999）、完食した時は 1000＋残り時間（0.1秒単位）

-- max_score を 0 にして、パルクール用の pk_submit では受け付けないようにします
insert into game.boards values ('m1', false, 0, 0) on conflict(board) do nothing;

-- 記録の送信。p_pct は飲んだ割合×10、p_used は完食までの時間（0.1秒単位、完食していない時は null）
create or replace function public.mn_submit(p_run uuid, p_device uuid, p_name text, p_pct int, p_used int) returns json
language plpgsql volatile security definer set search_path = '' as $$
declare r game.runs; v_sec numeric; v_name text; v_low text; v_detail text; v_score int; v_best int;
begin
  v_name := left(btrim(regexp_replace(normalize(coalesce(p_name, ''), NFKC), '[[:cntrl:]\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff]', '', 'g')), 8);
  if v_name = '' then return json_build_object('error', 'name'); end if;
  v_low := regexp_replace(lower(v_name), '[[:space:][:punct:]]', '', 'g');
  if exists(select 1 from game.ng n where position(lower(n.word) in v_low) > 0) then return json_build_object('error', 'name'); end if;

  update game.runs x set used = true where x.id = p_run and x.device = p_device and x.board = 'm1' and not x.used returning * into r;
  if r.id is null then return json_build_object('error', 'run'); end if;
  v_sec := extract(epoch from now() - r.started_at) + 6;      -- 通信の遅れの分だけ余裕を見る
  if p_used is not null then
    -- 完食：早すぎる時間と、実際の経過より長い時間は断る
    if p_used < 450 or p_used > 1200 or v_sec < p_used / 10.0 then return json_build_object('error', 'score'); end if;
    v_score := 1000 + (1200 - p_used); v_detail := to_char(p_used / 10.0, 'FM990.0') || '秒';
  else
    -- 時間切れ：2分たっていないものは断る
    if p_pct is null or p_pct < 1 or p_pct > 999 or v_sec < 120 then return json_build_object('error', 'score'); end if;
    v_score := p_pct; v_detail := to_char(p_pct / 10.0, 'FM990.0') || '%';
  end if;

  insert into game.scores as s(board, device, name, score, detail) values('m1', p_device, v_name, v_score, v_detail)
  on conflict(board, device) do update set name = excluded.name,
    created_at = case when excluded.score > s.score then now() else s.created_at end,
    detail = case when excluded.score > s.score then excluded.detail else s.detail end,
    score = greatest(s.score, excluded.score);
  select s.score, s.detail into v_best, v_detail from game.scores s where s.board = 'm1' and s.device = p_device;
  return json_build_object('best', v_best, 'detail', v_detail, 'place', (select count(*) + 1 from game.scores s where s.board = 'm1' and not s.hidden and s.score > v_best));
end $$;
revoke all on function public.mn_submit(uuid, uuid, text, int, int) from public, anon, authenticated;
grant execute on function public.mn_submit(uuid, uuid, text, int, int) to anon;
