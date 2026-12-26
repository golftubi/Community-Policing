-- Hardened helper functions. Authorization role comes from profiles.police_role,
-- matching the application's role selector; profiles.role remains the admin/user gate.
create or replace function private.auth_access_scope() returns text language sql stable security definer set search_path = '' as $$ select p.access_scope from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.auth_command_id() returns uuid language sql stable security definer set search_path = '' as $$ select p.command_id from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.auth_department() returns text language sql stable security definer set search_path = '' as $$ select p.department from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.auth_division_id() returns uuid language sql stable security definer set search_path = '' as $$ select p.division_id from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.auth_org_level() returns text language sql stable security definer set search_path = '' as $$ select p.org_level from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.auth_read_only() returns boolean language sql stable security definer set search_path = '' as $$ select coalesce((select p.read_only from public.profiles p where p.id = (select auth.uid())), true); $$;

create or replace function private.auth_role() returns text language sql stable security definer set search_path = '' as $$ select p.police_role from public.profiles p where p.id = (select auth.uid()); $$;

create or replace function private.in_org_scope(row_division_id uuid, row_command_id uuid) returns boolean language sql stable security definer set search_path = '' as $$ select case private.auth_org_level() when 'State' then true when 'Division' then row_division_id = private.auth_division_id() when 'Command' then row_command_id = private.auth_command_id() else false end; $$;

revoke all on function private.auth_access_scope() from public, anon, authenticated;

grant execute on function private.auth_access_scope() to authenticated;

revoke all on function private.auth_command_id() from public, anon, authenticated;

grant execute on function private.auth_command_id() to authenticated;

revoke all on function private.auth_department() from public, anon, authenticated;

grant execute on function private.auth_department() to authenticated;

revoke all on function private.auth_division_id() from public, anon, authenticated;

grant execute on function private.auth_division_id() to authenticated;

revoke all on function private.auth_org_level() from public, anon, authenticated;

grant execute on function private.auth_org_level() to authenticated;

revoke all on function private.auth_read_only() from public, anon, authenticated;

grant execute on function private.auth_read_only() to authenticated;

revoke all on function private.auth_role() from public, anon, authenticated;

grant execute on function private.auth_role() to authenticated;

revoke all on function private.in_org_scope(uuid, uuid) from public, anon, authenticated;

grant execute on function private.in_org_scope(uuid, uuid) to authenticated;

grant usage on schema private to authenticated;

create policy "audit_log_delete_admin_only" on public."audit_log" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "audit_log_select_admin_only" on public."audit_log" as permissive for SELECT to authenticated using (private.is_admin());

create policy "audit_log_update_admin_only" on public."audit_log" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin()))) with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "body_cam_recording_delete_admin_only" on public."body_cam_recording" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "body_cam_recording_insert_admin_ops" on public."body_cam_recording" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "body_cam_recording_read_admin_ops_intel" on public."body_cam_recording" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "body_cam_recording_update_admin_ops" on public."body_cam_recording" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "camera_delete_admin_only" on public."camera" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "camera_insert_admin_ops" on public."camera" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "camera_read_admin_ops_intel" on public."camera" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "camera_update_admin_ops" on public."camera" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "case_delete_admin_only" on public."case" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "case_insert_admin_or_same_department" on public."case" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))))));

create policy "case_read_admin_or_same_department" on public."case" as permissive for SELECT to authenticated using ((private.is_admin() OR ((private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))));

create policy "case_update_admin_or_same_department" on public."case" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid())))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))))));

create policy "case_note_delete_admin_only" on public."case_note" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "case_note_insert_admin_intel_ops" on public."case_note" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Intelligence'::text, 'Operations'::text]))))));

create policy "case_note_read_admin_intel_ops" on public."case_note" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Intelligence'::text, 'Operations'::text]))));

create policy "case_note_update_admin_intel" on public."case_note" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "citizen_account_admin_only_all" on public."citizen_account" as permissive for ALL to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin()))) with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "command_delete_admin_only" on public."command" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "command_read_any_authenticated" on public."command" as permissive for SELECT to authenticated using ((( SELECT auth.uid() AS uid) IS NOT NULL));

