-- nlq_smoke_tests.sql: auto_fsa (Snowflake SQL)
-- One banner per NLQ. NLQ 1 to NLQ 19 are the questions of the SE's NLQ reference
-- "Auto FSA Model - Common Natural Language Queries" (auto_fsa_nlqs_2026-05-21.pdf, the later of the two NLQ docs,
-- which wins on conflicts), in document order. NLQ 20 and NLQ 21 are talk-track questions that the PDF does not
-- carry (nlq-demo-talktrack-auto-fsa.md, Q3.3 and Q5.2). All 21 are original NLQs; none was reconstructed.
-- Each query is the SQL a semantic layer should generate for the question, written against the RAW tables, not
-- the AtScale model, and following the SML metric definitions exactly (see each banner).
--
-- Names: LITERAL fully-qualified names, SE_DEMO_LIBRARY.AUTO_FSA.<table>, as provided by the SE (the schema the
-- demo runs on). The SML repo's own connection points at APEX_MOTORS_DB.AUTO_FSA, which holds the same tables;
-- to run there, replace SE_DEMO_LIBRARY.AUTO_FSA with APEX_MOTORS_DB.AUTO_FSA.
--
-- EXECUTED 2026-11-28 against Snowflake (read-only, one statement at a time): 32 of 32 statements returned rows,
-- and every checkable result matches its Expect: line. NLQ 6, 9 and 12 Expect: lines now add the warehouse result, which applies the Active-campaign filter the model cannot.
-- Every Expect: line comes from the same question asked through the deployed AtScale model on demo2
-- ("atscale_catalogs"."apex_motors_fsa_catalog_main"."apex_motors_fsa") on 2026-11-26, unless it says otherwise.
-- Columns are as derived from the SML (snowflake/02_ddl.sql); literal values ('Completed', 'Safety Recall', ...)
-- are those the SML calculated columns use or that demo2 returned.
--
-- Time: the data is frozen. DAYS_SINCE_LAUNCH equals (2025-05-14 - campaign launch date) for every campaign, so
-- "today" / "now" / "right now" = 2025-05-14. The latest inventory snapshot is 2025-05-01 (snapshots are monthly,
-- on the 1st). "Last 12 weeks" = completions dated 2025-02-20 to 2025-05-14. "Last year" = calendar 2024;
-- "this year" = 2025 (January to mid-May only). All dates join through DIM_DATE.DATE_ID, as the model does.
--
-- Metric definitions (SML):
--   Affected VIN Count   = COUNT(DISTINCT FACT_FSA_VEHICLE.VEHICLE_ID)
--   Completed VIN Count  = SUM(CASE WHEN COMPLETION_STATUS = 'Completed'   THEN 1 ELSE 0 END)
--   Open VIN Count       = SUM(CASE WHEN COMPLETION_STATUS = 'Open'        THEN 1 ELSE 0 END)   (status 'Open' only)
--   Scheduled VIN Count  = SUM(CASE WHEN COMPLETION_STATUS = 'Scheduled'   THEN 1 ELSE 0 END)
--   In Progress VIN Count= SUM(CASE WHEN COMPLETION_STATUS = 'In-Progress' THEN 1 ELSE 0 END)
--   Completion Rate      = Completed VIN Count / Affected VIN Count  (rows over DISTINCT vehicles; see CHECK A)
--   Stockout Risk Count  = SUM(CASE WHEN DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) on FACT_PART_INVENTORY_SNAPSHOT
--   Avg Days of Supply   = AVG(DAYS_OF_SUPPLY); Total Parts Required = SUM(TOTAL_QTY_REQUIRED)

-- ============================================================
-- NLQ 1: "How many vehicles are affected by FSA-24-007, and where are they?"
-- Metric: Affected VIN Count, by Dealer Region > State (> Dealer).
-- Definition: there is no campaign code 'FSA-24-007'. Codes look like '24T-007' (YY + type letter S/R/T + seq),
-- and the only campaign numbered 007 is 24T-007 (a Technical Service Bulletin). The PDF itself says
-- "'24S-007' (or similar code)"; 24S-007 does not exist either. The query uses '24T-007'.
-- Expect: AtScale demo2 model, 2026-11-26: 49,629 affected VINs; by region Midwest 11,223, Southeast 10,903,
--         Northeast 10,217, West 9,270, South 8,016; top states CA 5,014, TX 4,950, FL 3,794, NY 3,365, PA 2,544
--         (25 states in all). Dealer-level rows: not checked (Dealer Name is not exposed by the demo2 model).
-- ============================================================
SELECT
  g.REGION,
  g.STATE,
  COUNT(DISTINCT f.VEHICLE_ID) AS affected_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d      ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g   ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
WHERE c.CAMPAIGN_CODE = '24T-007'
GROUP BY ROLLUP (g.REGION, g.STATE)
ORDER BY g.REGION NULLS FIRST, affected_vin_count DESC;

-- NLQ 1 dealer level (the drill the PDF names). Expect: dealer rows summing to 49,629 (not checked).
SELECT
  g.REGION, g.STATE, d.DEALER_CODE, d.DEALER_NAME,
  COUNT(DISTINCT f.VEHICLE_ID) AS affected_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d      ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g   ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
