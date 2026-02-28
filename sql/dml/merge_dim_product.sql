MERGE INTO sample_data_db.dim_product AS t
USING (
    SELECT DISTINCT
        product_id,
        product_name,
        master_spec_min,
        master_spec_max,
        master_target_thickness,
        base_line_speed,
        base_pump_speed,
        batch_length
    FROM sample_data_db.silver_production
) AS s
ON t.product_id = s.product_id

WHEN MATCHED THEN
    UPDATE SET
        product_name       = s.product_name,
        spec_thickness_min = s.master_spec_min,
        spec_thickness_max = s.master_spec_max,
        target_thickness   = s.master_target_thickness,
        base_line_speed    = s.base_line_speed,
        base_pump_speed    = s.base_pump_speed,
        batch_length       = s.batch_length

WHEN NOT MATCHED THEN
    INSERT (
        product_id,
        product_name,
        spec_thickness_min,
        spec_thickness_max,
        target_thickness,
        base_line_speed,
        base_pump_speed,
        batch_length
    )
    VALUES (
        s.product_id,
        s.product_name,
        s.master_spec_min,
        s.master_spec_max,
        s.master_target_thickness,
        s.base_line_speed,
        s.base_pump_speed,
        s.batch_length
    );
