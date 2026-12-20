-- Bug #3097: element names must be unique within a message type.
-- Resolve any reported duplicates before retrying this upgrade:
-- SELECT msg_type_id, element_name, count(*)
--   FROM acs_sc_msg_type_elements
--  GROUP BY msg_type_id, element_name HAVING count(*) > 1;
DO $$
DECLARE
    duplicate_pairs integer;
BEGIN
    -- Keep writers out between the duplicate check and constraint replacement.
    LOCK TABLE acs_sc_msg_type_elements IN ACCESS EXCLUSIVE MODE;

    SELECT count(*) INTO duplicate_pairs
      FROM (SELECT msg_type_id, element_name
              FROM acs_sc_msg_type_elements
             GROUP BY msg_type_id, element_name
            HAVING count(*) > 1) duplicates;

    IF duplicate_pairs > 0 THEN
        RAISE EXCEPTION 'Cannot upgrade acs-service-contract: % duplicate (msg_type_id, element_name) pairs in acs_sc_msg_type_elements', duplicate_pairs
            USING HINT = 'Resolve the duplicate element names within each message type, then retry the upgrade. No rows have been changed.';
    END IF;

    ALTER TABLE acs_sc_msg_type_elements DROP CONSTRAINT acs_sc_msg_type_el_un;
    ALTER TABLE acs_sc_msg_type_elements ADD CONSTRAINT acs_sc_msg_type_el_un
        UNIQUE (msg_type_id, element_name);
END;
$$;