WHERE c.CAMPAIGN_CODE = '24T-007'
GROUP BY g.REGION, g.STATE, d.DEALER_CODE, d.DEALER_NAME
ORDER BY affected_vin_count DESC
LIMIT 25;

-- ============================================================
-- NLQ 2: "What's our overall completion rate by campaign? By dealer region?"
-- Metric: Completion Rate = Completed VIN Count / Affected VIN Count (SML), cumulative to 2025-05-14.
-- Expect: AtScale demo2 model, 2026-11-26, by campaign: 23S-001 66.1%, 24S-005 60.0%, 23S-002 55.4%,
--         24S-004 47.6%, 24S-008 41.0%, 23R-003 35.9%, 24R-006 32.4%, 25S-009 23.9%, 24T-007 18.7%,
--         25R-010 15.4% (10 campaigns). By region: Midwest 81.7%, South 81.6%, West 81.4%, Northeast 81.4%,
--         Southeast 81.2%; all campaigns 81.4%. The regional and overall rates are inflated by the SML
--         denominator (see CHECK A): completed assignments / all assignments is 43.3% to 43.6% per region, 43.4% overall.
-- ============================================================
SELECT
  c.CAMPAIGN_CODE,
  c.CAMPAIGN_NAME,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)            AS completed_vin_count,
  COUNT(DISTINCT f.VEHICLE_ID)                                                  AS affected_vin_count,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                                   AS completion_rate
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
GROUP BY c.CAMPAIGN_CODE, c.CAMPAIGN_NAME
ORDER BY completion_rate DESC;

-- NLQ 2 by dealer region: the SML definition first, then completed / assignments (the per-assignment rate).
SELECT
  g.REGION,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                                   AS completion_rate_sml,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(*), 0)                                                       AS completion_rate_per_assignment
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d    ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
GROUP BY g.REGION
ORDER BY g.REGION;

-- ============================================================
-- NLQ 3: "Which campaigns are stalled - and is it parts supply or dealer throughput?"
-- Metrics: Open VIN Count by campaign (dealer throughput); Avg Days of Supply and Stockout Risk Count at the
-- latest snapshot, 2025-05-01 (parts supply). The inventory fact has no campaign key: in AtScale the inventory
-- metrics repeat their total on every campaign row (unrelated dimensions: repeat). The second query ties
-- inventory to campaigns through the parts each campaign requires, which the model does not do.
-- Expect: AtScale demo2 model, 2026-11-26: Open VIN Count 25R-010 38,462, 25S-009 36,597, 24S-004 34,504,
--         24S-008 28,500, 24T-007 25,178, 24S-005 23,109, 23S-002 21,801, 24R-006 12,177, 23R-003 12,171,
--         23S-001 12,147; Avg Days of Supply 30.54 and Stockout Risk Count 517 repeated on every campaign row.
-- ============================================================
SELECT
  c.CAMPAIGN_CODE,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Open' THEN 1 ELSE 0 END) AS open_vin_count,
  inv.avg_days_of_supply,
  inv.stockout_risk_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
CROSS JOIN (
  SELECT AVG(s.DAYS_OF_SUPPLY) AS avg_days_of_supply,
         SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) AS stockout_risk_count
  FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
  JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
  WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
) inv
GROUP BY c.CAMPAIGN_CODE, inv.avg_days_of_supply, inv.stockout_risk_count
ORDER BY open_vin_count DESC;

-- NLQ 3 parts view per campaign (via FACT_FSA_PART_REQUIREMENT.PART_ID), latest snapshot.
-- Expect: only 25S-009 (Strut Assembly Front), 24S-008 (Catalytic Converter) and 25R-010 (AC Compressor) have
--         inventory rows on 2025-05-01 (demo2: stockout risk 187, 174 and 156; days of supply 28.9, 30.8, 31.9);
--         24S-005 and 24T-007 have no part-requirement rows at all.
SELECT
  c.CAMPAIGN_CODE,
  p.PART_NAME,
  AVG(s.DAYS_OF_SUPPLY)                                   AS avg_days_of_supply,
  SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END)   AS stockout_risk_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = r.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p         ON p.PART_ID = r.PART_ID
LEFT JOIN (
  SELECT s.* FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
  JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
  WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
) s ON s.PART_ID = r.PART_ID
GROUP BY c.CAMPAIGN_CODE, p.PART_NAME
ORDER BY stockout_risk_count DESC NULLS LAST;

-- ============================================================
-- NLQ 4: "What's the time from campaign launch to first completion at each dealer region?"
-- Metric: Avg Days to Completion = AVG(DAYS_TO_COMPLETION) (the PDF's mapping; an average, not the first
-- completion), by Dealer Region and campaign.
-- Expect: AtScale demo2 model, 2026-11-26: 41.94 (West) to 42.03 (Northeast) days in every region; every campaign
--         41.92 to 42.13 days. The data has no regional or campaign differentiation here.
-- ============================================================
SELECT
  g.REGION,
  AVG(f.DAYS_TO_COMPLETION) AS avg_days_to_completion
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d    ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
GROUP BY g.REGION
ORDER BY g.REGION;

