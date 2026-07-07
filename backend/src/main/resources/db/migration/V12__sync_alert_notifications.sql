-- Sync orphaned alert notifications (alert read but notification still unread)
UPDATE notifications n
SET read = true
FROM alerts a
WHERE n.entity_type = 'Alert'
  AND n.entity_id = a.id
  AND a.read = true
  AND n.read = false
  AND n.dismissed = false;
