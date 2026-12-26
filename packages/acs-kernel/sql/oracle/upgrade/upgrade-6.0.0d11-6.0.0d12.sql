whenever sqlerror exit failure rollback

declare
    replacement_count pls_integer;
begin
    -- Oracle commits each DDL statement, including those in this block.
    -- Keep a validated check in place throughout the replacement.
    select count(*) into replacement_count
      from user_constraints
     where table_name = 'APM_PARAMETERS'
       and constraint_name = 'APM_PARAMETERS_DURATION_CK'
       and constraint_type = 'C'
       and status = 'ENABLED'
       and validated = 'VALIDATED';

    if replacement_count = 0 then
        execute immediate 'alter table apm_parameters add constraint apm_parameters_duration_ck
            check (datatype in (''number'', ''string'', ''text'', ''duration''))';
    end if;

    begin
        execute immediate 'alter table apm_parameters drop constraint apm_parameters_datatype_ck';
    exception
        when others then
            if sqlcode <> -2443 then
                raise;
            end if;
    end;

    execute immediate 'alter table apm_parameters rename constraint apm_parameters_duration_ck
        to apm_parameters_datatype_ck';
end;
/