-- NLQ 4 literal reading ("first completion"): days from launch to the earliest completion per region x campaign.
-- Expect: not checked on demo2 (the model has no MIN measure); a few days per cell if completions start early.
SELECT
  g.REGION,
  c.CAMPAIGN_CODE,
  DATEDIFF('day', MIN(ld.CALENDAR_DATE), MIN(cd.CALENDAR_DATE)) AS days_launch_to_first_completion
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d      ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g   ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld       ON ld.DATE_ID = f.LAUNCHED_DATE_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE cd       ON cd.DATE_ID = f.COMPLETION_DATE_ID
WHERE f.COMPLETION_STATUS = 'Completed'
GROUP BY g.REGION, c.CAMPAIGN_CODE
ORDER BY g.REGION, c.CAMPAIGN_CODE;

-- ============================================================
-- NLQ 5: "Show me weekly completion velocity for the last 12 weeks per campaign."
-- Metric: Completed VIN Count by Completion Week (Completion Date role) x campaign.
-- Window: completion dates 2025-02-20 to 2025-05-14 (12 weeks back from 2025-05-14).
-- Expect: AtScale demo2 model, 2026-11-26: only 25R-010 completes work in 2025 weeks 8 to 19 - week 8: 148,
--         9: 835, 10: 1,606, 11: 2,011, 12: 1,989, 13: 2,025, 14: 1,598, 15: 794, 16: 142, nothing after week 16.
--         (Week 8 starts before 2025-02-20, so the raw query can return slightly less for week 8.)
-- ============================================================
SELECT
  cd.YEAR,
  cd.WEEK_OF_YEAR,
  c.CAMPAIGN_CODE,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END) AS completed_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE cd       ON cd.DATE_ID = f.COMPLETION_DATE_ID
WHERE cd.CALENDAR_DATE::DATE BETWEEN '2025-02-20' AND '2025-05-14'
GROUP BY cd.YEAR, cd.WEEK_OF_YEAR, c.CAMPAIGN_CODE
ORDER BY cd.YEAR, cd.WEEK_OF_YEAR, c.CAMPAIGN_CODE;

