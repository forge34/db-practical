-- 07_data_fingerprint.sql - one line per table (row count + hash of all its
-- data) and per kind of object. Taken before the backup and after the recovery
-- by scripts/backup_recovery_demo.sh: identical output = everything came back.
SET SERVEROUTPUT ON FEEDBACK OFF
DECLARE
  v_expr  VARCHAR2(4000);
  v_count NUMBER;
  v_hash  NUMBER;
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
             WHERE table_name NOT LIKE 'BIN$%' ORDER BY table_name) LOOP
    SELECT LISTAGG('"' || column_name || '"', ' || ''|'' || ') WITHIN GROUP (ORDER BY column_id)
      INTO v_expr FROM user_tab_columns WHERE table_name = t.table_name;
    EXECUTE IMMEDIATE 'SELECT COUNT(*), NVL(SUM(ORA_HASH(' || v_expr || ')), 0) FROM "'
                      || t.table_name || '"' INTO v_count, v_hash;
    DBMS_OUTPUT.PUT_LINE(RPAD(t.table_name, 20) || LPAD(v_count, 6) || ' rows  hash ' || v_hash);
  END LOOP;
  FOR o IN (SELECT object_type, status, COUNT(*) AS n FROM user_objects
             WHERE object_type IN ('TABLE', 'INDEX', 'TRIGGER', 'PACKAGE', 'PACKAGE BODY')
               AND object_name NOT LIKE 'BIN$%'
             GROUP BY object_type, status ORDER BY object_type, status) LOOP
    DBMS_OUTPUT.PUT_LINE(RPAD(o.object_type, 20) || LPAD(o.n, 6) || ' ' || o.status);
  END LOOP;
  FOR c IN (SELECT constraint_type, status, COUNT(*) AS n FROM user_constraints
             WHERE constraint_name NOT LIKE 'BIN$%'
             GROUP BY constraint_type, status ORDER BY constraint_type, status) LOOP
    DBMS_OUTPUT.PUT_LINE(RPAD('CONSTRAINT TYPE ' || c.constraint_type, 20) || LPAD(c.n, 6) || ' ' || c.status);
  END LOOP;
END;
/
SET FEEDBACK ON
