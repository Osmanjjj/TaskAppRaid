-- Add character_class column to characters table
ALTER TABLE characters 
ADD COLUMN IF NOT EXISTS character_class VARCHAR(50);