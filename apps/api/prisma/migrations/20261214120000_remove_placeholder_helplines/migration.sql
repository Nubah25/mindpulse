-- Remove the two placeholder helplines that came from the original demo seed. Their numbers were never
-- real ("+880-0000-000000" / "+880-0000-000001"), so nobody should ever be shown them. Only these exact
-- rows are touched; real helplines added by an admin stay. Admins add verified helplines in the admin
-- console (Crisis keywords & helplines).
DELETE FROM "helplines"
WHERE "name" LIKE '%PLACEHOLDER%'
  AND "phone" IN ('+880-0000-000000', '+880-0000-000001');
