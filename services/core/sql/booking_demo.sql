-- Для учебного стенда после core-seed. Изменения строк откатываются.
-- Последовательности ID могут сдвинуться даже после ROLLBACK.
\set ON_ERROR_STOP on
\pset pager off
BEGIN;
SET LOCAL ROLE crm_app;
SET LOCAL crm.app_user = 'booking-demo';
SELECT current_user, current_database(), current_setting('transaction_isolation');
SELECT status, count(*) FROM crm.appointments GROUP BY status ORDER BY status;

-- Учитываем реальный график и услуги. Не угадываем дату и мастера.
SELECT w.barber_id, b.service_id, f.slot_start
FROM crm.work_shifts w
JOIN crm.barbers m USING (barber_id)
JOIN crm.barber_services b USING (barber_id)
JOIN crm.services s USING (service_id)
JOIN crm.barber_settings cfg USING (barber_id)
CROSS JOIN LATERAL crm.free_slots(w.barber_id,w.work_date,b.duration_min) f
WHERE w.work_date BETWEEN current_date + 1 AND current_date + cfg.max_days_ahead - 1
  AND m.fired_at IS NULL AND s.is_active AND b.is_active
ORDER BY f.slot_start, w.barber_id, b.service_id LIMIT 1
\gset
SELECT crm.book_appointment('+79990009901','Демо Первый',:barber_id,
       :'slot_start',ARRAY[:service_id]) AS demo_id
\gset
SELECT a.appointment_id,a.status,a.starts_at,a.ends_at,x.service_id,x.price
FROM crm.appointments a JOIN crm.appointment_services x USING(appointment_id)
WHERE a.appointment_id=:demo_id;
SELECT table_name,operation,app_user,txid FROM audit.audit_log
WHERE txid=txid_current() ORDER BY audit_id;

-- Подтверждаем конкретный SQLSTATE. Любая иная ошибка прерывает показ.
SELECT set_config('crm.demo_id', :'demo_id', true);
DO $$
DECLARE a crm.appointments;
BEGIN
  SELECT * INTO STRICT a FROM crm.appointments
  WHERE appointment_id=current_setting('crm.demo_id')::bigint;
  PERFORM crm.book_appointment('+79990009902','Демо Второй',a.barber_id,a.starts_at,
    ARRAY(SELECT service_id FROM crm.appointment_services WHERE appointment_id=a.appointment_id));
  RAISE EXCEPTION 'Двойная запись не была отклонена';
EXCEPTION WHEN exclusion_violation THEN
  RAISE NOTICE 'Ожидаемый конфликт %: %', SQLSTATE, SQLERRM;
END $$;
ROLLBACK;
SELECT count(*) AS rows_after_rollback FROM crm.appointments WHERE appointment_id=:demo_id;

-- План зависит от объёма данных и статистики. Для сравнения см. docs/db/perf.
EXPLAIN (ANALYZE, BUFFERS)
SELECT appointment_id, starts_at FROM crm.appointments
WHERE barber_id=:barber_id AND starts_at >= :'slot_start'::timestamptz
  AND starts_at < :'slot_start'::timestamptz + interval '1 day'
ORDER BY starts_at;
