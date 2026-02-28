MERGE INTO
    sample_data_db.dim_lot t USING (SELECT lot_name, MAX(machine_id) as machine_id,
    MAX(product_id) as product_id,
    MIN(timestamp) as start_time,
    MAX(timestamp) as end_time 
FROM sample_data_db.silver_production
GROUP BY lot_name) s ON t.lot_name = s.lot_name
WHEN MATCHED THEN 
    UPDATE SET start_time = LEAST(t.start_time, s.start_time),
                end_time = GREATEST(t.end_time, s.end_time)
WHEN NOT MATCHED THEN 
    INSERT (lot_name, machine_id, product_id, start_time, end_time) 
    VALUES (s.lot_name, s.machine_id, s.product_id, s.start_time, s.end_time);
