-- Stop application processes during the change to millisecond session columns.
whenever sqlerror exit failure rollback

declare
    column_count pls_integer;
    nullable_flag varchar2(1);
    index_count pls_integer;
    constraint_count pls_integer;
begin
    select count(*) into column_count
      from user_tab_columns
     where table_name = 'SEC_LOGIN_SESSIONS' and column_name = 'IDLE_SECONDS';

    if column_count > 0 then
        -- Oracle commits DDL. Keep the old data until the new columns and
        -- index are ready, and resume from any successfully completed step.
        select count(*) into column_count
          from user_tab_columns
         where table_name = 'SEC_LOGIN_SESSIONS' and column_name = 'IDLE_TIMEOUT_MS';

        if column_count = 0 then
            execute immediate 'alter table sec_login_sessions add (
                last_activity_ms number(19),
                idle_timeout_ms number(19),
                expires_at_ms number(19)
            )';
        end if;

        execute immediate 'update sec_login_sessions
               set last_activity_ms = last_activity * 1000,
                   idle_timeout_ms = idle_seconds * 1000,
                   expires_at_ms = expires_at * 1000
             where idle_timeout_ms is null';

        select nullable into nullable_flag
          from user_tab_columns
         where table_name = 'SEC_LOGIN_SESSIONS' and column_name = 'IDLE_TIMEOUT_MS';

        if nullable_flag = 'Y' then
            execute immediate 'alter table sec_login_sessions modify (
                last_activity_ms not null,
                idle_timeout_ms not null,
                expires_at_ms not null
            )';
        end if;

        select count(*) into constraint_count
          from user_constraints
         where table_name = 'SEC_LOGIN_SESSIONS'
           and constraint_name = 'SEC_LOGIN_SESSIONS_IDLE_MS_CK';

        if constraint_count = 0 then
            execute immediate 'alter table sec_login_sessions add
                constraint sec_login_sessions_idle_ms_ck check (idle_timeout_ms > 0)';
        end if;

        select count(*) into index_count
          from user_indexes
         where table_name = 'SEC_LOGIN_SESSIONS'
           and index_name = 'SEC_LOGIN_SESSIONS_EXP_MS_IDX';

        if index_count = 0 then
            execute immediate 'create index sec_login_sessions_exp_ms_idx
                on sec_login_sessions(expires_at_ms)';
        end if;

        execute immediate 'alter table sec_login_sessions drop
            (last_activity, idle_seconds, expires_at)';
    end if;
end;
/
