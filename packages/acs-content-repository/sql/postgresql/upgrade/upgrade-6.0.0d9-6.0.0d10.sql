-- #2498: Guard generic item deletion in the symlink routine.

CREATE OR REPLACE FUNCTION content_symlink__del(
   del__symlink_id integer
) RETURNS integer AS $$
DECLARE
BEGIN

  -- Check the item type so cleanup also works if a cascading delete
  -- has already removed the cr_symlinks row.
  PERFORM 1 FROM cr_items
    WHERE item_id = del__symlink_id AND content_type = 'content_symlink'
    FOR UPDATE;

  IF NOT FOUND THEN
    RETURN 0;
  END IF;

  delete from cr_symlinks
    where symlink_id = del__symlink_id;

  PERFORM content_item__delete(del__symlink_id);

  return 0; 
END;
$$ LANGUAGE plpgsql;