-- ============================================================
-- NLQ 6: "Which 10 dealers have the most outstanding completions across all active campaigns?"
-- Metric: Open VIN Count (status 'Open' only, per the SML) by dealer, top 10, filter DIM_FSA_CAMPAIGN.STATUS =
-- 'Active' (the PDF's filter; the stored status values are not documented). "Outstanding" more naturally means
-- not yet completed (Open + Scheduled + In-Progress); the second column shows that reading.
-- Expect: Snowflake, run 2026-11-28 (Dealer Name and Campaign Status are not exposed by the demo2 model):
--         D00830 Apex of NC #19 181 open (304 not completed), D00617 IL #23 179, D00197 TX #44 177,
--         D01139 AZ #41 177, D01267 IN #34 176, D00212 TX #59 176, D00589 PA #72 175, D00230 TX #77 175,
--         D00179 TX #26 174, D01489 LA #12 173. Dealer counts are flat (173-181), so the top 10 is fragile.
-- ============================================================
SELECT
  d.DEALER_CODE,
  d.DEALER_NAME,
  g.STATE,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Open' THEN 1 ELSE 0 END)       AS open_vin_count,
  SUM(CASE WHEN f.COMPLETION_STATUS <> 'Completed' THEN 1 ELSE 0 END) AS not_completed_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d      ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g   ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
WHERE c.STATUS = 'Active'
GROUP BY d.DEALER_CODE, d.DEALER_NAME, g.STATE
ORDER BY open_vin_count DESC
LIMIT 10;

-- NLQ 6 check: the campaign status values actually stored (the filter above assumes 'Active').
SELECT STATUS, COUNT(*) AS campaigns FROM SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN GROUP BY STATUS;

-- ============================================================
-- NLQ 7: "For safety-critical campaigns, what's our days-to-notification SLA performance?"
-- Definition: notification SLA met when the VIN's notification date is within 7 days of the campaign launch
-- (NOTIFICATION date - LAUNCHED date <= 7). Notification SLA % = met / assignments. The SML has NO Notification
-- SLA Percent, Avg Days to Notification or IS_NOTIFIED_ON_SLA (the PDF and talk track name them), and the demo2
-- model does not expose Safety Critical, so the check used FSA Type = 'Safety Recall' as the safety-critical proxy
-- (the 2026-05-20 NLQ doc's suggestion). The query below uses SAFETY_CRITICAL = TRUE; compare both.
-- Expect: AtScale demo2 model, 2026-11-26 (FSA Vehicle Row Count by Campaign Code x Notification Day for the
--         Safety Recall campaigns, SLA share computed by hand): notifications land 3 to 14 days after launch,
--         about evenly per day; within
--         7 days: 23S-001 41.4%, 23S-002 42.1%, 24S-004 41.7%, 24S-005 41.6%, 24S-008 41.5%, 25S-009 41.7%;
--         all safety recalls 244,124 of 585,731 = 41.7%; average days to notification about 8.5 (not queried).
-- ============================================================
SELECT
  c.CAMPAIGN_CODE,
  COUNT(*)                                                                         AS vin_assignments,
  AVG(DATEDIFF('day', ld.CALENDAR_DATE, nd.CALENDAR_DATE))                         AS avg_days_to_notification,
  SUM(CASE WHEN DATEDIFF('day', ld.CALENDAR_DATE, nd.CALENDAR_DATE) <= 7 THEN 1 ELSE 0 END)
    / NULLIF(COUNT(*), 0)                                                          AS notification_sla_pct
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld       ON ld.DATE_ID = f.LAUNCHED_DATE_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE nd       ON nd.DATE_ID = f.NOTIFICATION_DATE_ID
WHERE c.SAFETY_CRITICAL = TRUE
GROUP BY ROLLUP (c.CAMPAIGN_CODE)
ORDER BY c.CAMPAIGN_CODE NULLS LAST;

-- NLQ 7 check: is Safety Critical the same set as FSA Type 'Safety Recall'?
SELECT t.FSA_TYPE_NAME, c.SAFETY_CRITICAL, COUNT(*) AS campaigns
FROM SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE t ON t.FSA_TYPE_ID = c.FSA_TYPE_ID
GROUP BY t.FSA_TYPE_NAME, c.SAFETY_CRITICAL
ORDER BY 1, 2;

-- ============================================================
-- NLQ 8: "How does completion rate compare between safety recalls and customer satisfaction programs?"
-- Metric: Completion Rate (SML) by FSA Type Name, cumulative.
-- Expect: AtScale demo2 model, 2026-11-26: Safety Recall 76.6%, Customer Satisfaction Program 25.1%,
--         Technical Service Bulletin 18.7%. Per assignment (CHECK A): Safety Recall 50.0% (292,786 / 585,731),
--         Customer Satisfaction Program 24.1% (32,621 / 135,199), TSB 18.7% (single campaign, so equal).
-- ============================================================
SELECT
  t.FSA_TYPE_NAME,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                       AS completion_rate_sml,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(*), 0)                                           AS completion_rate_per_assignment
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE t    ON t.FSA_TYPE_ID = c.FSA_TYPE_ID
GROUP BY t.FSA_TYPE_NAME
ORDER BY t.FSA_TYPE_NAME;

-- ============================================================
-- NLQ 9: "What parts do we need over the next 30 days across all open FSAs?"
-- Metric: Total Parts Required by Part Category > Part, campaigns with STATUS = 'Active' (PDF filter).
-- Definition: AS_OF_DATE_ID in the parts fact equals each campaign's launch date (one row per campaign x part),
-- so there are no forward-dated requirements and "next 30 days" cannot be applied: the query returns the total
-- requirement of the active campaigns. Total Parts Required is the campaign's whole requirement (affected
-- VINs x qty per vehicle), not the open remainder.
-- Expect: Snowflake, run 2026-11-28, Active campaigns only (8 Active, 2 Closed): 717,086 parts, the
--         list below minus Brake System, whose parts belong to Closed campaigns.
--         AtScale demo2 model, 2026-11-26, all campaigns (status not exposed): 973,244 parts; Suspension /
--         Strut Assembly Front 156,790, Body / Door Latch 121,216, Fuel System / Fuel Pump Assembly 120,224,
--         Airbag/Restraint / Airbag Inflator Driver 96,728, Brake System 256,158 (three parts x 85,386),
--         Exhaust / Catalytic Converter 84,762, HVAC / AC Compressor 72,424, Engine 64,942 (two parts x 32,471).
-- ============================================================
SELECT
  p.PART_CATEGORY,
  p.PART_NAME,
  SUM(r.TOTAL_QTY_REQUIRED) AS total_parts_required
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = r.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p         ON p.PART_ID = r.PART_ID
WHERE c.STATUS = 'Active'
GROUP BY p.PART_CATEGORY, p.PART_NAME
ORDER BY total_parts_required DESC;

-- ============================================================
-- NLQ 10: "Which parts are at risk of stockout given current dealer inventory and incoming shipments?"
-- Metrics: Stockout Risk Count (dealer x part rows with DAYS_OF_SUPPLY < 7) and Avg Days of Supply by part, at the
-- latest snapshot 2025-05-01; On Order Quantity shows incoming supply.
-- Expect: AtScale demo2 model, 2026-11-26: only three parts are stocked in the 2025-05-01 snapshot:
--         Strut Assembly Front 187 at-risk rows (28.9 days), Catalytic Converter 174 (30.8), AC Compressor 156
--         (31.9); total 517. On hand 21,646 / 22,272 / 22,636; on order 9,599 / 9,115 / 9,651.
-- ============================================================
SELECT
  p.PART_NAME,
  SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) AS stockout_risk_count,
  AVG(s.DAYS_OF_SUPPLY)                                 AS avg_days_of_supply,
  SUM(s.ON_HAND_QTY)                                    AS on_hand_inventory,
  SUM(s.ON_ORDER_QTY)                                   AS on_order_quantity,
  SUM(s.ALLOCATED_QTY)                                  AS allocated_quantity
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p ON p.PART_ID = s.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
GROUP BY p.PART_NAME
ORDER BY stockout_risk_count DESC;

