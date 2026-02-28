DELETE FROM sample_data_db.fact_production_hourly;
INSERT INTO sample_data_db.fact_production_hourly
SELECT 
    CAST(timestamp AS DATE) as dt,
    EXTRACT(HOUR FROM timestamp) as hour,
    date_trunc('hour', timestamp) as hour_timestamp,
    machine_id, product_id, lot_name,
    avg(thickness) as avg_thickness,
    avg(pump_speed) as avg_pump_speed,
    sum(Defect_Count) as total_defect_count,
    sum(CAST(is_out_of_spec AS INT)) as out_of_spec_count,
    count(*) as record_count,
    CAST((count(*) - sum(CAST(is_out_of_spec AS INT))) AS DOUBLE) / count(*) as yield_rate
FROM sample_data_db.fact_production_detail
GROUP BY 1, 2, 3, 4, 5, 6;
