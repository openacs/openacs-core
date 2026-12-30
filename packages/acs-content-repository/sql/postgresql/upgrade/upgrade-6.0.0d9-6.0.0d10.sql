-- #2498: Guard generic item deletion in the symlink routine.

-- Keep the installed argument name, or add one if it is unnamed.
do $upgrade$
declare
    arguments text;
begin
    select pg_get_function_arguments(oid) into arguments
    from pg_proc
    where oid = to_regprocedure(
        format('%I.content_symlink__del(integer)', current_schema()))
      and proargnames is not null;
    execute format($definition$
        CREATE OR REPLACE FUNCTION content_symlink__del(%s) RETURNS integer AS $body$
        BEGIN

          -- Check the item type so cleanup also works if a cascading delete
          -- has already removed the cr_symlinks row.
          PERFORM 1 FROM cr_items
            WHERE item_id = $1 AND content_type = 'content_symlink'
            FOR UPDATE;

          IF NOT FOUND THEN
            RETURN 0;
          END IF;

          delete from cr_symlinks
            where symlink_id = $1;

          PERFORM content_item__delete($1);

          return 0;
        END;
        $body$ LANGUAGE plpgsql
    $definition$, coalesce(arguments, 'del__symlink_id integer'));
end;
$upgrade$;
