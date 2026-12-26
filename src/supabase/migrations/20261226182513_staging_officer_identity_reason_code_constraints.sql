-- Staging only: enforce controlled identity reason codes and note requirements.
alter table private.officer_auth_identity
 add constraint officer_auth_identity_reason_code_check check (reason_code is null or reason_code in
 ('new_officer_account','identity_correction','account_replacement','security_review','personnel_status_change','administrative_error','other_approved')),
 add constraint officer_auth_identity_other_reason_note_check check (reason_code is distinct from 'other_approved' or nullif(btrim(reason_note),'') is not null);
alter table private.officer_identity_event
 add constraint officer_identity_event_reason_code_check check (reason_code is null or reason_code in
 ('new_officer_account','identity_correction','account_replacement','security_review','personnel_status_change','administrative_error','other_approved')),
 add constraint officer_identity_event_other_reason_note_check check (reason_code is distinct from 'other_approved' or nullif(btrim(reason_note),'') is not null);
alter table private.officer_identity_action_request
 add constraint officer_identity_action_reason_code_check check (reason_code in
 ('new_officer_account','identity_correction','account_replacement','security_review','personnel_status_change','administrative_error','other_approved')),
 add constraint officer_identity_action_other_reason_note_check check (reason_code<>'other_approved' or nullif(btrim(reason_note),'') is not null);
