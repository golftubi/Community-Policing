-- Index the new Command hierarchy foreign-key columns for parent and Division lookups.
create index if not exists command_division_id_idx
  on public.command (division_id);

create index if not exists command_parent_division_idx
  on public.command (parent_command_id, division_id)
  where parent_command_id is not null;
