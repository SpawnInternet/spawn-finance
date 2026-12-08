-- SPAWN Finance · Books — 2026-12-08
-- Applied on Supabase project cviraqfhphhsonjmrtvu via MCP migrations (full function bodies live in
-- supabase_migrations.schema_migrations; previous bodies in public.backup_fn_defs):
--   20261208091606 books_fix_restart_day_and_stale_receipt_lines
--   20261208092942 books_post_cash_receipts_sales_box
--   20261208101439 books_month_close_rpc
--
-- 1. bk_cashbook_day(d): the opening line and 'Book restart' adjust lines no longer make a day a
--    cash-book day (Nov 21 CASH RECEIPTS rows were being skipped).
-- 2. bk_sync_receipts(s): every receipt row voids its own lines whose source field is now 0/null
--    (sheet row shift left a ghost ₱57,119 on Nov 25); new column sales_box → account 4030 (line ':v').
-- 3. Monthly close:

insert into bk_accounts(code,name,type,active,sort) values ('4030','Vendo / extender / fiber sales','income',true,430) on conflict (code) do nothing;

create table if not exists bk_month_locks (
  month date primary key,
  locked_at timestamptz not null default now(),
  locked_by text not null,
  snapshot jsonb not null,
  note text
);

-- bk_month_close_calc(p_month date) returns jsonb        -- internal, no auth; one leg per check:
--   piso · sub_gcash · sub_cash · exp_total · exp_itemized · office_cash · funds · lag
--   each leg: {key,title,status(green|amber|red|info),figures{},note,rows[]}; plus income/expenses/net,
--   all_green, lock{locked_at,locked_by,snapshot_net,drift}
-- bk_month_close(p_pin text, p_month date) returns jsonb  -- app entry point (bk_user auth)
-- bk_month_lock(p_pin text, p_month date, p_lock boolean, p_note text default null)
--   owner only; lock allowed only when all_green; stores the snapshot so later drift is visible.

grant execute on function public.bk_month_close(text,date) to anon, authenticated;
grant execute on function public.bk_month_lock(text,date,boolean,text) to anon, authenticated;
