alter table apm_parameters
    drop constraint if exists apm_parameters_datatype_ck,
    add constraint apm_parameters_datatype_ck
        check (datatype in ('number', 'string', 'text', 'duration'));