-- ============================================================
-- NLQ 11: "What's our days-of-supply by part category in each region?"
-- Metric: Avg Days of Supply, Part Category x Dealer Region, latest snapshot 2025-05-01.
-- Expect: AtScale demo2 model, 2026-11-26: 15 rows (3 categories x 5 regions); lowest Suspension / Midwest 25.6
--         days, Suspension / West 27.8, Exhaust / West 28.9; highest HVAC / South 34.9.
-- ============================================================
SELECT
  p.PART_CATEGORY,
  g.REGION,
  AVG(s.DAYS_OF_SUPPLY) AS avg_days_of_supply
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p      ON p.PART_ID = s.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d    ON d.DEALER_ID = s.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd     ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
GROUP BY p.PART_CATEGORY, g.REGION
ORDER BY avg_days_of_supply;

-- ============================================================
-- NLQ 12: "Which tier-1 suppliers are bottlenecks for our active FSAs?"
-- Metric: Total Parts Required by Supplier Country > Supplier (Part -> Supplier), filters SUPPLIER_TIER =
-- 'Tier 1' (value assumed; check with the query below) and campaign STATUS = 'Active'.
-- Expect: Snowflake, run 2026-11-28, Active campaigns (the Tier 1 filter changes nothing: all 30 suppliers
--         are Tier 1): Helix 216,952, Talon 156,790, Whetstone 121,216, Yardline 84,762, Vector 72,424,
--         Summit 32,471, Quanta 32,471. Cordillera and Pinnacle drop out, and Yardline loses its brake part.
--         AtScale demo2 model, 2026-11-26 (no tier or status filter: neither is exposed): Helix Components
--         (Japan) 216,952, Yardline Industries (Mexico) 170,148, Talon Industries (Canada) 156,790, Whetstone
--         Engineering (Mexico) 121,216, Cordillera Systems Technologies (Mexico) 85,386, Pinnacle Systems (Japan)
--         85,386, Vector Co. (USA) 72,424, Quanta Engineering (China) 32,471, Summit Manufacturing (Germany) 32,471.
-- ============================================================
SELECT
  su.SUPPLIER_COUNTRY,
  su.SUPPLIER_NAME,
  su.SUPPLIER_TIER,
  SUM(r.TOTAL_QTY_REQUIRED) AS total_parts_required
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = r.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p         ON p.PART_ID = r.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER su    ON su.SUPPLIER_ID = p.SUPPLIER_ID
WHERE c.STATUS = 'Active'
  AND su.SUPPLIER_TIER = 'Tier 1'
GROUP BY su.SUPPLIER_COUNTRY, su.SUPPLIER_NAME, su.SUPPLIER_TIER
ORDER BY total_parts_required DESC;

-- NLQ 12 check: stored supplier tier values.
SELECT SUPPLIER_TIER, COUNT(*) AS suppliers FROM SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER GROUP BY SUPPLIER_TIER;

-- ============================================================
-- NLQ 13: "Compare on-time delivery rates across our top suppliers."
-- Attribute (not a metric): DIM_SUPPLIER.ON_TIME_DELIVERY_RATE, one value per supplier, sorted descending;
-- "top suppliers" = the 5 suppliers with the largest Total Parts Required (talk track: "top 5").
-- Expect: not verifiable on demo2 (On Time Delivery Rate is not exposed by the deployed model). By NLQ 12 the
--         top 5 by parts required are Helix Components, Yardline Industries, Talon Industries, Whetstone
--         Engineering and one of Cordillera Systems Technologies / Pinnacle Systems (tied at 85,386).
-- ============================================================
SELECT
  su.SUPPLIER_NAME,
  su.SUPPLIER_COUNTRY,
  su.ON_TIME_DELIVERY_RATE,
  SUM(r.TOTAL_QTY_REQUIRED) AS total_parts_required
FROM SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER su
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p                   ON p.SUPPLIER_ID = su.SUPPLIER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r  ON r.PART_ID = p.PART_ID
GROUP BY su.SUPPLIER_NAME, su.SUPPLIER_COUNTRY, su.ON_TIME_DELIVERY_RATE
ORDER BY total_parts_required DESC
LIMIT 5;

-- ============================================================
-- NLQ 14: "Which parts are single-sourced and tied to safety-critical campaigns?"
-- Definition: single-sourced = exactly one distinct supplier per part. DIM_PART carries one SUPPLIER_ID per part,
-- so every part is single-sourced by construction; the query still counts suppliers per PART_NUMBER in case a
-- part number appears under more than one PART_ID. Filter SAFETY_CRITICAL = TRUE (demo2 check used FSA Type =
-- 'Safety Recall', as Safety Critical is not exposed there).
-- Expect: AtScale demo2 model, 2026-11-26: 7 parts on safety recalls, one supplier each: Strut Assembly Front
--         (Talon Industries) 156,790; Fuel Pump Assembly (Helix Components) 120,224; Airbag Inflator Driver
--         (Helix Components) 96,728; Brake Pad Assembly Front (Yardline Industries), Brake Caliper Front Left
--         (Cordillera Systems Technologies), Brake Caliper Front Right (Pinnacle Systems) 85,386 each; Catalytic
--         Converter (Yardline Industries) 84,762.
-- ============================================================
SELECT
  p.PART_NUMBER,
  p.PART_NAME,
  COUNT(DISTINCT p.SUPPLIER_ID)   AS supplier_count,
  MIN(su.SUPPLIER_NAME)           AS supplier_name,
  SUM(r.TOTAL_QTY_REQUIRED)       AS total_parts_required
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = r.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p         ON p.PART_ID = r.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER su    ON su.SUPPLIER_ID = p.SUPPLIER_ID
WHERE c.SAFETY_CRITICAL = TRUE
GROUP BY p.PART_NUMBER, p.PART_NAME
HAVING COUNT(DISTINCT p.SUPPLIER_ID) = 1
ORDER BY total_parts_required DESC;

