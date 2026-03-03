import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';
import fs from 'fs';
dotenv.config();

const supabaseUrl = process.env.VITE_SUPABASE_URL || process.env.SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY;
const supabaseServiceKey = process.env.SUPABASE_SERVICE_ROLE_KEY || supabaseKey;

const supabase = createClient(supabaseUrl, supabaseServiceKey);

async function check() {
    const query = `
        SELECT
            conname AS constraint_name,
            contype AS constraint_type,
            pg_get_constraintdef(c.oid) AS constraint_definition
        FROM
            pg_constraint c
        JOIN
            pg_namespace n ON n.oid = c.connamespace
        JOIN
            pg_class t ON t.oid = c.conrelid
        WHERE
            t.relname = 'employee_reviews';
    `;
    const { data: rows, error: e2 } = await supabase.rpc('execute_sql', { query });
    if (e2) {
        fs.writeFileSync('schema_out.txt', 'Error: ' + JSON.stringify(e2));
    } else {
        fs.writeFileSync('schema_out.txt', JSON.stringify(rows, null, 2));
    }
}
check();
