-- Catch up installations that missed the action-token table upgrade.
declare
    v_table_count integer;
begin
    select count(*) into v_table_count
      from user_tables
     where table_name = 'AUTH_ACTION_TOKENS';

    if v_table_count = 0 then
        execute immediate q'[
            create table auth_action_tokens (
                user_id integer constraint auth_action_tokens_user_fk
                                references users(user_id) on delete cascade,
                purpose varchar(64) not null,
                token_digest varchar(64) not null,
                expires_at numeric(12) not null,
                token_context varchar(4000),
                constraint auth_action_tokens_pk primary key (user_id, purpose),
                constraint auth_action_tokens_digest_un unique (token_digest)
            )
        ]';
    end if;
end;
/