-- ============================================================
-- NLQ 15: "What's our total open-FSA volume and how does it trend over time?"
-- Metric: Open VIN Count by Launched Year > Quarter (Launched Date role), the PDF's mapping. The result is the
-- open backlog as of 2025-05-14 grouped by when each campaign launched, not a history of the backlog.
-- Expect: AtScale demo2 model, 2026-11-26: 2022 Q4 12,147; 2023 Q1 21,801; 2023 Q2 12,171; 2023 Q4 34,504;
--         2024 Q1 23,109; 2024 Q2 37,355; 2024 Q3 28,500; 2024 Q4 36,597; 2025 Q1 38,462 (total 244,646).
-- ============================================================
SELECT
  ld.YEAR    AS launched_year,
  ld.QUARTER AS launched_quarter,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Open' THEN 1 ELSE 0 END) AS open_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld ON ld.DATE_ID = f.LAUNCHED_DATE_ID
GROUP BY ld.YEAR, ld.QUARTER
ORDER BY ld.YEAR, ld.QUARTER;

-- ============================================================
-- NLQ 16: "Compare this quarter's FSA-driven parts spend to prior quarters."
-- Definition: FSA Parts Spend = SUM(TOTAL_QTY_REQUIRED * DIM_PART.UNIT_COST), by As Of quarter. Not in the SML
-- (the PDF says so); Total Parts Required Prior Period is the model's closest calc. "This quarter" = 2025 Q2,
-- which has no part-requirement rows (requirements are dated at campaign launch; the last is 2025-02-12).
-- Expect: AtScale demo2 model, 2026-11-26, Total Parts Required by As Of quarter (spend not checked; Unit Cost is
--         not exposed): 2022 Q4 256,158; 2023 Q1 96,728; 2023 Q2 64,942; 2023 Q4 120,224; 2024 Q2 121,216;
--         2024 Q3 84,762; 2024 Q4 156,790; 2025 Q1 72,424; 2025 Q2 none. Total Parts Required Prior Period
--         returned values that are not the previous quarter's (e.g. 2023 Q2 -> 72,424, the
--         2025 Q1 value): a model finding, see README.
-- ============================================================
SELECT
  ad.YEAR    AS as_of_year,
  ad.QUARTER AS as_of_quarter,
  SUM(r.TOTAL_QTY_REQUIRED)                AS total_parts_required,
  SUM(r.TOTAL_QTY_REQUIRED * p.UNIT_COST)  AS fsa_parts_spend
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_PART_REQUIREMENT r
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p  ON p.PART_ID = r.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ad ON ad.DATE_ID = r.AS_OF_DATE_ID
GROUP BY ad.YEAR, ad.QUARTER
ORDER BY ad.YEAR, ad.QUARTER;

-- ============================================================
-- NLQ 17: "Which model lines are driving the most recall activity?"
-- Metric: Affected VIN Count by Vehicle Class > Model Name, FSA Type = 'Safety Recall' (talk track Q5.3).
-- Expect: AtScale demo2 model, 2026-11-26: Sedan / Bolt 86,076; SUV / Helios 70,174; SUV / Comet 61,347;
--         Sedan / Aurora 49,669; SUV / Nova 40,606; Crossover / Atlas 33,058; Truck / Orion 31,769;
--         Truck / Pioneer 9,551.
-- ============================================================
SELECT
  vm.VEHICLE_CLASS,
  vm.MODEL_NAME,
  COUNT(DISTINCT f.VEHICLE_ID) AS affected_vin_count
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c   ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_TYPE t      ON t.FSA_TYPE_ID = c.FSA_TYPE_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE v       ON v.VEHICLE_ID = f.VEHICLE_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_VEHICLE_MODEL vm ON vm.MODEL_ID = v.MODEL_ID
WHERE t.FSA_TYPE_NAME = 'Safety Recall'
GROUP BY vm.VEHICLE_CLASS, vm.MODEL_NAME
ORDER BY affected_vin_count DESC;

-- ============================================================
-- NLQ 18: "For each campaign launched last year, what percent of affected vehicles have we completed as of
--          today, and how does that compare to the same window last year?"
-- Metrics: Completion Rate per campaign launched in 2024 (Launched Date role), cumulative to 2025-05-14; the
-- comparison window is the same launched-campaign set one year earlier (campaigns launched in 2023, measured at
-- 2024-05-14). The model's Completion Rate YoY time-shifts on the Completion Date instead, where the rate is
-- not meaningful (CHECK B).
-- Expect: AtScale demo2 model, 2026-11-26: launched in 2024: 24S-005 60.0%, 24S-008 41.0%, 24R-006 32.4%,
--         24T-007 18.7%, 25S-009 23.9% (launched 2024-12-04; codes carry the model year, not the launch year).
--         24S-004 launched 2023-11-30 and belongs to 2023. Completion Rate YoY by Completion Year returned 1.0
--         or null for every cell (not a usable comparison).
-- ============================================================
SELECT
  c.CAMPAIGN_CODE,
  ld.CALENDAR_DATE::DATE                                                       AS launched_date,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                                  AS completion_rate_to_2025_05_14
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld       ON ld.DATE_ID = f.LAUNCHED_DATE_ID
WHERE ld.YEAR = 2024
GROUP BY c.CAMPAIGN_CODE, ld.CALENDAR_DATE::DATE
ORDER BY c.CAMPAIGN_CODE;

