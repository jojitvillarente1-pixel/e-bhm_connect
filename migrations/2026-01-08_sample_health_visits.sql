-- Migration: Add Sample Health Visits Data
-- Date: 2026-01-08
-- Description: Seeds sample health visits data for dashboard display
-- SAFE TO RE-RUN: Uses INSERT IGNORE to prevent duplicate errors

USE `e-bhw_connect`;

-- Get existing patient IDs and BHW IDs for valid foreign key references
-- We'll insert visits for the first few patients with the first BHW

-- Insert sample health visits spanning the last 6 months
INSERT IGNORE INTO `health_visits` (`patient_id`, `bhw_id`, `visit_date`, `visit_type`, `remarks`) 
SELECT 
    p.patient_id,
    (SELECT bhw_id FROM bhw_users WHERE account_status = 'approved' LIMIT 1) as bhw_id,
    DATE_SUB(CURDATE(), INTERVAL FLOOR(RAND() * 180) DAY) as visit_date,
    ELT(FLOOR(1 + RAND() * 6), 'General Checkup', 'Prenatal', 'Vaccination', 'Consultation', 'Follow-up', 'Blood Pressure Check') as visit_type,
    ELT(FLOOR(1 + RAND() * 4), 'Routine visit, patient in good health', 'Follow-up recommended in 2 weeks', 'Vitals normal, advised proper nutrition', 'Medication prescribed') as remarks
FROM patients p
LIMIT 20;

-- Insert more varied visits to fill out the chart
INSERT IGNORE INTO `health_visits` (`patient_id`, `bhw_id`, `visit_date`, `visit_type`, `remarks`) 
SELECT 
    p.patient_id,
    (SELECT bhw_id FROM bhw_users WHERE account_status = 'approved' LIMIT 1) as bhw_id,
    DATE_SUB(CURDATE(), INTERVAL (30 + FLOOR(RAND() * 60)) DAY) as visit_date,
    ELT(FLOOR(1 + RAND() * 6), 'Prenatal', 'Child Immunization', 'General Checkup', 'Wound Care', 'Consultation', 'Health Education') as visit_type,
    'Routine community health visit'
FROM patients p
LIMIT 15;

-- Insert visits for last month
INSERT IGNORE INTO `health_visits` (`patient_id`, `bhw_id`, `visit_date`, `visit_type`, `remarks`) 
SELECT 
    p.patient_id,
    (SELECT bhw_id FROM bhw_users WHERE account_status = 'approved' LIMIT 1) as bhw_id,
    DATE_SUB(CURDATE(), INTERVAL FLOOR(RAND() * 30) DAY) as visit_date,
    'General Checkup' as visit_type,
    'Monthly health monitoring'
FROM patients p
LIMIT 10;

-- Success message
SELECT CONCAT('Added health visits. Total count: ', (SELECT COUNT(*) FROM health_visits)) AS message;
