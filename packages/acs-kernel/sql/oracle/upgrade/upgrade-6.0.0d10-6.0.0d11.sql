create table sec_login_sessions (
    session_id       number(19) primary key,
    user_id          integer not null references users(user_id) on delete cascade,
    last_activity    number(19) not null,
    idle_seconds     integer not null check (idle_seconds > 0),
    expires_at       number(19) not null,
    remembered_p     char(1) not null check (remembered_p in ('t','f'))
);

create index sec_login_sessions_expires_idx on sec_login_sessions(expires_at);
create index sec_login_sessions_user_idx on sec_login_sessions(user_id);
