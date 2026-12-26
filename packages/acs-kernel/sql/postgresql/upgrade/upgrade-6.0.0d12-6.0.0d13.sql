-- Stop application processes during the change to millisecond session columns.
begin;
lock table sec_login_sessions in access exclusive mode;

do $$
begin
    if exists (select 1 from pg_attribute
                where attrelid = 'sec_login_sessions'::regclass
                  and attname = 'idle_seconds' and not attisdropped) then
        alter table sec_login_sessions
            alter column last_activity type bigint using last_activity * 1000,
            alter column idle_seconds type bigint using idle_seconds::bigint * 1000,
            alter column expires_at type bigint using expires_at * 1000;

        alter table sec_login_sessions rename column last_activity to last_activity_ms;
        alter table sec_login_sessions rename column idle_seconds to idle_timeout_ms;
        alter table sec_login_sessions rename column expires_at to expires_at_ms;
        alter index sec_login_sessions_expires_idx rename to sec_login_sessions_exp_ms_idx;
    end if;
end;
$$;

commit;
