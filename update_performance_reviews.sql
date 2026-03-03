-- First, back up existing user_id if needed, but since we are adding review_month, 
-- we probably want to update existing rows to the current month or just let them stay.
ALTER TABLE employee_reviews ADD COLUMN IF NOT EXISTS review_month integer;
ALTER TABLE employee_reviews ADD COLUMN IF NOT EXISTS review_year integer;
ALTER TABLE employee_reviews ADD COLUMN IF NOT EXISTS is_locked boolean DEFAULT false;

-- We need to drop the existing unique constraint on user_id to allow multiple months.
DO $$ 
DECLARE 
  constraint_name text; 
BEGIN
  -- Identify the unique constraint on user_id
  SELECT con.conname INTO constraint_name
  FROM pg_constraint con
  JOIN pg_class rel ON rel.oid = con.conrelid
  JOIN pg_attribute att ON att.attrelid = con.conrelid AND att.attnum = ANY(con.conkey)
  WHERE rel.relname = 'employee_reviews' AND att.attname = 'user_id' AND con.contype = 'u';

  IF constraint_name IS NOT NULL THEN
    EXECUTE 'ALTER TABLE employee_reviews DROP CONSTRAINT IF EXISTS ' || constraint_name;
  END IF;
  
  -- Create the new unique constraint for monthly records
  BEGIN
    ALTER TABLE employee_reviews ADD CONSTRAINT unique_user_month_year UNIQUE (user_id, review_month, review_year);
  EXCEPTION WHEN others THEN
    RAISE NOTICE 'Constraint might already exist, skipping: %', SQLERRM;
  END;
END $$;

-- Update any existing reviews that don't have a month/year (default to current month/year to avoid unique constraint violations)
UPDATE employee_reviews 
SET review_month = EXTRACT(MONTH FROM created_at)::integer,
    review_year = EXTRACT(YEAR FROM created_at)::integer
WHERE review_month IS NULL;