-- NLQ 18 comparison: campaigns launched in 2023, completions dated on or before 2024-05-14.
-- Expect: not checked on demo2.
SELECT
  c.CAMPAIGN_CODE,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' AND cd.CALENDAR_DATE::DATE <= '2024-05-14' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                                  AS completion_rate_to_2024_05_14
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld       ON ld.DATE_ID = f.LAUNCHED_DATE_ID
LEFT JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE cd  ON cd.DATE_ID = f.COMPLETION_DATE_ID
WHERE ld.YEAR = 2023
GROUP BY c.CAMPAIGN_CODE
ORDER BY c.CAMPAIGN_CODE;

-- ============================================================
-- NLQ 19: "Of vehicles affected by safety-critical campaigns launched 90+ days ago and still open, where are
--          they concentrated by dealer region and what's the parts stockout situation there?"
-- Metrics: Open VIN Count by Dealer Region, safety-critical campaigns launched on or before 2025-02-13
-- (90 days before 2025-05-14); Stockout Risk Count and Avg Days of Supply by Dealer Region at the 2025-05-01
-- snapshot (all parts: inventory has no campaign key). "Still open" = COMPLETION_STATUS 'Open' per the SML
-- metric (the PDF says != 'Completed'; the second column shows that reading).
-- Expect: AtScale demo2 model, 2026-11-26 (Safety Recall as the safety-critical proxy): Open VIN Count
--         Midwest 35,184, Southeast 34,739, Northeast 32,056, West 29,268, South 25,411 (156,658: every open
--         safety-recall VIN, since all six launched before 2025-02-13); Stockout Risk Count Midwest 116, West 119,
--         Southeast 101, Northeast 101, South 80; Avg Days of Supply 28.8 / 29.7 / 30.6 / 31.7 / 32.3
--         (Midwest / West / Southeast / Northeast / South).
-- ============================================================
SELECT
  g.REGION,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Open' THEN 1 ELSE 0 END)        AS open_vin_count,
  SUM(CASE WHEN f.COMPLETION_STATUS <> 'Completed' THEN 1 ELSE 0 END)  AS not_completed_vin_count,
  MAX(inv.stockout_risk_count)                                         AS stockout_risk_count,
  MAX(inv.avg_days_of_supply)                                          AS avg_days_of_supply
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_FSA_CAMPAIGN c ON c.FSA_CAMPAIGN_ID = f.FSA_CAMPAIGN_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE ld       ON ld.DATE_ID = f.LAUNCHED_DATE_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d      ON d.DEALER_ID = f.DEALER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g   ON g.GEOGRAPHY_ID = d.GEOGRAPHY_ID
LEFT JOIN (
  SELECT g2.REGION,
         SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) AS stockout_risk_count,
         AVG(s.DAYS_OF_SUPPLY)                                 AS avg_days_of_supply
  FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
  JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DEALER d2    ON d2.DEALER_ID = s.DEALER_ID
  JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_GEOGRAPHY g2 ON g2.GEOGRAPHY_ID = d2.GEOGRAPHY_ID
  JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd      ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
  WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
  GROUP BY g2.REGION
) inv ON inv.REGION = g.REGION
WHERE c.SAFETY_CRITICAL = TRUE
  AND ld.CALENDAR_DATE::DATE <= '2025-02-13'
GROUP BY g.REGION
ORDER BY open_vin_count DESC;

-- ============================================================
-- NLQ 20: "Which suppliers are tied to those at-risk parts?"  (talk track Q3.3, follow-up to NLQ 10)
-- Metric: Stockout Risk Count and Avg Days of Supply by Supplier (Part -> Supplier), latest snapshot 2025-05-01.
-- Expect: AtScale demo2 model, 2026-11-26: Talon Industries (Canada) 187 at-risk rows, 28.9 days; Yardline
--         Industries (Mexico) 174, 30.8 days; Vector Co. (USA) 156, 31.9 days.
-- ============================================================
SELECT
  su.SUPPLIER_NAME,
  su.SUPPLIER_COUNTRY,
  SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) AS stockout_risk_count,
  AVG(s.DAYS_OF_SUPPLY)                                 AS avg_days_of_supply
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_PART p      ON p.PART_ID = s.PART_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_SUPPLIER su ON su.SUPPLIER_ID = p.SUPPLIER_ID
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd     ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
WHERE sd.CALENDAR_DATE::DATE = '2025-05-01'
GROUP BY su.SUPPLIER_NAME, su.SUPPLIER_COUNTRY
ORDER BY stockout_risk_count DESC;

