-- Candidate columns that might hold login names (run on YOUR OWN databases only,
-- never on SharePoint content databases). Read-only. See GUIDELINES.md section 4.2.
-- Candidate columns that might hold login names
SELECT t.name AS tbl, c.name AS col, ty.name AS type
FROM sys.columns c
JOIN sys.tables t ON t.object_id = c.object_id
JOIN sys.types ty ON ty.user_type_id = c.user_type_id
WHERE ty.name IN ('nvarchar','varchar','nchar','char')
  AND (c.name LIKE '%user%' OR c.name LIKE '%login%' OR c.name LIKE '%account%'
    OR c.name LIKE '%owner%' OR c.name LIKE '%author%' OR c.name LIKE '%created%'
    OR c.name LIKE '%modified%' OR c.name LIKE '%approver%')
ORDER BY t.name, c.name;
