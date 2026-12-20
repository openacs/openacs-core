-- Bug #3097: element names must be unique within a message type.
-- Resolve any reported duplicates before retrying this upgrade:
-- SELECT msg_type_id, element_name, count(*)
--   FROM acs_sc_msg_type_elements
--  GROUP BY msg_type_id, element_name HAVING count(*) > 1;
DECLARE
    duplicate_pairs integer;
BEGIN
    SELECT count(*) INTO duplicate_pairs
      FROM (SELECT msg_type_id, element_name
              FROM acs_sc_msg_type_elements
             GROUP BY msg_type_id, element_name
            HAVING count(*) > 1) duplicates;

    IF duplicate_pairs > 0 THEN
        raise_application_error(-20001,
            'Cannot upgrade acs-service-contract: ' || duplicate_pairs ||
            ' duplicate (msg_type_id, element_name) pairs in acs_sc_msg_type_elements. ' ||
            'Resolve the duplicate element names within each message type, then retry. No rows have been changed.');
    END IF;

    -- Oracle DDL commits implicitly. Validate the new constraint before
    -- dropping the old one, including if duplicates appeared after the check.
    EXECUTE IMMEDIATE 'ALTER TABLE acs_sc_msg_type_elements ADD CONSTRAINT acs_sc_msg_type_el_pair_un UNIQUE (msg_type_id, element_name)';
    EXECUTE IMMEDIATE 'ALTER TABLE acs_sc_msg_type_elements DROP CONSTRAINT acs_sc_msg_type_el_un';
    EXECUTE IMMEDIATE 'ALTER TABLE acs_sc_msg_type_elements RENAME CONSTRAINT acs_sc_msg_type_el_pair_un TO acs_sc_msg_type_el_un';
END;
/