-- ============================================================
-- NLQ 21: "How does this year's completion rate compare to last year's?"  (talk track Q5.2)
-- Metric: talk track names "Completion Rate Prior Year"; the SML has Completion Rate YoY (ParallelPeriod on
-- the Completion Date hierarchy). Sliced by Completion Year, Affected VIN Count counts only vehicles with a
-- completion date in that year, so the rate is ~1 or above 1 (CHECK B). The useful comparison is completions
-- per year with Completed VIN Count YoY; the query returns both.
-- Expect: AtScale demo2 model, 2026-11-26: Completion Rate by Completion Year 2022 1.000, 2023 1.116,
--         2024 1.095, 2025 1.010; Completion Rate YoY 2025 = 1.095 (2024's value). Completed VIN Count 2022 449,
--         2023 134,449, 2024 172,577, 2025 (to mid-May) 27,234; Completed VIN Count YoY 2025 = 172,577.
-- ============================================================
SELECT
  cd.YEAR                                                                     AS completion_year,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)          AS completed_vin_count,
  COUNT(DISTINCT f.VEHICLE_ID)                                                AS affected_vin_count_with_completion_date,
  SUM(CASE WHEN f.COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT f.VEHICLE_ID), 0)                                 AS completion_rate_sml
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE f
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE cd ON cd.DATE_ID = f.COMPLETION_DATE_ID
GROUP BY cd.YEAR
ORDER BY cd.YEAR;

-- ============================================================
-- CHECK A: Completion Rate denominator. Affected VIN Count is COUNT(DISTINCT VEHICLE_ID); a vehicle in several
-- campaigns counts once, while Completed VIN Count counts every completed assignment. Within one campaign the two
-- agree (VIN assignments = distinct VINs per campaign); across campaigns the SML rate is inflated.
-- Expect: AtScale demo2 model, 2026-11-26: 770,559 assignment rows, 410,950 distinct VINs, 334,709 completed;
--         SML Completion Rate 81.4% vs 43.4% completed per assignment.
-- ============================================================
SELECT
  COUNT(*)                                                                    AS fsa_vehicle_rows,
  COUNT(DISTINCT VEHICLE_ID)                                                  AS affected_vin_count,
  SUM(CASE WHEN COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)            AS completed_vin_count,
  SUM(CASE WHEN COMPLETION_STATUS = 'Open' THEN 1 ELSE 0 END)                 AS open_vin_count,
  SUM(CASE WHEN COMPLETION_STATUS = 'Scheduled' THEN 1 ELSE 0 END)            AS scheduled_vin_count,
  SUM(CASE WHEN COMPLETION_STATUS = 'In-Progress' THEN 1 ELSE 0 END)          AS in_progress_vin_count,
  SUM(CASE WHEN COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(DISTINCT VEHICLE_ID), 0)                                   AS completion_rate_sml,
  SUM(CASE WHEN COMPLETION_STATUS = 'Completed' THEN 1 ELSE 0 END)
    / NULLIF(COUNT(*), 0)                                                     AS completion_rate_per_assignment
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE;
-- Expect also: Open 244,646 + Scheduled 132,414 + In-Progress 58,790 + Completed 334,709 = 770,559 (no other status).

-- ============================================================
-- CHECK B: COMPLETION_DATE_ID on rows that are not completed. If it is NULL (or a placeholder) for non-completed
-- rows, any Completion Date slice drops open work from the denominator, which is why Completion Rate by
-- Completion Year is ~1 or above.
-- Expect: non-completed rows have no real completion date (inferred from demo2: Affected VIN Count summed over
--         completion years is 305,620, close to the 334,709 completed assignments, not the 410,950 total).
-- ============================================================
SELECT
  COMPLETION_STATUS,
  COUNT(*)                     AS rows_,
  COUNT(COMPLETION_DATE_ID)    AS rows_with_completion_date_id,
  MIN(COMPLETION_DATE_ID)      AS min_completion_date_id,
  MAX(COMPLETION_DATE_ID)      AS max_completion_date_id
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_FSA_VEHICLE
GROUP BY COMPLETION_STATUS;

-- ============================================================
-- CHECK C: Inventory metrics are plain sums with no semi-additive setting in the SML, so with no snapshot filter
-- On Hand Inventory / Stockout Risk Count add up every monthly snapshot.
-- Expect: AtScale demo2 model, 2026-11-26: all snapshots On Hand 2,111,259 and Stockout Risk Count 17,559;
--         latest snapshot 2025-05-01 On Hand 66,554 and Stockout Risk Count 517; 29 monthly snapshots,
--         2023-01-01 to 2025-05-01.
-- ============================================================
SELECT
  sd.CALENDAR_DATE::DATE                                AS snapshot_date,
  SUM(s.ON_HAND_QTY)                                    AS on_hand_inventory,
  SUM(CASE WHEN s.DAYS_OF_SUPPLY < 7 THEN 1 ELSE 0 END) AS stockout_risk_count,
  COUNT(*)                                              AS dealer_part_rows
FROM SE_DEMO_LIBRARY.AUTO_FSA.FACT_PART_INVENTORY_SNAPSHOT s
JOIN SE_DEMO_LIBRARY.AUTO_FSA.DIM_DATE sd ON sd.DATE_ID = s.SNAPSHOT_DATE_ID
GROUP BY sd.CALENDAR_DATE::DATE
ORDER BY snapshot_date DESC;
