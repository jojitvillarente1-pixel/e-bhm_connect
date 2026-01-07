-- Migration: Fix Duplicates and Add UNIQUE Constraints
-- Date: 2026-01-08
-- Description: Cleans up duplicate records and adds constraints to prevent future duplicates
-- WARNING: This migration deletes duplicate data - back up first if needed!

USE `e-bhw_connect`;

-- =====================================================
-- PHASE 1: Clean up test/junk data from medication_inventory
-- =====================================================

-- Remove obvious test entries (single letters, typos)
DELETE FROM medication_inventory 
WHERE item_name IN ('G', 'g', 'r', 'citiizen', 'test', 'Test')
   OR LENGTH(item_name) <= 2;

-- =====================================================
-- PHASE 2: Remove duplicate inventory categories
-- Keep only the oldest entry for each category name
-- =====================================================

-- Create temp table to track IDs to keep
CREATE TEMPORARY TABLE IF NOT EXISTS categories_to_keep AS
SELECT MIN(category_id) as keep_id, category_name
FROM inventory_categories
GROUP BY category_name;

-- Delete all categories except the ones we're keeping
DELETE ic FROM inventory_categories ic
LEFT JOIN categories_to_keep ctk ON ic.category_id = ctk.keep_id
WHERE ctk.keep_id IS NULL;

DROP TEMPORARY TABLE IF EXISTS categories_to_keep;

-- =====================================================
-- PHASE 3: Remove duplicate medication inventory items
-- Keep only the one with highest quantity (most relevant)
-- =====================================================

-- Create temp table to track IDs to keep (keep the one with highest stock)
CREATE TEMPORARY TABLE IF NOT EXISTS inventory_to_keep AS
SELECT 
    (SELECT item_id FROM medication_inventory m2 
     WHERE m2.item_name = m1.item_name 
     ORDER BY m2.quantity_in_stock DESC, m2.item_id ASC 
     LIMIT 1) as keep_id,
    item_name
FROM medication_inventory m1
GROUP BY item_name;

-- Delete all inventory items except the ones we're keeping
DELETE mi FROM medication_inventory mi
LEFT JOIN inventory_to_keep itk ON mi.item_id = itk.keep_id
WHERE itk.keep_id IS NULL;

DROP TEMPORARY TABLE IF EXISTS inventory_to_keep;

-- =====================================================
-- PHASE 4: Add UNIQUE constraints
-- =====================================================

-- Add UNIQUE constraint to category_name (if not exists)
SET @constraint_exists = (
    SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS 
    WHERE TABLE_SCHEMA = DATABASE() 
    AND TABLE_NAME = 'inventory_categories' 
    AND CONSTRAINT_TYPE = 'UNIQUE'
    AND CONSTRAINT_NAME = 'unique_category_name'
);

SET @sql = IF(@constraint_exists = 0,
    'ALTER TABLE inventory_categories ADD CONSTRAINT unique_category_name UNIQUE (category_name)',
    'SELECT "unique_category_name constraint already exists"'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Add UNIQUE constraint to item_name (if not exists)
SET @constraint_exists2 = (
    SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS 
    WHERE TABLE_SCHEMA = DATABASE() 
    AND TABLE_NAME = 'medication_inventory' 
    AND CONSTRAINT_TYPE = 'UNIQUE'
    AND CONSTRAINT_NAME = 'unique_item_name'
);

SET @sql2 = IF(@constraint_exists2 = 0,
    'ALTER TABLE medication_inventory ADD CONSTRAINT unique_item_name UNIQUE (item_name)',
    'SELECT "unique_item_name constraint already exists"'
);
PREPARE stmt2 FROM @sql2;
EXECUTE stmt2;
DEALLOCATE PREPARE stmt2;

-- =====================================================
-- Verification
-- =====================================================
SELECT 'Cleanup completed!' AS status;

SELECT 'Categories after cleanup:' AS info;
SELECT COUNT(*) as total_categories FROM inventory_categories;

SELECT 'Inventory items after cleanup:' AS info;
SELECT COUNT(*) as total_items FROM medication_inventory;

-- Verify no duplicates remain
SELECT 'Duplicate check (should be empty):' AS info;
SELECT category_name, COUNT(*) as cnt 
FROM inventory_categories 
GROUP BY category_name 
HAVING cnt > 1;

SELECT item_name, COUNT(*) as cnt 
FROM medication_inventory 
GROUP BY item_name 
HAVING cnt > 1;