create policy "command_update_admin_only" on public."command" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin()))) with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "command_write_admin_only" on public."command" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "division_delete_admin_only" on public."division" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "division_read_any_authenticated" on public."division" as permissive for SELECT to authenticated using ((( SELECT auth.uid() AS uid) IS NOT NULL));

create policy "division_update_admin_only" on public."division" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin()))) with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "division_write_admin_only" on public."division" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "drone_delete_admin_only" on public."drone" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "drone_insert_admin_ops" on public."drone" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "drone_read_admin_ops_intel" on public."drone" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "drone_update_admin_ops" on public."drone" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "drone_mission_delete_admin_only" on public."drone_mission" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "drone_mission_insert_admin_ops" on public."drone_mission" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "drone_mission_read_admin_ops_intel" on public."drone_mission" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "drone_mission_update_admin_ops" on public."drone_mission" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "evidence_delete_admin_only" on public."evidence" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "evidence_insert_admin_intel_ops" on public."evidence" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Intelligence'::text, 'Operations'::text]))))));

create policy "evidence_read_admin_intel_ops" on public."evidence" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Intelligence'::text, 'Operations'::text]))));

create policy "evidence_update_admin_intel" on public."evidence" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "incident_delete_admin_only" on public."incident" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "incident_insert_admin_or_same_department" on public."incident" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department())) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))))));

create policy "incident_read_admin_department_or_citizen_sourced" on public."incident" as permissive for SELECT to authenticated using ((private.is_admin() OR ((private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))));

create policy "incident_update_admin_or_same_department" on public."incident" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid())))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id)) OR ((NOT private.auth_read_only()) AND (private.auth_access_scope() = 'officer'::text) AND (created_by = auth.uid()))))));

create policy "informant_delete_admin_only" on public."informant" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "informant_insert_admin_intel" on public."informant" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "informant_read_admin_intel" on public."informant" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)));

create policy "informant_update_admin_intel" on public."informant" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "link_admin_intel_all" on public."link" as permissive for ALL to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "notification_delete_own_or_admin" on public."notification" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (((user_id = (( SELECT auth.uid() AS uid))::text) OR private.is_admin()))));

create policy "notification_insert_admin_only" on public."notification" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "notification_select_own_all_or_admin" on public."notification" as permissive for SELECT to authenticated using (((user_id = (( SELECT auth.uid() AS uid))::text) OR (user_id = 'all'::text) OR private.is_admin()));

create policy "notification_update_own_or_admin" on public."notification" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (((user_id = (( SELECT auth.uid() AS uid))::text) OR private.is_admin())))) with check ((NOT (SELECT private.auth_read_only()) AND (((user_id = (( SELECT auth.uid() AS uid))::text) OR private.is_admin()))));

create policy "occurrence_book_insert_admin_ops_intel" on public."occurrence_book" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))))));

create policy "occurrence_book_read_admin_ops_intel" on public."occurrence_book" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "officer_delete_admin_only" on public."officer" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "officer_read_admin_or_same_department" on public."officer" as permissive for SELECT to authenticated using ((private.is_admin() OR ((private.auth_access_scope() = 'full'::text) AND private.in_org_scope(division_id, command_id)) OR ((private.auth_access_scope() = 'department'::text) AND (department = private.auth_department()) AND private.in_org_scope(division_id, command_id))));

create policy "officer_update_admin_only" on public."officer" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_org_level() = 'State'::text) AND (department = private.auth_department())))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_org_level() = 'State'::text) AND (department = private.auth_department()))))));

create policy "officer_write_admin_only" on public."officer" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR ((NOT private.auth_read_only()) AND (private.auth_org_level() = 'State'::text) AND (department = private.auth_department()))))));

create policy "patrol_assignment_admin_ops_all" on public."patrol_assignment" as permissive for ALL to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "plate_scan_delete_admin_only" on public."plate_scan" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "plate_scan_insert_admin_ops_intel" on public."plate_scan" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))))));

create policy "plate_scan_read_admin_ops_intel" on public."plate_scan" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "plate_scan_update_admin_ops" on public."plate_scan" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "push_log_admin_select" on public."push_delivery_log" as permissive for SELECT to authenticated using (private.is_admin());

create policy "push_sub_delete_own" on public."push_subscription" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((user_id = auth.uid()))));

