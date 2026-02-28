CREATE TABLE dim_product (
    product_id string,
    product_name string,
    spec_thickness_min double,
    spec_thickness_max double,
    target_thickness double,
    base_line_speed double,
    base_pump_speed double,
    batch_length double
)
LOCATION 's3://your-bucket-name/gold/dim_product/'
TBLPROPERTIES ('table_type'='ICEBERG', 'format'='parquet');

-- dim_lot (ロットマスタ)
CREATE TABLE dim_lot (
    lot_name string,
    machine_id string,
    product_id string,
    start_time timestamp,
    end_time timestamp
)
LOCATION 's3://your-bucket-name/gold/dim_lot/'
TBLPROPERTIES ('table_type'='ICEBERG', 'format'='parquet');

-- fact_production_detail (詳細ファクト)
CREATE TABLE fact_production_detail (
    record_id string,
    ingest_batch_id string,
    timestamp timestamp,
    machine_id string,
    product_id string,
    lot_name string,
    md_length double,
    td_position int,
    td_zone string,
    thickness double,
    is_out_of_spec boolean,
    pump_speed double,
    Defect_Count int
)
PARTITIONED BY (ingest_batch_id)
LOCATION 's3://your-bucket-name/gold/fact_production_detail/'
TBLPROPERTIES ('table_type'='ICEBERG', 'format'='parquet');

-- fact_production_hourly (集計マート)
CREATE TABLE fact_production_hourly (
    dt date,
    hour int,
    hour_timestamp timestamp,
    machine_id string,
    product_id string,
    lot_name string,
    avg_thickness double,
    avg_pump_speed double,
    total_defect_count int,
    out_of_spec_count int,
    record_count int,
    yield_rate double
)
PARTITIONED BY (dt, hour)
LOCATION 's3://your-bucket-name/gold/fact_production_hourly/'
TBLPROPERTIES ('table_type'='ICEBERG', 'format'='parquet');