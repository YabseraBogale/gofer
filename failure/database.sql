
create table if not exists pc_data(
	
	pc_id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
	pc_type varchar(15) not null,
	pc_installation_date date not null,
	pc_harddisk_size float not null,
	pc_ram_size float not null,
	pc_harddisk_type varchar(20) not null,
	pc_ram_type varchar(20) not null,
	pc_manfacture text not null
	
);


CREATE TABLE if not exists  pc_failure(

	failure_id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    pc_id uuid NOT NULL REFERENCES pc_data(pc_id) ON DELETE CASCADE,
	component varchar(30) NOT NULL,
	failed_at timestamptz NOT NULL
	
);

-- Example: Simulate PCs with a config risk multiplier and age-dependent failure times
TRUNCATE TABLE pc_failure, pc_data;

WITH cfg AS (
    SELECT
        gs AS i,
        (ARRAY['Desktop', 'Laptop', 'Workstation', 'Server'])[floor(random() * 4 + 1)] AS pc_type,
        CURRENT_DATE - (floor(random() * 1825)::int) AS pc_installation_date,
        (ARRAY[256, 512, 1024, 2048])[floor(random() * 4 + 1)]::float AS pc_harddisk_size,
        (ARRAY[8, 16, 32, 64])[floor(random() * 4 + 1)]::float AS pc_ram_size,
        (ARRAY['HDD', 'SATA SSD', 'NVMe SSD'])[floor(random() * 3 + 1)] AS pc_harddisk_type,
        (ARRAY['DDR3', 'DDR4', 'DDR5'])[floor(random() * 3 + 1)] AS pc_ram_type,
        (ARRAY['Dell', 'HP', 'Lenovo', 'Asus', 'Acer', 'Apple'])[floor(random() * 6 + 1)] AS pc_manfacture
    FROM generate_series(1, 500) gs
),
with_risk AS (
    SELECT
        *,
        -- Baseline annual hazard rate (e.g., ~0.08 to 0.45 faults/year depending on specs)
        0.12
        * CASE pc_type WHEN 'Server' THEN 1.6 WHEN 'Workstation' THEN 1.3 WHEN 'Laptop' THEN 1.15 ELSE 1.0 END
        * CASE pc_harddisk_type WHEN 'HDD' THEN 1.5 WHEN 'SATA SSD' THEN 1.0 ELSE 0.8 END
        * CASE pc_ram_type WHEN 'DDR3' THEN 1.35 WHEN 'DDR4' THEN 1.0 ELSE 0.85 END
        AS annual_rate
    FROM cfg
),
inserted_pcs AS (
    INSERT INTO pc_data (
        pc_type, pc_installation_date, pc_harddisk_size,
        pc_ram_size, pc_harddisk_type, pc_ram_type, pc_manfacture
    )
    SELECT
        pc_type, pc_installation_date, pc_harddisk_size,
        pc_ram_size, pc_harddisk_type, pc_ram_type, pc_manfacture
    FROM with_risk
    RETURNING pc_id, pc_type, pc_harddisk_type, pc_installation_date
),
-- Simulate up to 5 candidate inter-arrival / event times per PC using an exponential/Weibull-like draw
candidate_events AS (
    SELECT
        p.pc_id,
        p.pc_installation_date,
        p.pc_harddisk_type,
        -- Age in years at start of observation (0 at install)
        -- Draw time-to-next-event in years: -ln(1 - u) / rate
        -ln(GREATEST(1e-6, 1 - random())) / (
            0.12
            * CASE p.pc_type WHEN 'Server' THEN 1.6 WHEN 'Workstation' THEN 1.3 WHEN 'Laptop' THEN 1.15 ELSE 1.0 END
            * CASE p.pc_harddisk_type WHEN 'HDD' THEN 1.5 WHEN 'SATA SSD' THEN 1.0 ELSE 0.8 END
        ) AS years_to_event,
        (ARRAY['Hard Drive', 'RAM', 'Power Supply', 'Motherboard', 'GPU', 'Cooling Fan'])[floor(random() * 6 + 1)] AS component
    FROM inserted_pcs p
    CROSS JOIN generate_series(1, 4) s
)
INSERT INTO pc_failure (pc_id, component, failed_at)
SELECT
    pc_id,
    CASE
        WHEN pc_harddisk_type = 'HDD' AND random() < 0.45 THEN 'Hard Drive'
        ELSE component
    END,
    (pc_installation_date::timestamptz + (years_to_event * 365.25 || ' days')::interval)
FROM candidate_events
WHERE (pc_installation_date::timestamptz + (years_to_event * 365.25 || ' days')::interval) <= NOW();
