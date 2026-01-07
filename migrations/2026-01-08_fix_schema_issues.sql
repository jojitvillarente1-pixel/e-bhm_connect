-- Migration: Fix Schema Issues
-- Date: 2026-01-08
-- Description: Add missing access_permissions column and update role ENUM to include 'admin'
-- SAFE TO RE-RUN: Uses IF NOT EXISTS and MODIFY COLUMN

USE `e-bhw_connect`;

-- 1. Add access_permissions column if it doesn't exist
SET @col_exists = (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS 
    WHERE TABLE_SCHEMA = DATABASE() 
    AND TABLE_NAME = 'bhw_users' 
    AND COLUMN_NAME = 'access_permissions');

SET @sql = IF(@col_exists = 0, 
    'ALTER TABLE `bhw_users` ADD COLUMN `access_permissions` TEXT DEFAULT NULL AFTER `role`',
    'SELECT "access_permissions column already exists"');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. Update role ENUM to include 'admin' 
-- Note: This MODIFY preserves existing data since all current values are valid in the new ENUM
ALTER TABLE `bhw_users` 
MODIFY COLUMN `role` ENUM('bhw', 'admin', 'superadmin') DEFAULT 'bhw';

-- Verify changes
SELECT 'Schema fixes applied successfully!' AS message;
SHOW COLUMNS FROM `bhw_users` WHERE Field IN ('access_permissions', 'role');
