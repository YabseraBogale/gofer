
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


-- 1. Insert 100 random records into pc_data
INSERT INTO pc_data (
    pc_type, 
    pc_installation_date, 
    pc_harddisk_size, 
    pc_ram_size, 
    pc_harddisk_type, 
    pc_ram_type, 
    pc_manfacture
)
SELECT 
    (ARRAY['Desktop', 'Laptop', 'Workstation', 'Server'])[floor(random() * 4 + 1)],
    CURRENT_DATE - (floor(random() * 1825)::int), -- Random date within the last 5 years
    (ARRAY[256, 512, 1024, 2048])[floor(random() * 4 + 1)], -- Standard sizes in GB
    (ARRAY[8, 16, 32, 64])[floor(random() * 4 + 1)], -- Standard RAM sizes in GB
    (ARRAY['HDD', 'SATA SSD', 'NVMe SSD'])[floor(random() * 3 + 1)],
    (ARRAY['DDR3', 'DDR4', 'DDR5'])[floor(random() * 3 + 1)],
    (ARRAY['Dell', 'HP', 'Lenovo', 'Asus', 'Acer', 'Apple'])[floor(random() * 6 + 1)]
FROM generate_series(1, 100);

-- 2. Insert random failure events linking back to existing PCs in pc_data
INSERT INTO pc_failure (
    pc_id,
    component,
    failed_at
)
SELECT 
    p.pc_id,
    (ARRAY['Hard Drive', 'RAM', 'Power Supply', 'Motherboard', 'GPU', 'Cooling Fan'])[floor(random() * 6 + 1)],
    -- Random timestamp between the PC installation date and current time
    p.pc_installation_date + (random() * (NOW() - p.pc_installation_date))
FROM pc_data p
-- Generate 1 to 3 failure events per PC
CROSS JOIN LATERAL generate_series(1, floor(random() * 3 + 1)::int);

