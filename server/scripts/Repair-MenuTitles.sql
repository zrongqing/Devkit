-- MySQL 8.4. Back up sys_menu and sys_menu_state before running.
-- Only repair untouched seeded titles matching the exact lossy ASCII conversion.
START TRANSACTION;
SELECT version FROM sys_menu_state WHERE id = 1 FOR UPDATE;

UPDATE sys_menu
SET title = JSON_UNQUOTE(JSON_EXTRACT(declaration_json, '$.title')),
    revision = revision + 1,
    updated_at_utc = UTC_TIMESTAMP(6)
WHERE source = 'frontend' AND revision = 1 AND updated_by IS NULL AND is_deleted = 0
  AND title LIKE '%?%'
  AND JSON_UNQUOTE(JSON_EXTRACT(declaration_json, '$.menuCode')) = menu_code
  AND JSON_TYPE(JSON_EXTRACT(declaration_json, '$.title')) = 'STRING'
  AND JSON_UNQUOTE(JSON_EXTRACT(declaration_json, '$.title')) NOT LIKE '%?%'
  AND CAST(title AS BINARY) = CAST(REGEXP_REPLACE(
      JSON_UNQUOTE(JSON_EXTRACT(declaration_json, '$.title')), '[^ -~]', '?') AS BINARY);

SET @repaired = ROW_COUNT();
UPDATE sys_menu_state SET version = version + 1 WHERE id = 1 AND @repaired > 0;
SELECT @repaired AS repaired, version FROM sys_menu_state WHERE id = 1;
COMMIT;