create policy "push_sub_select_own" on public."push_subscription" as permissive for SELECT to authenticated using (((user_id = auth.uid()) OR private.is_admin()));

create policy "reward_points_delete_admin_only" on public."reward_points" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "reward_points_insert_admin_ops_intel" on public."reward_points" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))))));

create policy "reward_points_read_admin_ops_intel" on public."reward_points" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Operations'::text, 'Intelligence'::text]))));

create policy "reward_points_update_admin_ops" on public."reward_points" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "station_delete_admin_only" on public."station" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "station_read_any_authenticated" on public."station" as permissive for SELECT to authenticated using ((( SELECT auth.uid() AS uid) IS NOT NULL));

create policy "station_update_admin_only" on public."station" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin()))) with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "station_write_admin_only" on public."station" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "surveillance_record_delete_admin_only" on public."surveillance_record" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "surveillance_record_insert_admin_intel" on public."surveillance_record" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "surveillance_record_read_admin_intel" on public."surveillance_record" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)));

create policy "surveillance_record_update_admin_intel" on public."surveillance_record" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "suspect_admin_intel_all" on public."suspect" as permissive for ALL to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "vehicle_delete_admin_only" on public."vehicle" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "vehicle_insert_admin_only" on public."vehicle" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "vehicle_read_admin_ops" on public."vehicle" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = 'Operations'::text)));

create policy "vehicle_update_admin_ops" on public."vehicle" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Operations'::text)))));

create policy "watchlist_delete_admin_only" on public."watchlist" as permissive for DELETE to authenticated using ((NOT (SELECT private.auth_read_only()) AND (private.is_admin())));

create policy "watchlist_insert_admin_intel" on public."watchlist" as permissive for INSERT to authenticated with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

create policy "watchlist_read_admin_intel_ops" on public."watchlist" as permissive for SELECT to authenticated using ((private.is_admin() OR (private.auth_role() = ANY (ARRAY['Intelligence'::text, 'Operations'::text]))));

create policy "watchlist_update_admin_intel" on public."watchlist" as permissive for UPDATE to authenticated using ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text))))) with check ((NOT (SELECT private.auth_read_only()) AND ((private.is_admin() OR (private.auth_role() = 'Intelligence'::text)))));

-- Client roles start with no table access; grant only operations covered by policies.

revoke all on all tables in schema public from anon, authenticated;

revoke all on all sequences in schema public from anon, authenticated;

grant select on table public."audit_log" to authenticated;

grant delete, insert, select, update on table public."body_cam_recording" to authenticated;

grant delete, insert, select, update on table public."camera" to authenticated;

grant delete, insert, select, update on table public."case" to authenticated;

grant delete, insert, select, update on table public."case_note" to authenticated;

grant select, insert, update, delete on table public."citizen_account" to authenticated;

grant delete, select, update, insert on table public."command" to authenticated;

grant delete, select, update, insert on table public."division" to authenticated;

grant delete, insert, select, update on table public."drone" to authenticated;

grant delete, insert, select, update on table public."drone_mission" to authenticated;

grant delete, insert, select, update on table public."evidence" to authenticated;

grant delete, insert, select, update on table public."incident" to authenticated;

grant delete, insert, select, update on table public."informant" to authenticated;

grant select, insert, update, delete on table public."link" to authenticated;

grant select, insert, delete on table public.notification to authenticated;

grant update (read) on table public.notification to authenticated;

grant insert, select on table public."occurrence_book" to authenticated;

grant delete, select, update, insert on table public."officer" to authenticated;

grant select, insert, update, delete on table public."patrol_assignment" to authenticated;

grant delete, insert, select, update on table public."plate_scan" to authenticated;

grant select on table public."push_delivery_log" to authenticated;

grant delete, select on table public."push_subscription" to authenticated;

grant delete, insert, select, update on table public."reward_points" to authenticated;

grant delete, select, update, insert on table public."station" to authenticated;

grant delete, insert, select, update on table public."surveillance_record" to authenticated;

grant select, insert, update, delete on table public."suspect" to authenticated;

grant delete, insert, select, update on table public."vehicle" to authenticated;

grant delete, insert, select, update on table public."watchlist" to authenticated;

grant select, update on table public."profiles" to authenticated;

grant usage on sequence public.occurrence_book_entry_seq to authenticated;
