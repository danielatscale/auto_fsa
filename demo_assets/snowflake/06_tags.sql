-- 06_tags.sql: auto_fsa (snowflake)
-- Classification tags rendered from metadata/catalog.yaml. OPT-IN: needs tag
-- privileges. Run by hand after 05_metadata.sql.
-- Names are literal (as in 02_ddl.sql): run as-is with the warehouse CLI or a worksheet.

CREATE TAG IF NOT EXISTS pii ALLOWED_VALUES 'none', 'indirect', 'direct' COMMENT = 'Personal data class';
CREATE TAG IF NOT EXISTS sensitivity ALLOWED_VALUES 'public', 'internal', 'confidential', 'restricted' COMMENT = 'Data sensitivity';
CREATE TAG IF NOT EXISTS semantic_role ALLOWED_VALUES 'key', 'foreign_key', 'attribute', 'measure', 'time', 'flag' COMMENT = 'Column role in the star schema';
CREATE TAG IF NOT EXISTS data_role ALLOWED_VALUES 'fact', 'dimension', 'bridge' COMMENT = 'Table role in the star schema';
CREATE TAG IF NOT EXISTS synthetic ALLOWED_VALUES 'true', 'false' COMMENT = 'Synthetic demo data';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN CALENDAR_DATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'time';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN YEAR SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN QUARTER SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN MONTH SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN WEEK_OF_YEAR SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN DAY_OF_WEEK SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE MODIFY COLUMN IS_WEEKEND SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'flag';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY MODIFY COLUMN GEOGRAPHY_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY MODIFY COLUMN ZIP SET TAG pii = 'indirect', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY MODIFY COLUMN COUNTY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY MODIFY COLUMN STATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY MODIFY COLUMN REGION SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN DEALER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN DEALER_CODE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN DEALER_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN GEOGRAPHY_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN DEALER_TIER SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER MODIFY COLUMN SERVICE_CAPACITY_SCORE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE MODIFY COLUMN FSA_TYPE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE MODIFY COLUMN FSA_TYPE_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE MODIFY COLUMN URGENCY_LEVEL SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE MODIFY COLUMN MANDATORY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'flag';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN FSA_CAMPAIGN_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN CAMPAIGN_CODE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN CAMPAIGN_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN FSA_TYPE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN DEFECT_DESCRIPTION SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN REMEDY_DESCRIPTION SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN LAUNCHED_DATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'time';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN TARGET_COMPLETION_DATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'time';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN STATUS SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN NHTSA_FILED SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'flag';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN MODIFY COLUMN SAFETY_CRITICAL SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'flag';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN SUPPLIER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN SUPPLIER_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN SUPPLIER_COUNTRY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN SUPPLIER_TIER SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN CAPACITY_SCORE SET TAG pii = 'none', sensitivity = 'confidential', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN ON_TIME_DELIVERY_RATE SET TAG pii = 'none', sensitivity = 'confidential', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER MODIFY COLUMN CONTRACT_START_DATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN PART_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN PART_NUMBER SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN PART_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN PART_CATEGORY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN SUPPLIER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN UNIT_COST SET TAG pii = 'none', sensitivity = 'confidential', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART MODIFY COLUMN STANDARD_LEAD_TIME_DAYS SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL MODIFY COLUMN MODEL_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL MODIFY COLUMN MODEL_NAME SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL MODIFY COLUMN VEHICLE_CLASS SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL MODIFY COLUMN SEGMENT SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL MODIFY COLUMN LAUNCH_YEAR SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE SET TAG data_role = 'dimension', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN VEHICLE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN VIN SET TAG pii = 'indirect', sensitivity = 'confidential', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN MODEL_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN MODEL_YEAR SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN PRODUCTION_DATE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN ASSEMBLY_PLANT SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN ENGINE_TYPE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN TRANSMISSION_TYPE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN TRIM_LEVEL SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN COLOR SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE MODIFY COLUMN ORIGINATING_DEALER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE SET TAG data_role = 'fact', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN FSA_VEHICLE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN FSA_CAMPAIGN_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN VEHICLE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN DEALER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN LAUNCHED_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN NOTIFICATION_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN SCHEDULED_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN COMPLETION_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN COMPLETION_STATUS SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'attribute';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN DAYS_SINCE_LAUNCH SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE MODIFY COLUMN DAYS_TO_COMPLETION SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT SET TAG data_role = 'fact', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN FSA_PART_REQ_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN FSA_CAMPAIGN_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN PART_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN AS_OF_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN QTY_REQUIRED_PER_VEHICLE SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN TOTAL_QTY_REQUIRED SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT MODIFY COLUMN ESTIMATED_LEAD_TIME_DAYS SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';

ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT SET TAG data_role = 'fact', synthetic = 'true';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN INVENTORY_SNAPSHOT_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN DEALER_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN PART_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN SNAPSHOT_DATE_ID SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'foreign_key';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN ON_HAND_QTY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN ON_ORDER_QTY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN ALLOCATED_QTY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';
ALTER TABLE SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT MODIFY COLUMN DAYS_OF_SUPPLY SET TAG pii = 'none', sensitivity = 'internal', semantic_role = 'measure';

